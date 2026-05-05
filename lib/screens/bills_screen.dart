import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_helper.dart';
import '../data/models/bill_model.dart';
import '../data/models/account_model.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/account_repository.dart';
import '../widgets/bill_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/bill_status_donut_chart.dart';
import 'add_bill_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final _billRepo = BillRepository();
  final _accountRepo = AccountRepository();

  List<BillModel> _dueToday = [];
  List<BillModel> _upcoming = [];
  List<BillModel> _overdue = [];
  List<BillModel> _paid = [];
  Map<String, int> _statusCounts = {};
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
      final results = await Future.wait([
        _billRepo.getBillsDueToday(today),
        _billRepo.getUpcomingBills(today),
        _billRepo.getOverdueBills(today),
        _billRepo.getPaidBills(),
        _billRepo.getBillStatusCounts(today),
      ]);
      if (!mounted) return;
      setState(() {
        _dueToday = results[0] as List<BillModel>;
        _upcoming = results[1] as List<BillModel>;
        _overdue = results[2] as List<BillModel>;
        _paid = results[3] as List<BillModel>;
        _statusCounts = results[4] as Map<String, int>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsPaid(BillModel bill) async {
    // If bill has no account, show account selector
    int? accountId = bill.accountId;

    if (accountId == null) {
      final accounts = await _accountRepo.getAccounts();
      if (!mounted) return;
      if (accounts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add an account first.'),
            backgroundColor: AppColors.expense,
          ),
        );
        return;
      }
      accountId = await _showAccountPicker(accounts);
      if (accountId == null) return;
    }

    // Fetch account balance, apply expense
    final account = await _accountRepo.getAccountById(accountId);
    if (account == null || !mounted) return;

    await _billRepo.markBillAsPaid(bill.id!, accountId);
    await _accountRepo.updateAccountBalance(accountId, account.currentBalance - bill.amount);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bill marked as paid'),
        backgroundColor: AppColors.income,
      ),
    );
    _loadData();
  }

  Future<int?> _showAccountPicker(List<AccountModel> accounts) async {
    return showModalBottomSheet<int>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: AppColors.backgroundLight,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Account for Payment',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            ...accounts.map((a) => ListTile(
              title: Text(a.name, style: const TextStyle(color: AppColors.textPrimary)),
              subtitle: Text(a.type, style: const TextStyle(color: AppColors.textSecondary)),
              onTap: () => Navigator.pop(ctx, a.id),
            )),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteBill(BillModel bill) async {
    await _billRepo.deleteBill(bill.id!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bill deleted')),
    );
    _loadData();
  }

  Future<void> _editBill(BillModel bill) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddBillScreen(initialBill: bill)),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final allEmpty = _dueToday.isEmpty && _upcoming.isEmpty && _overdue.isEmpty && _paid.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bills', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddBill,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Bill', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _loadData,
              child: allEmpty
                  ? ListView(
                      children: [
                        EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No bills yet',
                          subtitle: 'Add bills to remember future payments.',
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Status donut chart
                        BillStatusDonutChart(
                          dueToday: _statusCounts['due_today'] ?? 0,
                          upcoming: _statusCounts['upcoming'] ?? 0,
                          overdue: _statusCounts['overdue'] ?? 0,
                          paid: _statusCounts['paid'] ?? 0,
                        ),
                        const SizedBox(height: 16),

                        if (_overdue.isNotEmpty) ...[
                          _sectionHeader('Overdue', AppColors.expense),
                          ..._overdue.map((b) => BillCard(
                            bill: b,
                            onMarkAsPaid: () => _markAsPaid(b),
                            onEdit: () => _editBill(b),
                            onDelete: () => _deleteBill(b),
                          )),
                        ],

                        if (_dueToday.isNotEmpty) ...[
                          _sectionHeader('Due Today', AppColors.warning),
                          ..._dueToday.map((b) => BillCard(
                            bill: b,
                            onMarkAsPaid: () => _markAsPaid(b),
                            onEdit: () => _editBill(b),
                            onDelete: () => _deleteBill(b),
                          )),
                        ],

                        if (_upcoming.isNotEmpty) ...[
                          _sectionHeader('Upcoming', AppColors.upcoming),
                          ..._upcoming.map((b) => BillCard(
                            bill: b,
                            onMarkAsPaid: () => _markAsPaid(b),
                            onEdit: () => _editBill(b),
                            onDelete: () => _deleteBill(b),
                          )),
                        ],

                        if (_paid.isNotEmpty) ...[
                          _sectionHeader('Paid', AppColors.income),
                          ..._paid.map((b) => BillCard(
                            bill: b,
                            onEdit: () => _editBill(b),
                            onDelete: () => _deleteBill(b),
                          )),
                        ],

                        const SizedBox(height: 80),
                      ],
                    ),
            ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _openAddBill() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddBillScreen()),
    );
    _loadData();
  }
}
