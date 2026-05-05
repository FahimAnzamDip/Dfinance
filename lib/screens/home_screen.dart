import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/currency_helper.dart';
import '../core/utils/date_helper.dart';
import '../data/models/account_model.dart';
import '../data/models/bill_model.dart';
import '../data/models/recurring_income_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/recurring_income_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../widgets/account_balance_bar_chart.dart';
import '../widgets/balance_card.dart';
import '../widgets/bill_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/income_expense_flow_chart.dart';
import '../widgets/mini_bar_chart_card.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'add_account_screen.dart';
import 'add_bill_screen.dart';
import 'add_transaction_screen.dart';
import 'transfer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _accountRepo = AccountRepository();
  final _txRepo = TransactionRepository();
  final _billRepo = BillRepository();
  final _recurringRepo = RecurringIncomeRepository();

  double _totalBalance = 0;
  double _todayIncome = 0;
  double _todayExpense = 0;
  double _monthIncome = 0;
  double _monthExpense = 0;
  List<TransactionModel> _recentTransactions = [];
  List<BillModel> _upcomingBills = [];
  List<AccountModel> _accounts = [];
  List<Map<String, dynamic>> _sevenDayFlow = [];
  List<RecurringIncomeModel> _recurringIncomes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final today = DateHelper.todayIso();
      final monthStart = DateHelper.startOfCurrentMonthIso();
      final monthEnd = DateHelper.endOfCurrentMonthIso();
      final sevenDaysAgo = DateHelper.lastNDays(7).first;

      final results = await Future.wait([
        _accountRepo.getTotalBalance(),
        _txRepo.getTotalIncomeBetweenDates(today, today),
        _txRepo.getTotalExpenseBetweenDates(today, today),
        _txRepo.getTotalIncomeBetweenDates(monthStart, monthEnd),
        _txRepo.getTotalExpenseBetweenDates(monthStart, monthEnd),
        _txRepo.getTransactions(),
        _billRepo.getUpcomingBills(today),
        _accountRepo.getAccounts(),
        _txRepo.getDailyFlowBetweenDates(sevenDaysAgo, today),
        _recurringRepo.getActiveRecurringIncomes(),
      ]);

      if (!mounted) return;
      setState(() {
        _totalBalance = results[0] as double;
        _todayIncome = results[1] as double;
        _todayExpense = results[2] as double;
        _monthIncome = results[3] as double;
        _monthExpense = results[4] as double;
        _recentTransactions = (results[5] as List<TransactionModel>)
            .take(5)
            .toList();
        _upcomingBills = (results[6] as List<BillModel>).take(3).toList();
        _accounts = results[7] as List<AccountModel>;
        _sevenDayFlow = results[8] as List<Map<String, dynamic>>;
        _recurringIncomes = (results[9] as List<RecurringIncomeModel>)
            .take(3)
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sevenDays = DateHelper.lastNDays(7);
    final today = DateHelper.todayIso();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primary,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 0,
              backgroundColor: AppColors.backgroundLight,
              surfaceTintColor: Colors.transparent,
              pinned: true,
              title: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 15),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Dfinance',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
                  onPressed: _loadData,
                ),
              ],
            ),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Balance Card
                    BalanceCard(
                      title: 'Total Balance',
                      amount: CurrencyHelper.formatMoney(_totalBalance),
                    ),
                    const SizedBox(height: 16),

                    // Quick Actions
                    _QuickActions(
                      onAddExpense: () => _openAddTransaction('expense'),
                      onAddIncome: () => _openAddTransaction('income'),
                      onAddBill: _openAddBill,
                      onAddAccount: _openAddAccount,
                      onTransfer: _openTransfer,
                    ),
                    const SizedBox(height: 16),

                    // Today summary
                    Row(
                      children: [
                        Expanded(
                          child: SummaryCard(
                            title: "Today's Income",
                            amount: CurrencyHelper.formatMoney(_todayIncome),
                            icon: Icons.arrow_downward_rounded,
                            color: AppColors.income,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SummaryCard(
                            title: "Today's Expense",
                            amount: CurrencyHelper.formatMoney(_todayExpense),
                            icon: Icons.arrow_upward_rounded,
                            color: AppColors.expense,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Month summary
                    Row(
                      children: [
                        Expanded(
                          child: SummaryCard(
                            title: 'Month Income',
                            amount: CurrencyHelper.formatMoney(_monthIncome),
                            icon: Icons.trending_up,
                            color: AppColors.income,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SummaryCard(
                            title: 'Month Expense',
                            amount: CurrencyHelper.formatMoney(_monthExpense),
                            icon: Icons.trending_down,
                            color: AppColors.expense,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Net this month
                    SummaryCard(
                      title: 'Net This Month',
                      amount: CurrencyHelper.formatSignedMoney(
                        (_monthIncome - _monthExpense).abs(),
                        _monthIncome >= _monthExpense ? 'income' : 'expense',
                      ),
                      icon: Icons.account_balance,
                      color: _monthIncome >= _monthExpense
                          ? AppColors.income
                          : AppColors.expense,
                    ),
                    const SizedBox(height: 16),

                    // Income vs Expense Flow chart
                    IncomeExpenseFlowChart(
                      income: _monthIncome,
                      expense: _monthExpense,
                    ),
                    const SizedBox(height: 12),

                    // 7-day chart
                    MiniBarChartCard(data: _sevenDayFlow, days: sevenDays),
                    const SizedBox(height: 12),

                    // Account balance breakdown
                    AccountBalanceBarChart(accounts: _accounts),
                    const SizedBox(height: 16),

                    // Upcoming bills
                    if (_upcomingBills.isNotEmpty) ...[
                      const Text(
                        'Upcoming Bills',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._upcomingBills.map((bill) => BillCard(bill: bill)),
                      const SizedBox(height: 16),
                    ],

                    // Recurring Income section
                    if (_recurringIncomes.isNotEmpty) ...[
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Recurring Income',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.income.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${_recurringIncomes.length} active',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.income,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ..._recurringIncomes.map(
                        (item) =>
                            _RecurringIncomeHomeCard(item: item, today: today),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Recent transactions
                    const Text(
                      'Recent Transactions',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_recentTransactions.isEmpty)
                      EmptyState(
                        icon: Icons.swap_horiz,
                        title: 'No transactions yet',
                        subtitle: 'Add your first income or expense.',
                        buttonLabel: 'Add Transaction',
                        onButton: () => _openAddTransaction('expense'),
                      )
                    else
                      ..._recentTransactions.map(
                        (tx) => TransactionTile(transaction: tx),
                      ),

                    const SizedBox(height: 80),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openAddTransaction(String type) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(initialType: type),
      ),
    );
    _loadData();
  }

  void _openAddBill() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddBillScreen()),
    );
    _loadData();
  }

  void _openAddAccount() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddAccountScreen()),
    );
    _loadData();
  }

  void _openTransfer() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TransferScreen()),
    );
    _loadData();
  }
}

