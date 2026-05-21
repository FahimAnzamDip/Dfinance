import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../data/models/transaction_model.dart';
import '../core/utils/currency_helper.dart';
import '../core/utils/date_helper.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isAdjustment =
        transaction.type == AppConstants.adjustmentAdd ||
        transaction.type == AppConstants.adjustmentSub;
    final isIncome =
        transaction.type == AppConstants.income ||
        transaction.type == AppConstants.transferIn;
    final isTransfer =
        transaction.type == AppConstants.transferOut ||
        transaction.type == AppConstants.transferIn;
    final color = isAdjustment
        ? AppColors.warning
        : isTransfer
        ? AppColors.transfer
        : isIncome
        ? AppColors.income
        : AppColors.expense;
    final icon = isAdjustment
        ? Icons.tune_rounded
        : isTransfer
        ? Icons.swap_horiz_rounded
        : isIncome
        ? Icons.arrow_downward_rounded
        : Icons.arrow_upward_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppColors.glassDecoration(radius: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.note?.isNotEmpty == true
                      ? transaction.note!
                      : transaction.category,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${transaction.category} • ${transaction.accountName ?? ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (transaction.transactionTime != null &&
                    transaction.transactionTime!.isNotEmpty)
                  Text(
                    DateHelper.formatTime(transaction.transactionTime),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    CurrencyHelper.formatSignedMoney(
                      transaction.amount,
                      transaction.type,
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  if (onDelete != null || onEdit != null)
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      color: AppColors.backgroundLight,
                      onSelected: (value) {
                        if (value == 'edit' && onEdit != null) onEdit!();
                        if (value == 'delete' && onDelete != null) onDelete!();
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            title: Text(
                              'Edit',
                              style: TextStyle(color: AppColors.textPrimary),
                            ),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: AppColors.expense,
                            ),
                            title: Text(
                              'Delete',
                              style: TextStyle(color: AppColors.expense),
                            ),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
