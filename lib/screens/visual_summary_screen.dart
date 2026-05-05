import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_helper.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/recurring_income_repository.dart';
import '../data/models/account_model.dart';
import '../data/models/recurring_income_model.dart';
import '../widgets/income_expense_flow_chart.dart';
import '../widgets/mini_bar_chart_card.dart';
import '../widgets/account_balance_bar_chart.dart';
import '../widgets/bill_status_donut_chart.dart';
import '../widgets/recurring_income_timeline_card.dart';

class VisualSummaryScreen extends StatefulWidget {
  const VisualSummaryScreen({super.key});

  @override
  State<VisualSummaryScreen> createState() => _VisualSummaryScreenState();
}

class _VisualSummaryScreenState extends State<VisualSummaryScreen> {
  final _txRepo = TransactionRepository();
  final _accountRepo = AccountRepository();
  final _billRepo = BillRepository();
  final _recurringRepo = RecurringIncomeRepository();

  double _monthIncome = 0;
  double _monthExpense = 0;
  List<Map<String, dynamic>> _monthFlow = [];
  List<AccountModel> _accounts = [];
  Map<String, int> _billCounts = {};
  List<RecurringIncomeModel> _recurringItems = [];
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
      final today = DateHelper.todayIso();
      final monthStart = DateHelper.startOfCurrentMonthIso();
      final monthEnd = DateHelper.endOfCurrentMonthIso();

      final results = await Future.wait([
        _txRepo.getTotalIncomeBetweenDates(monthStart, monthEnd),
        _txRepo.getTotalExpenseBetweenDates(monthStart, monthEnd),
        _txRepo.getDailyFlowBetweenDates(monthStart, monthEnd),
        _accountRepo.getAccounts(),
        _billRepo.getBillStatusCounts(today),
        _recurringRepo.getActiveRecurringIncomes(),
      ]);

      if (!mounted) return;
      setState(() {
        _monthIncome = results[0] as double;
        _monthExpense = results[1] as double;
        _monthFlow = results[2] as List<Map<String, dynamic>>;
        _accounts = results[3] as List<AccountModel>;
        _billCounts = results[4] as Map<String, int>;
        _recurringItems = results[5] as List<RecurringIncomeModel>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  // Build day list for current month
  List<String> _currentMonthDays() {
    final now = DateTime.now();
    return List.generate(now.day, (i) {
      final d = DateTime(now.year, now.month, i + 1);
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final monthDays = _currentMonthDays();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Visual Summary', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'This Month Overview',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),

                  // 1. Income vs Expense flow
                  IncomeExpenseFlowChart(income: _monthIncome, expense: _monthExpense),
                  const SizedBox(height: 12),

                  // 2. Daily net flow
                  MiniBarChartCard(data: _monthFlow, days: monthDays),
                  const SizedBox(height: 12),

                  // 3. Account balance breakdown
                  AccountBalanceBarChart(accounts: _accounts),
                  const SizedBox(height: 12),

                  // 4. Bill status donut
                  BillStatusDonutChart(
                    dueToday: _billCounts['due_today'] ?? 0,
                    upcoming: _billCounts['upcoming'] ?? 0,
                    overdue: _billCounts['overdue'] ?? 0,
                    paid: _billCounts['paid'] ?? 0,
                  ),
                  const SizedBox(height: 12),

                  // 5. Recurring income timeline
                  RecurringIncomeTimelineCard(items: _recurringItems),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
