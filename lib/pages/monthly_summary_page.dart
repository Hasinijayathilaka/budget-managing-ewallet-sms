import 'package:flutter/material.dart';

class MonthlySummaryPage extends StatelessWidget {
  final Map<String, Map<String, double>> monthlyTotals;

  const MonthlySummaryPage({super.key, required this.monthlyTotals});

  @override
  Widget build(BuildContext context) {
    if (monthlyTotals.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text("Monthly Summary")),
        body: const Center(
          child: Text(
            "No data available.",
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    final keys = monthlyTotals.keys.toList()
      ..sort((a, b) => b.compareTo(a)); // descending order

    return Scaffold(
      appBar: AppBar(
        title: const Text("Monthly Summary"),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: keys.length,
        itemBuilder: (context, i) {
          final key = keys[i];
          final m = monthlyTotals[key]!;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatMonthYear(key),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(
                    icon: Icons.credit_card,
                    label: 'Credit Expense',
                    amount: m['credit_expense'] ?? 0.0,
                    color: Colors.red.shade600,
                  ),
                  const SizedBox(height: 8),
                  _buildSummaryRow(
                    icon: Icons.account_balance_wallet,
                    label: 'Debit Income',
                    amount: m['debit_income'] ?? 0.0,
                    color: Colors.green.shade600,
                  ),
                  const SizedBox(height: 8),
                  _buildSummaryRow(
                    icon: Icons.shopping_cart,
                    label: 'Debit Expense',
                    amount: m['debit_expense'] ?? 0.0,
                    color: Colors.red.shade400,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryRow({
    required IconData icon,
    required String label,
    required double amount,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          'Rs. ${amount.toStringAsFixed(2)}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  String _formatMonthYear(String key) {
    final parts = key.split('-');
    final year = parts[0];
    final month = int.tryParse(parts[1]) ?? 1;
    const monthNames = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${monthNames[month]} $year';
  }
}
