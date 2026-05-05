import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../data/models/account_model.dart';
import '../core/utils/currency_helper.dart';
import '../core/utils/date_helper.dart';

class AccountCard extends StatelessWidget {
  final AccountModel account;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AccountCard({
    super.key,
    required this.account,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  IconData _icon() {
    switch (account.type) {
      case 'Cash': return Icons.payments_outlined;
      case 'Bank': return Icons.account_balance_outlined;
      case 'bKash': return Icons.phone_android_outlined;
      case 'Nagad': return Icons.mobile_friendly_outlined;
      case 'Rocket': return Icons.rocket_launch_outlined;
      default: return Icons.wallet_outlined;
    }
  }

  Color _typeColor() {
    switch (account.type) {
      case 'Cash': return AppColors.primary;
      case 'Bank': return AppColors.chartBlue;
      case 'bKash': return const Color(0xFFE91E63);
      case 'Nagad': return const Color(0xFFFF5722);
      case 'Rocket': return AppColors.transfer;
      default: return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _typeColor();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: AppColors.glassDecoration(radius: 16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_icon(), color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    account.type,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (account.updatedAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Updated ${DateHelper.formatDisplayDate(account.updatedAt!.substring(0, 10))}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyHelper.formatMoney(account.currentBalance),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: account.currentBalance >= 0 ? AppColors.textPrimary : AppColors.expense,
                      ),
                    ),
                    if (onEdit != null || onDelete != null)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, size: 18, color: AppColors.textSecondary),
                        padding: EdgeInsets.zero,
                        color: AppColors.backgroundLight,
                        onSelected: (value) {
                          if (value == 'edit' && onEdit != null) onEdit!();
                          if (value == 'delete' && onDelete != null) onDelete!();
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              leading: Icon(Icons.edit_outlined, size: 20, color: AppColors.textSecondary),
                              title: Text('Edit', style: TextStyle(color: AppColors.textPrimary)),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: ListTile(
                              leading: Icon(Icons.delete_outline, size: 20, color: AppColors.expense),
                              title: Text('Delete', style: TextStyle(color: AppColors.expense)),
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
      ),
    );
  }
}
