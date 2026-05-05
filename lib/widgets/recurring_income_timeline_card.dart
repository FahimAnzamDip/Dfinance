import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../data/models/recurring_income_model.dart';
import '../core/utils/currency_helper.dart';
import '../core/utils/date_helper.dart';

/// Timeline card for upcoming recurring income dates.
class RecurringIncomeTimelineCard extends StatelessWidget {
  final List<RecurringIncomeModel> items;

  const RecurringIncomeTimelineCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Upcoming Recurring Income',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Center(
              child: Text(
                'Add recurring income to see upcoming inflows.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            )
          else
            ...items.take(5).map((item) => _timelineItem(item)),
        ],
      ),
    );
  }

  Widget _timelineItem(RecurringIncomeModel item) {
    final today = DateHelper.todayIso();
    final isDue = item.nextDate.compareTo(today) <= 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDue
                  ? AppColors.warning.withValues(alpha: 0.15)
                  : AppColors.income.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.repeat,
              size: 16,
              color: isDue ? AppColors.warning : AppColors.income,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isDue)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Due',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  '${item.accountName ?? ''} • ${DateHelper.formatDisplayDate(item.nextDate)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            CurrencyHelper.formatMoney(item.amount),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.income,
            ),
          ),
        ],
      ),
    );
  }
}
