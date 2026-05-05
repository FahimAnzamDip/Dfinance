import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_helper.dart';

/// Mini bar chart showing last 7 days income/expense trend.
class MiniBarChartCard extends StatelessWidget {
  /// List of {date, income, expense} maps from getDailyFlowBetweenDates
  final List<Map<String, dynamic>> data;
  final List<String> days;

  const MiniBarChartCard({
    super.key,
    required this.data,
    required this.days,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty && days.isEmpty) {
      return _emptyCard();
    }

    // Build a map for quick lookup
    final Map<String, Map<String, dynamic>> byDate = {
      for (final row in data) row['transaction_date'] as String: row,
    };

    final groups = <BarChartGroupData>[];
    for (int i = 0; i < days.length; i++) {
      final d = days[i];
      final income = (byDate[d]?['income'] as num?)?.toDouble() ?? 0;
      final expense = (byDate[d]?['expense'] as num?)?.toDouble() ?? 0;
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: income,
              color: AppColors.income,
              width: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            BarChartRodData(
              toY: expense,
              color: AppColors.expense,
              width: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ],
          barsSpace: 2,
        ),
      );
    }

    final allValues = data
        .expand((d) => [(d['income'] as num?)?.toDouble() ?? 0, (d['expense'] as num?)?.toDouble() ?? 0])
        .toList();
    final maxY = allValues.isEmpty ? 1000.0 : (allValues.reduce((a, b) => a > b ? a : b) * 1.2).clamp(1.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '7-Day Money Flow',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              _legend(AppColors.income, 'Income'),
              const SizedBox(width: 10),
              _legend(AppColors.expense, 'Expense'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                barGroups: groups,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.border,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= days.length) return const SizedBox();
                        final label = DateHelper.shortLabel(days[idx]);
                        final parts = label.split(' ');
                        return Text(
                          parts.length > 1 ? parts[1] : label,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        );
                      },
                      reservedSize: 20,
                    ),
                  ),
                ),
                barTouchData: BarTouchData(enabled: false),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _emptyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 16),
      child: const Center(
        child: Text(
          'No data for the last 7 days',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
