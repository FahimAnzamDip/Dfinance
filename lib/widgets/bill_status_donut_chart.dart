import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants/app_colors.dart';

/// Bill status donut chart showing due today, upcoming, overdue, and paid.
class BillStatusDonutChart extends StatelessWidget {
  final int dueToday;
  final int upcoming;
  final int overdue;
  final int paid;

  const BillStatusDonutChart({
    super.key,
    required this.dueToday,
    required this.upcoming,
    required this.overdue,
    required this.paid,
  });

  @override
  Widget build(BuildContext context) {
    final total = dueToday + upcoming + overdue + paid;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bill Status',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (total == 0)
            const Center(
              child: Text(
                'Add bills to see bill status.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: PieChart(
                    PieChartData(
                      sections: _buildSections(total),
                      centerSpaceRadius: 28,
                      sectionsSpace: 2,
                      startDegreeOffset: -90,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legendItem(AppColors.expense, 'Overdue', overdue),
                      const SizedBox(height: 6),
                      _legendItem(AppColors.warning, 'Due Today', dueToday),
                      const SizedBox(height: 6),
                      _legendItem(AppColors.upcoming, 'Upcoming', upcoming),
                      const SizedBox(height: 6),
                      _legendItem(AppColors.income, 'Paid', paid),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildSections(int total) {
    final items = [
      (overdue, AppColors.expense),
      (dueToday, AppColors.warning),
      (upcoming, AppColors.upcoming),
      (paid, AppColors.income),
    ];

    return items
        .where((e) => e.$1 > 0)
        .map(
          (e) => PieChartSectionData(
            value: e.$1.toDouble(),
            color: e.$2,
            radius: 28,
            showTitle: false,
          ),
        )
        .toList();
  }

  Widget _legendItem(Color color, String label, int count) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
