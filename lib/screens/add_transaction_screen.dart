import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../data/models/account_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../widgets/app_text_field.dart';
import '../widgets/empty_state.dart';
import '../widgets/primary_button.dart';
import 'add_account_screen.dart';

class AddTransactionScreen extends StatefulWidget {
  final String initialType;
  final TransactionModel? transactionToEdit;

  const AddTransactionScreen({
    super.key,
    this.initialType = 'expense',
    this.transactionToEdit,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String _type = 'expense';
  List<AccountModel> _accounts = [];
  AccountModel? _selectedAccount;
  String? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isSaving = false;
  bool _isLoadingAccounts = true;

  final _accountRepo = AccountRepository();
  final _txRepo = TransactionRepository();

  @override
  void initState() {
    super.initState();
    _type = widget.transactionToEdit?.type ?? widget.initialType;
    // For transfer types, default the tab to 0 (Expense) to avoid index out-of-range
    final isTransfer = _type == 'transfer_out' || _type == 'transfer_in';
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: isTransfer ? 0 : (_type == 'expense' ? 0 : 1),
    );

    if (widget.transactionToEdit != null) {
      final tx = widget.transactionToEdit!;
      _amountCtrl.text = tx.amount.toString();
      _noteCtrl.text = tx.note ?? '';
      _selectedCategory = tx.category;
      _selectedDate = DateTime.parse(tx.transactionDate);
      if (tx.transactionTime != null) {
        final parts = tx.transactionTime!.split(':');
        _selectedTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    }

    _tabController.addListener(() {
      // Don't change the type if we're editing a transfer
      final isTransferEdit = widget.transactionToEdit?.type == 'transfer_out' ||
          widget.transactionToEdit?.type == 'transfer_in';
      if (!isTransferEdit) {
        setState(() {
          _type = _tabController.index == 0 ? 'expense' : 'income';
        });
      }
    });
    _loadAccounts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      if (widget.transactionToEdit != null) {
        _selectedAccount = accounts.firstWhere(
          (a) => a.id == widget.transactionToEdit!.accountId,
          orElse: () => accounts.first,
        );
      } else if (accounts.isNotEmpty) {
        _selectedAccount = accounts.first;
      }
      _isLoadingAccounts = false;
    });
  }

  List<String> get _categories {
    final isTransfer = _type == 'transfer_out' || _type == 'transfer_in';
    if (isTransfer) {
      // When editing a transfer, show just 'Transfer' so the value is always present
      return ['Transfer'];
    }
    final base = _type == 'expense'
        ? AppConstants.expenseCategories
        : AppConstants.incomeCategories;
    // If the selected category isn't in the list (e.g. stale data), include it
    if (_selectedCategory != null && !base.contains(_selectedCategory)) {
      return [_selectedCategory!, ...base];
    }
    return base;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) setState(() => _selectedTime = picked);
  }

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
      final timeStr =
          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

      final transaction = TransactionModel(
        id: widget.transactionToEdit?.id,
        type: _type,
        amount: amount,
        accountId: _selectedAccount!.id!,
        category: _selectedCategory!,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        transactionDate:
            '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
        transactionTime: timeStr,
        createdAt: widget.transactionToEdit?.createdAt ?? now,
      );

      // Handle Balance Update
      if (widget.transactionToEdit != null) {
        // Reverse OLD transaction balance
        final oldTx = widget.transactionToEdit!;
        final oldAccount = await _accountRepo.getAccountById(oldTx.accountId);
        if (oldAccount != null) {
          final reversedBalance = oldTx.type == 'income'
              ? oldAccount.currentBalance - oldTx.amount
              : oldAccount.currentBalance + oldTx.amount;
          await _accountRepo.updateAccountBalance(
            oldTx.accountId,
            reversedBalance,
          );
        }

        // Apply NEW transaction balance (refetch selected account to get updated balance if same account)
        final updatedAccount = await _accountRepo.getAccountById(
          _selectedAccount!.id!,
        );
        if (updatedAccount != null) {
          final newBalance = _type == 'income'
              ? updatedAccount.currentBalance + amount
              : updatedAccount.currentBalance - amount;
          await _accountRepo.updateAccountBalance(
            updatedAccount.id!,
            newBalance,
          );
        }

        await _txRepo.updateTransaction(transaction);
      } else {
        // NEW Transaction logic
        await _txRepo.createTransaction(transaction);
        final account = _selectedAccount!;
        final newBalance = _type == 'income'
            ? account.currentBalance + amount
            : account.currentBalance - amount;
        await _accountRepo.updateAccountBalance(account.id!, newBalance);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.transactionToEdit != null
                ? 'Transaction updated successfully'
                : 'Transaction saved successfully',
          ),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.transactionToEdit != null
              ? 'Edit Transaction'
              : 'Add Transaction',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'Expense'),
            Tab(text: 'Income'),
          ],
        ),
      ),
      body: _isLoadingAccounts
          ? const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _accounts.isEmpty
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Please add an account first.',
              subtitle: 'You need at least one account to add transactions.',
              buttonLabel: 'Add Account',
              onButton: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddAccountScreen()),
                );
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
                    // Amount
                    AppTextField(
                      label: 'Amount',
                      hint: '0.00',
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          '৳',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Amount is required';
                        }
                        final val = double.tryParse(v.trim());
                        if (val == null || val <= 0) {
                          return 'Enter a valid amount > 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Account
                    const Text(
                      'Account',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _dropdown<AccountModel>(
                      value: _selectedAccount,
                      items: _accounts,
                      displayFn: (a) => '${a.name} (${a.type})',
                      onChanged: (v) => setState(() => _selectedAccount = v),
                    ),
                    const SizedBox(height: 16),

                    // Category
                    const Text(
                      'Category',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _dropdownStr(
                      value: _selectedCategory,
                      items: _categories,
                      hint: 'Select category',
                      onChanged: (v) => setState(() => _selectedCategory = v),
                    ),
                    const SizedBox(height: 16),

                    // Date & Time row
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: _pickDate,
                            child: AbsorbPointer(
                              child: AppTextField(
                                label: 'Date',
                                hint: 'Select date',
                                readOnly: true,
                                controller: TextEditingController(
                                  text:
                                      '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                                ),
                                prefixIcon: const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: _pickTime,
                            child: AbsorbPointer(
                              child: AppTextField(
                                label: 'Time',
                                hint: 'Select time',
                                readOnly: true,
                                controller: TextEditingController(
                                  text: _selectedTime.format(context),
                                ),
                                prefixIcon: const Icon(
                                  Icons.access_time_outlined,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Note
                    AppTextField(
                      label: 'Note (optional)',
                      hint: 'Add a note...',
                      controller: _noteCtrl,
                      maxLines: 2,
                      prefixIcon: const Icon(Icons.notes_outlined, size: 18),
                    ),
                    const SizedBox(height: 32),

                    PrimaryButton(
                      label: widget.transactionToEdit != null
                          ? 'Update Transaction'
                          : 'Save Transaction',
                      isLoading: _isSaving,
                      onPressed: _save,
                      icon: widget.transactionToEdit != null
                          ? Icons.edit
                          : Icons.save_outlined,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _dropdown<T>({
    required T? value,
    required List<T> items,
    required String Function(T) displayFn,
    required void Function(T?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          items: items
              .map(
                (item) =>
                    DropdownMenuItem(value: item, child: Text(displayFn(item), style: const TextStyle(color: AppColors.textPrimary))),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _dropdownStr({
    required String? value,
    required List<String> items,
    required String hint,
    required void Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          hint: Text(
            hint,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(color: AppColors.textPrimary))))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
