import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../data/models/account_model.dart';
import '../core/utils/currency_helper.dart';

/// Horizontal bar chart for account balances.
class AccountBalanceBarChart extends StatelessWidget {
  final List<AccountModel> accounts;

  const AccountBalanceBarChart({super.key, required this.accounts});

  Color _colorForType(String type) {
    switch (type) {
      case 'Cash': return AppColors.primary;
      case 'Bank': return AppColors.chartBlue;
      case 'bKash': return const Color(0xFFE91E63);
      case 'Nagad': return const Color(0xFFFF5722);
      case 'Rocket': return AppColors.transfer;
      default: return AppColors.chartGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (accounts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: AppColors.glassDecoration(radius: 16),
        child: const Center(
          child: Text(
            'Add accounts to see balance breakdown.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final positiveAccounts = accounts.where((a) => a.currentBalance > 0).toList();
    final maxBalance = positiveAccounts.isEmpty
        ? 1.0
        : positiveAccounts
            .map((a) => a.currentBalance)
            .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Account Balance Breakdown',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...accounts.map((account) {
            final color = _colorForType(account.type);
            final ratio = maxBalance == 0
                ? 0.0
                : (account.currentBalance / maxBalance).clamp(0.0, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        account.name,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        CurrencyHelper.formatMoney(account.currentBalance),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: account.currentBalance >= 0
                              ? AppColors.textPrimary
                              : AppColors.expense,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  LayoutBuilder(
                    builder: (ctx, constraints) {
                      return Stack(
                        children: [
                          Container(
                            height: 8,
                            width: constraints.maxWidth,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Container(
                            height: 8,
                            width: constraints.maxWidth * ratio,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
