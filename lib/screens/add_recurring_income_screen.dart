import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../data/models/recurring_income_model.dart';
import '../data/models/account_model.dart';
import '../data/repositories/recurring_income_repository.dart';
import '../data/repositories/account_repository.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/empty_state.dart';
import 'add_account_screen.dart';

class AddRecurringIncomeScreen extends StatefulWidget {
  /// If provided, the screen opens in edit mode for this recurring income.
  final RecurringIncomeModel? initialItem;

  const AddRecurringIncomeScreen({super.key, this.initialItem});

  bool get isEditing => initialItem != null;

  @override
  State<AddRecurringIncomeScreen> createState() => _AddRecurringIncomeScreenState();
}

class _AddRecurringIncomeScreenState extends State<AddRecurringIncomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<AccountModel> _accounts = [];
  AccountModel? _selectedAccount;
  String? _selectedCategory;
  String _frequency = 'monthly';
  bool _isActive = true;
  DateTime _startDate = DateTime.now();
  DateTime _nextDate = DateTime.now();
  bool _isSaving = false;
  bool _isLoadingAccounts = true;

  final _repo = RecurringIncomeRepository();
  final _accountRepo = AccountRepository();

  @override
  void initState() {
    super.initState();
    _prefillForEdit();
    _loadAccounts();
  }

  void _prefillForEdit() {
    final item = widget.initialItem;
    if (item == null) return;
    _nameCtrl.text = item.name;
    _amountCtrl.text = item.amount.toString();
    _noteCtrl.text = item.note ?? '';
    _selectedCategory = item.category;
    _frequency = item.frequency;
    _isActive = item.isActive;
    try {
      _startDate = DateTime.parse(item.startDate);
      _nextDate = DateTime.parse(item.nextDate);
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      // In edit mode, try to match the saved account
      if (widget.initialItem != null) {
        _selectedAccount = accounts.firstWhere(
          (a) => a.id == widget.initialItem!.accountId,
          orElse: () => accounts.isNotEmpty ? accounts.first : accounts.first,
        );
      } else if (accounts.isNotEmpty) {
        _selectedAccount = accounts.first;
      }
      _isLoadingAccounts = false;
    });
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _nextDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _nextDate = picked;
        }
      });
    }
  }

  String _fmtDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add an account first.')),
      );
      return;
    }
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final amount = double.parse(_amountCtrl.text.trim());
      final now = DateTime.now().toIso8601String();

      if (widget.isEditing) {
        // Update existing item
        final updated = widget.initialItem!.copyWith(
          name: _nameCtrl.text.trim(),
          amount: amount,
          accountId: _selectedAccount!.id!,
          category: _selectedCategory!,
          startDate: _fmtDate(_startDate),
          nextDate: _fmtDate(_nextDate),
          frequency: _frequency,
          isActive: _isActive,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          updatedAt: now,
        );
        await _repo.updateRecurringIncome(updated);
      } else {
        // Create new item
        final item = RecurringIncomeModel(
          name: _nameCtrl.text.trim(),
          amount: amount,
          accountId: _selectedAccount!.id!,
          category: _selectedCategory!,
          startDate: _fmtDate(_startDate),
          nextDate: _fmtDate(_nextDate),
          frequency: _frequency,
          isActive: _isActive,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          createdAt: now,
        );
        await _repo.createRecurringIncome(item);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing
              ? 'Recurring income updated successfully'
              : 'Recurring income saved successfully'),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong'),
          backgroundColor: AppColors.expense,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingAccounts) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Recurring Income' : 'Add Recurring Income',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _accounts.isEmpty
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Please add an account first.',
              subtitle: 'You need at least one account.',
              buttonLabel: 'Add Account',
              onButton: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddAccountScreen()));
                _loadAccounts();
              },
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      label: 'Income Name',
                      hint: 'e.g. Monthly Salary',
                      controller: _nameCtrl,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
                    ),
                    const SizedBox(height: 16),

                    AppTextField(
                      label: 'Amount',
                      hint: '0.00',
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('৳', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Amount is required';
                        final val = double.tryParse(v.trim());
                        if (val == null || val <= 0) return 'Enter a valid amount > 0';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Account
                    const Text('Account', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    _dropdownAccount(),
                    const SizedBox(height: 16),

                    // Category
                    const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    _dropdownStr(
                      value: _selectedCategory,
                      items: AppConstants.incomeCategories,
                      hint: 'Select category',
                      onChanged: (v) => setState(() => _selectedCategory = v),
                    ),
                    const SizedBox(height: 16),

                    // Dates
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _pickDate(true),
                            child: AbsorbPointer(
                              child: AppTextField(
                                label: 'Start Date',
                                readOnly: true,
                                controller: TextEditingController(text: _fmtDate(_startDate)),
                                prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _pickDate(false),
                            child: AbsorbPointer(
                              child: AppTextField(
                                label: 'Next Date',
                                readOnly: true,
                                controller: TextEditingController(text: _fmtDate(_nextDate)),
                                prefixIcon: const Icon(Icons.event_outlined, size: 18),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Frequency
                    const Text('Frequency', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    _dropdownStr(
                      value: _frequency,
                      items: AppConstants.frequencies,
                      hint: 'monthly',
                      onChanged: (v) => setState(() => _frequency = v ?? 'monthly'),
                    ),
                    const SizedBox(height: 16),

                    // Active toggle
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Active', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        ),
                        Switch(
                          value: _isActive,
                          onChanged: (v) => setState(() => _isActive = v),
                          activeThumbColor: AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    AppTextField(
                      label: 'Note (optional)',
                      hint: 'Add a note...',
                      controller: _noteCtrl,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 32),

                    PrimaryButton(
                      label: widget.isEditing ? 'Update' : 'Save',
                      isLoading: _isSaving,
                      onPressed: _save,
                      icon: widget.isEditing ? Icons.edit_outlined : Icons.save_outlined,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _dropdownAccount() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AccountModel>(
          value: _selectedAccount,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          items: _accounts.map((a) => DropdownMenuItem(value: a, child: Text('${a.name} (${a.type})', style: const TextStyle(color: AppColors.textPrimary)))).toList(),
          onChanged: (v) => setState(() => _selectedAccount = v),
        ),
      ),
    );
  }

  Widget _dropdownStr({required String? value, required List<String> items, required String hint, required void Function(String?) onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          hint: Text(hint, style: const TextStyle(color: AppColors.textMuted)),
          items: items.map((item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(color: AppColors.textPrimary)))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