/// Compact recurring income card shown on home screen.
class _RecurringIncomeHomeCard extends StatelessWidget {
  final RecurringIncomeModel item;
  final String today;

  const _RecurringIncomeHomeCard({required this.item, required this.today});

  @override
  Widget build(BuildContext context) {
    final isDue = item.nextDate.compareTo(today) <= 0;
    final daysUntil = DateTime.parse(
      item.nextDate,
    ).difference(DateTime.parse(today)).inDays;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDue
              ? AppColors.income.withValues(alpha: 0.3)
              : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.income.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.repeat_rounded,
              color: AppColors.income,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.frequency.substring(0, 1).toUpperCase()}${item.frequency.substring(1)} • Next: ${DateHelper.formatDisplayDate(item.nextDate)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyHelper.formatMoney(item.amount),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.income,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isDue
                      ? AppColors.income.withValues(alpha: 0.15)
                      : AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  isDue ? 'Due Now' : 'In ${daysUntil}d',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isDue ? AppColors.income : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onAddExpense;
  final VoidCallback onAddIncome;
  final VoidCallback onAddBill;
  final VoidCallback onAddAccount;
  final VoidCallback onTransfer;

  const _QuickActions({
    required this.onAddExpense,
    required this.onAddIncome,
    required this.onAddBill,
    required this.onAddAccount,
    required this.onTransfer,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _action(
          Icons.remove_circle_outline,
          'Expense',
          AppColors.expense,
          onAddExpense,
        ),
        const SizedBox(width: 8),
        _action(
          Icons.add_circle_outline,
          'Income',
          AppColors.income,
          onAddIncome,
        ),
        const SizedBox(width: 8),
        _action(
          Icons.receipt_long_outlined,
          'Bill',
          AppColors.warning,
          onAddBill,
        ),
        const SizedBox(width: 8),
        _action(
          Icons.account_balance_wallet_outlined,
          'Account',
          AppColors.chartBlue,
          onAddAccount,
        ),
        const SizedBox(width: 8),
        _action(
          Icons.swap_horiz_rounded,
          'Transfer',
          AppColors.transfer,
          onTransfer,
        ),
      ],
    );
  }

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
