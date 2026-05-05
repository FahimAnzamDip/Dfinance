import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_helper.dart';
import '../core/utils/currency_helper.dart';
import '../data/models/transaction_model.dart';
import '../data/models/bill_model.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../widgets/transaction_tile.dart';
import '../widgets/bill_card.dart';
import '../widgets/income_expense_flow_chart.dart';

class DateSummaryScreen extends StatefulWidget {
  const DateSummaryScreen({super.key});

  @override
  State<DateSummaryScreen> createState() => _DateSummaryScreenState();
}

class _DateSummaryScreenState extends State<DateSummaryScreen> {
  DateTime _selectedDate = DateTime.now();
  final _txRepo = TransactionRepository();
  final _billRepo = BillRepository();

  double _income = 0;
  double _expense = 0;
  List<TransactionModel> _transactions = [];
  List<BillModel> _bills = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String get _dateStr =>
      '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final income = await _txRepo.getTotalIncomeBetweenDates(_dateStr, _dateStr);
      final expense = await _txRepo.getTotalExpenseBetweenDates(_dateStr, _dateStr);
      final txs = await _txRepo.getTransactionsByDate(_dateStr);
      final bills = await _billRepo.getBillsDueToday(_dateStr);

      if (!mounted) return;
      setState(() {
        _income = income;
        _expense = expense;
        _transactions = txs;
        _bills = bills;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final net = _income - _expense;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Date Summary', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Date picker button
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: AppColors.glassDecoration(radius: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Text(
                          DateHelper.formatDisplayDate(_dateStr),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Mini flow visual
                IncomeExpenseFlowChart(income: _income, expense: _expense),
                const SizedBox(height: 12),

                // Stats
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        'Income',
                        CurrencyHelper.formatMoney(_income),
                        AppColors.income,
                        Icons.arrow_downward_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard(
                        'Expense',
                        CurrencyHelper.formatMoney(_expense),
                        AppColors.expense,
                        Icons.arrow_upward_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _statCard(
                  'Net',
                  CurrencyHelper.formatSignedMoney(net.abs(), net >= 0 ? 'income' : 'expense'),
                  net >= 0 ? AppColors.income : AppColors.expense,
                  Icons.account_balance,
                ),
                const SizedBox(height: 16),

                // Transactions
                if (_transactions.isNotEmpty) ...[
                  const Text(
                    'Transactions',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  ..._transactions.map((tx) => TransactionTile(transaction: tx)),
                  const SizedBox(height: 16),
                ],

                // Bills due
                if (_bills.isNotEmpty) ...[
                  const Text(
                    'Bills Due',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  ..._bills.map((b) => BillCard(bill: b)),
                ],

                if (_transactions.isEmpty && _bills.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No transactions or bills for this date.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),

                const SizedBox(height: 40),
              ],
            ),
    );
  }

  Widget _statCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.glassDecoration(radius: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(
                  value,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
