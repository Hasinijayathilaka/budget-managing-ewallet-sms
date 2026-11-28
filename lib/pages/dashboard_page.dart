// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

import 'sms_service.dart';
import 'account_creation_page.dart';
import 'card_detail_page.dart';
import 'monthly_summary_page.dart';

final smsService = SmsService();

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final String apiBaseUrl = 'https://1509bd052dbc.ngrok-free.app';
  bool isLoading = false;
  String apiResponseText = 'No response yet';

  List<dynamic>? reminders;
  List<Map<String, dynamic>> createdAccounts = [];
  Map<String, dynamic> parsedBankSms = {};

  double totalCreditExpense = 0.0;
  double totalDebitIncome = 0.0;
  double totalDebitExpense = 0.0;
  Map<String, Map<String, double>> monthlyTotals = {};

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _handlePermissionsAndFetch();
    _loadUserCards();
  }

  String normalizeCardNumber(String number) =>
      number.replaceAll(RegExp(r'\D'), '');

  Future<void> _handlePermissionsAndFetch() async {
    if (!kIsWeb && Platform.isAndroid) {
      final status = await Permission.sms.status;
      if (!status.isGranted) {
        final newStatus = await Permission.sms.request();
        if (!newStatus.isGranted) {
          setState(() => apiResponseText = 'SMS permission denied.');
          return;
        }
      }
    }
    await _fetchAndProcessSms();
  }

  Future<void> _fetchAndProcessSms() async {
    setState(() {
      isLoading = true;
      apiResponseText = '';
      reminders = null;
    });

    try {
      final messages = await smsService.readAllSms();

      final smsList = messages
          .take(50)
          .map((sms) {
            final time = sms.dateSent ?? sms.date ?? 0;
            return {
              'text': sms.body ?? '',
              'received_at':
                  DateTime.fromMillisecondsSinceEpoch(time).toIso8601String(),
            };
          })
          .where((s) => (s['text'] ?? '').isNotEmpty)
          .toList();

      final resp = await http.post(
        Uri.parse('$apiBaseUrl/parse_sms_bulk'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'sms_list': smsList}),
      );

      if (resp.statusCode == 200) {
        final parsed =
            (jsonDecode(resp.body)['parsed_sms'] as List<dynamic>?) ?? [];
        parsedBankSms = {'parsed_sms': parsed};
        reminders = parsed.where((sms) => sms['due_date'] != null).toList();

        _calculateTotalsByCardType();
        _calculateMonthlyTotals();
        _checkWarnings();

        setState(() {
          isLoading = false;
          apiResponseText = 'Data loaded successfully.';
        });
      } else {
        setState(() {
          isLoading = false;
          apiResponseText = 'Server error: ${resp.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        apiResponseText = 'Error: $e';
      });
    }
  }

  void _loadUserCards() {
    setState(() {});
    if ((parsedBankSms['parsed_sms'] as List<dynamic>?)?.isNotEmpty ?? false) {
      _calculateTotalsByCardType();
      _calculateMonthlyTotals();
      _checkWarnings();
    }
  }

  bool _isSameCard(String smsDigits, String cardNum) {
    final sd = smsDigits.replaceAll(RegExp(r'\D'), '');
    final cn = cardNum.replaceAll(RegExp(r'\D'), '');
    const compareLength = 3;
    if (sd.length >= compareLength && cn.length >= compareLength) {
      return sd.endsWith(cn.substring(cn.length - compareLength));
    }
    if (sd.isNotEmpty && cn.length >= sd.length) {
      return sd == cn.substring(cn.length - sd.length);
    }
    return false;
  }

  void _calculateTotalsByCardType() {
    totalCreditExpense = 0;
    totalDebitIncome = 0;
    totalDebitExpense = 0;

    final smsList = parsedBankSms['parsed_sms'] as List<dynamic>? ?? [];
    final now = DateTime.now();
    final cardMap = {
      for (var c in createdAccounts) c['cardNumber']: c['cardType']
    };

    for (final sms in smsList) {
      final dt = DateTime.tryParse(sms['txn_date'] ?? '');
      if (dt == null || dt.year != now.year || dt.month != now.month) continue;

      final digits = (sms['account_or_card'] ?? '').toString();
      String? mt;
      for (var entry in cardMap.entries) {
        if (_isSameCard(digits, entry.key)) {
          mt = entry.value;
          break;
        }
      }
      if (mt == null) continue;

      final amt = (sms['amount'] ?? 0).toDouble();
      final txn = (sms['type'] ?? '').toString().toLowerCase();

      if (mt == 'credit' && txn == 'expense') totalCreditExpense += amt;
      if (mt == 'debit') {
        if (txn == 'income') totalDebitIncome += amt;
        if (txn == 'expense') totalDebitExpense += amt;
      }
    }

    setState(() {});
  }

  void _calculateMonthlyTotals() {
    monthlyTotals = {};
    final smsList = parsedBankSms['parsed_sms'] as List<dynamic>? ?? [];
    if (smsList.isEmpty || createdAccounts.isEmpty) return;

    final cardMap = {
      for (var c in createdAccounts) c['cardNumber']: c['cardType']
    };

    final now = DateTime.now();
    for (int i = 0; i < 12; i++) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      monthlyTotals[key] = {
        'credit_expense': 0.0,
        'debit_income': 0.0,
        'debit_expense': 0.0,
      };
    }

    for (final sms in smsList) {
      final dt = DateTime.tryParse(sms['txn_date'] ?? '');
      if (dt == null) continue;

      final key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      final bucket = monthlyTotals[key];
      if (bucket == null) continue;

      final digits = (sms['account_or_card'] ?? '').toString();
      String? mt;
      for (var entry in cardMap.entries) {
        if (_isSameCard(digits, entry.key)) {
          mt = entry.value;
          break;
        }
      }
      if (mt == null) continue;

      final amt = (sms['amount'] ?? 0).toDouble();
      final txn = (sms['type'] ?? '').toString().toLowerCase();

      if (mt == 'credit' && txn == 'expense') {
        bucket['credit_expense'] = (bucket['credit_expense'] ?? 0) + amt;
      } else if (mt == 'debit') {
        if (txn == 'income') {
          bucket['debit_income'] = (bucket['debit_income'] ?? 0) + amt;
        } else if (txn == 'expense') {
          bucket['debit_expense'] = (bucket['debit_expense'] ?? 0) + amt;
        }
      }
    }

    setState(() {});
  }

  /// ✅ Dummy method to fix missing method error
  void _checkWarnings() {
    // You can implement actual warning logic here if needed
  }

  Future<void> _navigateToAccountCreation() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => AccountCreationPage()),
    );

    if (result != null && mounted) {
      final fullNumber = normalizeCardNumber(result['cardNumber'] ?? '');
      final type = (result['cardType'] ?? '').toLowerCase();

      if (createdAccounts.any((c) => c['cardNumber'] == fullNumber)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This card already exists')),
        );
        return;
      }

      createdAccounts.add({
        'docId': DateTime.now().millisecondsSinceEpoch.toString(),
        'bankName': result['bankName'] ?? 'Unknown',
        'cardType': type,
        'cardNumber': fullNumber,
      });

      await _fetchAndProcessSms();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget colorfulCard(
        String title, double amount, IconData icon, Color color) {
      return Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: color.withOpacity(0.85),
        child: ListTile(
          leading: Icon(icon, color: Colors.white),
          title: Text(
            title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
          trailing: Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart E‑Wallet Dashboard'),
        backgroundColor: Colors.deepPurple.shade400,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAccountCreation,
        icon: const Icon(Icons.add),
        label: const Text('Add Card'),
        backgroundColor: Colors.deepPurple.shade400,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchAndProcessSms,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    apiResponseText,
                    style: theme.textTheme.bodyMedium,
                  ),

                  const SizedBox(height: 16),

                  // === Reminders section inserted here ===
                  if (reminders != null && reminders!.isNotEmpty) ...[
                    Text(
                      'Upcoming Bill Reminders',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...reminders!.map((reminder) {
                      final utility = reminder['utility'] ?? 'Utility';
                      final amount = reminder['amount'] ?? 0.0;
                      final dueDate = reminder['due_date'] ?? 'Unknown Date';

                      return Card(
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.notifications_active,
                              color: Colors.deepPurple),
                          title: Text('$utility Bill'),
                          subtitle: Text('Amount: Rs. $amount\nDue: $dueDate'),
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 16),
                  ],
                  // === End of Reminders section ===

                  colorfulCard('Total Credit Expense', totalCreditExpense,
                      Icons.credit_card, Colors.redAccent),
                  colorfulCard('Total Debit Income', totalDebitIncome,
                      Icons.arrow_downward, Colors.green),
                  colorfulCard('Total Debit Expense', totalDebitExpense,
                      Icons.arrow_upward, Colors.orange),
                  const SizedBox(height: 24),
                  Text(
                    'Your Cards (${createdAccounts.length})',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...createdAccounts.map((card) {
                    final cardNumber = card['cardNumber'] as String;
                    final bankName = card['bankName'] as String;
                    final cardType = card['cardType'] as String;
                    final last4 = cardNumber.substring(cardNumber.length - 4);

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 3,
                      child: ListTile(
                        title: Text(
                            '$bankName - ${cardType[0].toUpperCase()}${cardType.substring(1)} Card'),
                        subtitle: Text('•••• $last4'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CardDetailPage(
                                bankName: bankName,
                                cardNumber: cardNumber,
                                cardType: cardType,
                                smsText: cardNumber,
                                fullBankSms: parsedBankSms,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.bar_chart),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple.shade300,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MonthlySummaryPage(
                            monthlyTotals: monthlyTotals,
                          ),
                        ),
                      );
                    },
                    label: const Text(
                      'View Monthly Summary',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
