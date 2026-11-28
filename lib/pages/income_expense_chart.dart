import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class IncomeExpenseChart extends StatelessWidget {
  final List<double> income;
  final List<double> expenses;

  // Labels for the X axis
  final List<String> labels;

  IncomeExpenseChart({
    required this.income,
    required this.expenses,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    // Determine how many groups (bars) we need
    final int groupCount = labels.length;

    // Calculate max Y value for the chart
    final combined = <double>[];
    for (int i = 0; i < groupCount; i++) {
      combined.add(i < income.length ? income[i] : 0);
      combined.add(i < expenses.length ? expenses[i] : 0);
    }
    final maxY = combined.isNotEmpty
        ? (combined.reduce((a, b) => a > b ? a : b) * 1.2)
        : 10.0;

    return SizedBox(
      height: 300,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barGroups: List.generate(groupCount, (index) {
            final double incomeVal = index < income.length ? income[index] : 0;
            final double expenseVal =
                index < expenses.length ? expenses[index] : 0;

            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: incomeVal,
                  color: Colors.green,
                  width: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
                BarChartRodData(
                  toY: expenseVal,
                  color: Colors.red,
                  width: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
              barsSpace: 8, // space between income and expense bars
            );
          }),
          alignment: BarChartAlignment.spaceAround,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int index = value.toInt();
                  if (index >= 0 && index < labels.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(labels[index],
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: maxY / 5,
                getTitlesWidget: (value, meta) {
                  return Text(value.toInt().toString());
                },
              ),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}
