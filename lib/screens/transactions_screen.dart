import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_helper.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/db/database_helper.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/mini_bar_chart_card.dart';
import 'add_transaction_screen.dart';
import 'balance_adjustment_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _repo = TransactionRepository();
  List<TransactionModel> _transactions = [];
  List<Map<String, dynamic>> _sevenDayFlow = [];
  String _filter = 'All';
  bool _isLoading = true;

  final _filters = [
    'All',
    'Income',
    'Expense',
    'Transfer',
    'Adjustment',
    'Today',
    'This Month',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final today = DateHelper.todayIso();
      final sevenDays = DateHelper.lastNDays(7);
      final flow = await _repo.getDailyFlowBetweenDates(sevenDays.first, today);

      List<TransactionModel> txList;
      switch (_filter) {
        case 'Income':
          txList = await _repo.getTransactionsByType('income');
          break;
        case 'Expense':
          txList = await _repo.getTransactionsByType('expense');
          break;
        case 'Transfer':
          txList = await _repo.getTransactionsByTypes([
            AppConstants.transferOut,
            AppConstants.transferIn,
          ]);
          break;
        case 'Adjustment':
          txList = await _repo.getTransactionsByTypes([
            AppConstants.adjustmentAdd,
            AppConstants.adjustmentSub,
          ]);
          break;
        case 'Today':
          txList = await _repo.getTransactionsByDate(today);
          break;
        case 'This Month':
          txList = await _repo.getTransactionsBetweenDates(
            DateHelper.startOfCurrentMonthIso(),
            DateHelper.endOfCurrentMonthIso(),
          );
          break;
        default:
          txList = await _repo.getTransactions();
      }

      if (!mounted) return;
      setState(() {
        _transactions = txList;
        _sevenDayFlow = flow;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  // Group transactions by date
  Map<String, List<TransactionModel>> _grouped() {
    final map = <String, List<TransactionModel>>{};
    for (final tx in _transactions) {
      map.putIfAbsent(tx.transactionDate, () => []).add(tx);
    }
    return map;
  }

  Future<void> _deleteTransaction(TransactionModel tx) async {
    final accountRepo = _AccountRepoShim();
    await accountRepo.reverseAndDelete(tx);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _grouped();
    final sortedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final sevenDays = DateHelper.lastNDays(7);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Transactions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTransaction,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Transaction',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          // Filter chips
          Container(
            color: AppColors.backgroundLight,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: _filters.map((f) {
                  final isSelected = _filter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(f),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() => _filter = f);
                        _loadData();
                      },
                      backgroundColor: AppColors.background,
                      selectedColor: AppColors.primary,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        fontSize: 12,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                          width: 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // 7-day mini chart
                        MiniBarChartCard(data: _sevenDayFlow, days: sevenDays),
                        const SizedBox(height: 16),

                        if (_transactions.isEmpty)
                          EmptyState(
                            icon: Icons.swap_horiz,
                            title: 'No transactions yet',
                            subtitle: 'Add your first income or expense.',
                          )
                        else
                          ...sortedDates.map((date) {
                            final txs = grouped[date]!;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    DateHelper.formatDisplayDate(date),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                ...txs.map(
                                  (tx) => TransactionTile(
                                    transaction: tx,
                                    onEdit: () => _openEditTransaction(tx),
                                    onDelete: () => _confirmDelete(tx),
                                  ),
                                ),
                              ],
                            );
                          }),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _openAddTransaction() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
    );
    _loadData();
  }

  void _openEditTransaction(TransactionModel tx) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _isAdjustment(tx)
            ? BalanceAdjustmentScreen(transactionToEdit: tx)
            : AddTransactionScreen(transactionToEdit: tx),
      ),
    );
    _loadData();
  }

  bool _isAdjustment(TransactionModel tx) {
    return tx.type == AppConstants.adjustmentAdd ||
        tx.type == AppConstants.adjustmentSub;
  }

  void _confirmDelete(TransactionModel tx) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: AppColors.backgroundLight,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.expense.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_rounded,
                color: AppColors.expense,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Delete Transaction?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This will reverse the balance effect and permanently delete this transaction.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _deleteTransaction(tx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.expense,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Delete',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Thin shim to avoid circular imports – handles delete + balance reverse
class _AccountRepoShim {
  Future<void> reverseAndDelete(TransactionModel tx) async {
    final txRepo = TransactionRepository();
    final db = await DatabaseHelper.instance.database;

    // Get account
    final accountMaps = await db.query(
      'accounts',
      where: 'id = ?',
      whereArgs: [tx.accountId],
    );
    if (accountMaps.isEmpty) {
      await txRepo.deleteTransaction(tx.id!);
      return;
    }
    final currentBalance = (accountMaps.first['current_balance'] as num)
        .toDouble();
    final newBalance = currentBalance - _balanceDelta(tx.type, tx.amount);

    await db.update(
      'accounts',
      {
        'current_balance': newBalance,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [tx.accountId],
    );
    await txRepo.deleteTransaction(tx.id!);
  }

  double _balanceDelta(String type, double amount) {
    switch (type) {
      case AppConstants.income:
      case AppConstants.transferIn:
      case AppConstants.adjustmentAdd:
        return amount;
      case AppConstants.expense:
      case AppConstants.transferOut:
      case AppConstants.adjustmentSub:
        return -amount;
      default:
        return 0;
    }
  }
}
