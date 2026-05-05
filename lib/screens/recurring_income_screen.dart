import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_helper.dart';
import '../core/utils/currency_helper.dart';
import '../data/models/recurring_income_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/recurring_income_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/account_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/recurring_income_timeline_card.dart';
import 'add_recurring_income_screen.dart';

class RecurringIncomeScreen extends StatefulWidget {
  const RecurringIncomeScreen({super.key});

  @override
  State<RecurringIncomeScreen> createState() => _RecurringIncomeScreenState();
}

class _RecurringIncomeScreenState extends State<RecurringIncomeScreen> {
  final _repo = RecurringIncomeRepository();
  final _txRepo = TransactionRepository();
  final _accountRepo = AccountRepository();
  List<RecurringIncomeModel> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final items = await _repo.getRecurringIncomes();
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _generateTransaction(RecurringIncomeModel item) async {
    try {
      final now = DateTime.now().toIso8601String();
      final today = DateHelper.todayIso();
      final time = DateHelper.currentTimeHm();

      final transaction = TransactionModel(
        type: 'income',
        amount: item.amount,
        accountId: item.accountId,
        category: item.category,
        note: 'Recurring income: ${item.name}',
        transactionDate: today,
        transactionTime: time,
        createdAt: now,
      );

      await _txRepo.createTransaction(transaction);

      // Update account balance
      final account = await _accountRepo.getAccountById(item.accountId);
      if (account != null) {
        await _accountRepo.updateAccountBalance(
          item.accountId,
          account.currentBalance + item.amount,
        );
      }

      // Update next date
      final nextDate = DateHelper.addFrequencyToDate(item.nextDate, item.frequency);
      await _repo.updateNextDate(item.id!, nextDate);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction generated successfully'),
          backgroundColor: AppColors.income,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong'),
          backgroundColor: AppColors.expense,
        ),
      );
    }
  }

  Future<void> _deleteItem(RecurringIncomeModel item) async {
    await _repo.deleteRecurringIncome(item.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recurring income deleted')),
    );
    _loadData();
  }

  void _editItem(RecurringIncomeModel item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddRecurringIncomeScreen(initialItem: item),
      ),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateHelper.todayIso();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Recurring Income', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Income', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _loadData,
              child: _items.isEmpty
                  ? ListView(
                      children: [
                        EmptyState(
                          icon: Icons.repeat,
                          title: 'No recurring income yet',
                          subtitle: 'Add salary or regular income to track it easily.',
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        RecurringIncomeTimelineCard(items: _items),
                        const SizedBox(height: 16),
                        const Text(
                          'All Recurring Income',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ..._items.map((item) => _RecurringCard(
                          item: item,
                          today: today,
                          onGenerate: () => _generateTransaction(item),
                          onEdit: () => _editItem(item),
                          onDelete: () => _deleteItem(item),
                        )),
                        const SizedBox(height: 80),
                      ],
                    ),
            ),
    );
  }

  void _openAdd() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddRecurringIncomeScreen()),
    );
    _loadData();
  }
}

class _RecurringCard extends StatelessWidget {
  final RecurringIncomeModel item;
  final String today;
  final VoidCallback onGenerate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecurringCard({
    required this.item,
    required this.today,
    required this.onGenerate,
    required this.onEdit,
    required this.onDelete,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    await showModalBottomSheet(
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
              width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: AppColors.expense.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_rounded, color: AppColors.expense, size: 28),
            ),
            const SizedBox(height: 16),
            const Text(
              'Delete Recurring Income?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'This will permanently delete "${item.name}". This action cannot be undone.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onDelete();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.expense,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDue = item.nextDate.compareTo(today) <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppColors.income.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.repeat, color: AppColors.income, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: item.isActive
                                ? AppColors.income.withValues(alpha: 0.12)
                                : AppColors.textSecondary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.isActive ? 'Active' : 'Inactive',
                            style: TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w600,
                              color: item.isActive ? AppColors.income : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (isDue) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Due',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.warning),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${item.category} • ${item.frequency} • ${item.accountName ?? ''}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyHelper.formatMoney(item.amount),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.income),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                'Next: ${DateHelper.formatDisplayDate(item.nextDate)}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const Spacer(),
              // Edit button
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_outlined, size: 15, color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Delete button
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _confirmDelete(context),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.expense.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, size: 15, color: AppColors.expense),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: item.isActive ? onGenerate : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.income,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.border,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text(
                'Generate Transaction',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
