import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CardDetailPage extends StatefulWidget {
  final String bankName;
  final String cardNumber;
  final String cardType;
  final String smsText;
  final Map<String, dynamic> fullBankSms;

  const CardDetailPage({
    Key? key,
    required this.bankName,
    required this.cardNumber,
    required this.cardType,
    required this.smsText,
    required this.fullBankSms,
  }) : super(key: key);

  @override
  State<CardDetailPage> createState() => _CardDetailPageState();
}

class _CardDetailPageState extends State<CardDetailPage> {
  late Future<Map<String, dynamic>> cardDetails;
  bool _hasShownWarning = false;

  @override
  void initState() {
    super.initState();
    cardDetails = _loadCardData();
  }

  Future<Map<String, dynamic>> _loadCardData() async {
    final List<dynamic> parsedSms =
        widget.fullBankSms['parsed_sms'] as List<dynamic>? ?? [];

    final cleanedTargetCard = widget.cardNumber.replaceAll(RegExp(r'\D'), '');

    // Filter transactions relevant to this card
    List<Map<String, dynamic>> relevantTxns = parsedSms
        .where((sms) {
          final acc = (sms['account_or_card'] ?? '') as String;
          final cleanedSmsCard = acc.replaceAll(RegExp(r'\D'), '');
          if (cleanedSmsCard.isEmpty || cleanedTargetCard.isEmpty) return false;

          // Exact match if same length
          if (cleanedSmsCard.length == cleanedTargetCard.length) {
            return cleanedSmsCard == cleanedTargetCard;
          }

          // Otherwise, allow match if cleanedTargetCard ends with cleanedSmsCard (last 3+ digits)
          if (cleanedSmsCard.length >= 3 &&
              cleanedTargetCard.endsWith(cleanedSmsCard)) {
            return true;
          }
          return false;
        })
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    // Monthly summary over last 12 months
    final Map<String, Map<String, double>> monthlySummary = {};
    final DateFormat ymFormat = DateFormat('yyyy-MM');
    final DateTime now = DateTime.now();

    for (var sms in relevantTxns) {
      final dateStr = (sms['txn_date'] ?? '') as String;
      DateTime? dt;
      try {
        dt = DateTime.parse(dateStr);
      } catch (_) {
        dt = null;
      }
      if (dt == null) continue;

      final diffInMonths = (now.year - dt.year) * 12 + (now.month - dt.month);
      if (diffInMonths < 0 || diffInMonths >= 12) continue;

      final ym = ymFormat.format(dt);
      final type = (sms['type'] ?? '').toString().toLowerCase();
      final amountRaw = sms['amount'];
      final amount = (amountRaw is num) ? amountRaw.toDouble() : 0.0;

      monthlySummary.putIfAbsent(ym, () => {'income': 0.0, 'expense': 0.0});
      if (type == 'income') {
        monthlySummary[ym]!['income'] =
            (monthlySummary[ym]!['income'] ?? 0.0) + amount;
      } else if (type == 'expense') {
        monthlySummary[ym]!['expense'] =
            (monthlySummary[ym]!['expense'] ?? 0.0) + amount;
      }
    }

    // Last 12 months in descending order from current month
    final last12Months = List.generate(12, (i) {
      final month = DateTime(now.year, now.month - i, 1);
      return ymFormat.format(month);
    });

    final last12Summary = last12Months.map((ym) {
      return {
        'month': ym,
        'income': monthlySummary[ym]?['income'] ?? 0.0,
        'expense': monthlySummary[ym]?['expense'] ?? 0.0,
      };
    }).toList();

    final currentMonth = ymFormat.format(now);
    final currentIncome = monthlySummary[currentMonth]?['income'] ?? 0.0;
    final currentExpense = monthlySummary[currentMonth]?['expense'] ?? 0.0;

    // Show spending alert if no income but expenses this month
    if (!_hasShownWarning && currentIncome == 0 && currentExpense > 0) {
      _hasShownWarning = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Spending Alert'),
              content:
                  const Text('No income detected for this card this month.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      });
    }

    final balanceRaw =
        relevantTxns.isNotEmpty ? relevantTxns.first['balance'] : 0.0;
    final balance = (balanceRaw is num) ? balanceRaw.toDouble() : 0.0;

    return {
      'currentIncome': currentIncome,
      'currentExpense': currentExpense,
      'last12MonthsSummary': last12Summary,
      'transactions': relevantTxns.take(5).toList(),
      'balance': balance,
    };
  }

  String _formatMonth(String ym) {
    try {
      return DateFormat('MMMM yyyy').format(DateFormat('yyyy-MM').parse(ym));
    } catch (_) {
      return ym;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.bankName} • ${widget.cardType}'),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: cardDetails,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No data available'));
          }

          final data = snapshot.data!;
          final txns = data['transactions'] as List<dynamic>;
          final hist = data['last12MonthsSummary'] as List<dynamic>;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMonthlyOverview(data, colorScheme, theme),
                const SizedBox(height: 28),
                _buildRecentTransactions(txns, theme),
                const SizedBox(height: 28),
                _buildMonthlySummary(hist, theme, colorScheme),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthlyOverview(
      Map<String, dynamic> data, ColorScheme cs, ThemeData th) {
    final isCredit = widget.cardType.toLowerCase() == 'credit';
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: cs.surfaceVariant,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('This Month Overview',
                style: th.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                if (!isCredit)
                  _buildTile(
                      'Income', data['currentIncome'] as double, Colors.green),
                _buildTile(
                    'Expense', data['currentExpense'] as double, Colors.red),
                _buildTile('Balance', data['balance'] as double, Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(List<dynamic> txns, ThemeData th) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Latest Transactions',
            style: th.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        txns.isEmpty
            ? const Text('No recent transactions.')
            : ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: txns.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final t = txns[i] as Map<String, dynamic>;
                  return Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      tileColor: th.colorScheme.surfaceVariant.withOpacity(0.3),
                      leading: CircleAvatar(
                        backgroundColor:
                            (t['type'] == 'income') ? Colors.green : Colors.red,
                        child: Icon(
                            (t['type'] == 'income')
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            color: Colors.white),
                      ),
                      title: Text(t['original_text'] ?? '',
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('Rs ${t['amount']}'),
                    ),
                  );
                },
              ),
      ],
    );
  }

  Widget _buildMonthlySummary(
      List<dynamic> hist, ThemeData th, ColorScheme cs) {
    final isCredit = widget.cardType.toLowerCase() == 'credit';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Last 12 Months Summary',
            style: th.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: hist.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final m = hist[i] as Map<String, dynamic>;
              return Container(
                width: 150,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surfaceVariant,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 4)
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_formatMonth(m['month'] ?? ''),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    if (!isCredit)
                      Text(
                          'Income: Rs ${(m['income'] as double).toStringAsFixed(2)}',
                          style: const TextStyle(color: Colors.green)),
                    if (!isCredit) const SizedBox(height: 6),
                    Text(
                        'Expense: Rs ${(m['expense'] as double).toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.red)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTile(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('Rs ${amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
