import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/currency_helper.dart';
import '../data/repositories/account_repository.dart';
import '../data/models/account_model.dart';
import '../widgets/balance_card.dart';
import '../widgets/account_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/account_balance_bar_chart.dart';
import '../data/db/database_helper.dart';
import 'add_account_screen.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  final _repo = AccountRepository();
  List<AccountModel> _accounts = [];
  double _totalBalance = 0;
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
      final accounts = await _repo.getAccounts();
      final total = await _repo.getTotalBalance();
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _totalBalance = total;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Accounts',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddAccount,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Account', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _loadData,
              child: _accounts.isEmpty
                  ? ListView(
                      children: [
                        EmptyState(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'No accounts yet',
                          subtitle: 'Add your first account to start tracking money.',
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        BalanceCard(
                          title: 'Total Balance',
                          amount: CurrencyHelper.formatMoney(_totalBalance),
                        ),
                        const SizedBox(height: 16),
                        AccountBalanceBarChart(accounts: _accounts),
                        const SizedBox(height: 16),
                        const Text(
                          'Your Accounts',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ..._accounts.map(
                          (account) => AccountCard(
                            account: account,
                            onTap: () => _editAccount(account),
                            onEdit: () => _editAccount(account),
                            onDelete: () => _confirmDelete(account),
                          ),
                        ),
                        const SizedBox(height: 80),
                      ],
                    ),
            ),
    );
  }

  void _openAddAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddAccountScreen()),
    );
    _loadData();
  }

  void _editAccount(AccountModel account) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddAccountScreen(accountToEdit: account)),
    );
    _loadData();
  }

  void _confirmDelete(AccountModel account) {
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
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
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
              'Delete Account?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'This will delete "${account.name}" and all its transaction history. This action cannot be undone.',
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _deleteAccount(account);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.expense,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Future<void> _deleteAccount(AccountModel account) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      // Manual cascade delete for MVP simplicity
      await txn.delete('transactions', where: 'account_id = ?', whereArgs: [account.id]);
      await txn.delete('bills', where: 'account_id = ?', whereArgs: [account.id]);
      await txn.delete('recurring_income', where: 'account_id = ?', whereArgs: [account.id]);
      await txn.delete('accounts', where: 'id = ?', whereArgs: [account.id]);
    });
    _loadData();
  }
}
