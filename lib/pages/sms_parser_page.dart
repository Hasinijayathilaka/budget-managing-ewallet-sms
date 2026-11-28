import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'sms_parser_service.dart'; // import service
import 'sms_service.dart';

class SmsParserPage extends StatefulWidget {
  @override
  _SmsParserPageState createState() => _SmsParserPageState();
}

class _SmsParserPageState extends State<SmsParserPage> {
  final List<TextEditingController> _controllers = List.generate(
    3,
    (index) => TextEditingController(),
  );

  Map<String, dynamic> _summaryByAccount = {};
  bool _loading = false;

  final Uri _apiUrl = Uri.parse('http://192.168.255.185:5000/parse_sms_bulk');

  @override
  void initState() {
    super.initState();
    _controllers[0].text =
        "POS/ATM Transaction Rs 1906.50 From A/C No 4605592007087288. Balance available Rs 6284.03 - Thank you for banking with BOC";
    _controllers[1].text =
        "Credited Rs 5000.00 to A/C No 4605592007087288. Avl Bal: Rs 11284.03 - BOC";
    _controllers[2].text =
        "POS/ATM Transaction Rs 1906.50 From A/C No 4605592007087280. Balance available Rs 6984.03 - Thank you for banking with BOC";
  }

  double parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  Future<void> parseSmsBulk() async {
    final smsList = _controllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (smsList.isEmpty) {
      setState(() {
        _summaryByAccount = {};
      });
      return;
    }

    setState(() {
      _loading = true;
      _summaryByAccount = {};
    });

    try {
      final response = await http.post(
        _apiUrl,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'sms_list': smsList}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final summaryRaw = data['summary'];
        final summary = summaryRaw != null
            ? Map<String, dynamic>.from(summaryRaw as Map)
            : <String, dynamic>{};

        setState(() {
          _summaryByAccount = summary;
        });
      } else {
        setState(() {
          _summaryByAccount = {
            'error': 'Error ${response.statusCode}: ${response.body}',
          };
        });
      }
    } catch (e) {
      setState(() {
        _summaryByAccount = {
          'error': 'Failed to connect: $e',
        };
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  // New: Fetch real SMS from phone and send to server
  Future<void> fetchRealSmsAndSend() async {
    setState(() {
      _loading = true;
      _summaryByAccount = {};
    });

    try {
      await fetchAndSendSmsToServer();
      // Optionally show a success message or refresh UI here
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Real SMS fetched and sent to server')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch/send real SMS: $e')),
      );
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parse Multiple SMS')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  ...List.generate(_controllers.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextField(
                        controller: _controllers[index],
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'SMS ${index + 1}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    );
                  }),

                  ElevatedButton(
                    onPressed: _loading ? null : parseSmsBulk,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          )
                        : const Text('Parse All SMS'),
                  ),

                  const SizedBox(height: 16),

                  // NEW BUTTON to fetch & send real SMS from phone
                  ElevatedButton(
                    onPressed: _loading ? null : fetchRealSmsAndSend,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      backgroundColor: Colors.green,
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                            ),
                          )
                        : const Text('Fetch & Send Real SMS'),
                  ),

                  const SizedBox(height: 16),

                  if (_summaryByAccount.isEmpty) ...[
                    const Text('Response will appear here...'),
                  ] else if (_summaryByAccount.containsKey('error')) ...[
                    Text(
                      _summaryByAccount['error']?.toString() ?? 'Unknown error',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ] else ...[
                    ..._summaryByAccount.entries.map((entry) {
                      final account = entry.key;
                      final accountData = entry.value is Map<String, dynamic>
                          ? Map<String, dynamic>.from(entry.value)
                          : {};

                      final income = parseDouble(accountData['total_income']);
                      final expense = parseDouble(accountData['total_expense']);
                      final balance =
                          parseDouble(accountData['latest_balance']);

                      final messages = (accountData['messages'] is List)
                          ? List<dynamic>.from(accountData['messages'])
                          : <dynamic>[];

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Account/Card: $account',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                  'Total Income: Rs ${income.toStringAsFixed(2)}'),
                              Text(
                                  'Total Expense: Rs ${expense.toStringAsFixed(2)}'),
                              Text(
                                  'Latest Balance: Rs ${balance.toStringAsFixed(2)}'),
                              const SizedBox(height: 8),
                              const Text(
                                'Messages:',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              ...messages.map((msg) {
                                final msgMap = (msg is Map)
                                    ? Map<String, dynamic>.from(msg)
                                    : <String, dynamic>{};
                                final msgJson =
                                    const JsonEncoder.withIndent('  ')
                                        .convert(msgMap);
                                return Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.all(8),
                                  color: Colors.grey[200],
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: SelectableText(
                                      msgJson,
                                      style: const TextStyle(
                                        fontFamily: 'Courier',
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
