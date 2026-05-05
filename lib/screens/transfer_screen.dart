import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../data/models/account_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../widgets/app_text_field.dart';
import '../widgets/empty_state.dart';
import '../widgets/primary_button.dart';
import 'add_account_screen.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<AccountModel> _accounts = [];
  AccountModel? _fromAccount;
  AccountModel? _toAccount;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isSaving = false;
  bool _isLoadingAccounts = true;

  final _accountRepo = AccountRepository();
  final _txRepo = TransactionRepository();

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      if (accounts.length >= 2) {
        _fromAccount = accounts[0];
        _toAccount = accounts[1];
      } else if (accounts.length == 1) {
        _fromAccount = accounts[0];
      }
      _isLoadingAccounts = false;
    });
  }

  List<AccountModel> get _fromAccounts =>
      _accounts.where((a) => a.id != _toAccount?.id).toList();

  List<AccountModel> get _toAccounts =>
      _accounts.where((a) => a.id != _fromAccount?.id).toList();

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
    if (_fromAccount == null || _toAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both accounts.')),
      );
      return;
    }
    if (_fromAccount!.id == _toAccount!.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('From and To accounts must be different.'),
        ),
      );
      return;
    }

    final amount = double.parse(_amountCtrl.text.trim());

    // Refetch source account to get latest balance
    final freshFrom = await _accountRepo.getAccountById(_fromAccount!.id!);
    if (freshFrom != null && amount > freshFrom.currentBalance) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Insufficient balance in ${freshFrom.name}. Available: ৳${freshFrom.currentBalance.toStringAsFixed(2)}',
          ),
          backgroundColor: AppColors.expense,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now().toIso8601String();
      final dateStr =
          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
      final timeStr =
          '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';
      final userNote = _noteCtrl.text.trim().isEmpty
          ? null
          : _noteCtrl.text.trim();

      // Create transfer_out transaction (from source account)
      final outTx = TransactionModel(
        type: 'transfer_out',
        amount: amount,
        accountId: _fromAccount!.id!,
        category: 'Transfer',
        note: userNote != null
            ? '→ ${_toAccount!.name} • $userNote'
            : '→ ${_toAccount!.name}',
        transactionDate: dateStr,
        transactionTime: timeStr,
        createdAt: now,
      );

      // Create transfer_in transaction (to destination account)
      final inTx = TransactionModel(
        type: 'transfer_in',
        amount: amount,
        accountId: _toAccount!.id!,
        category: 'Transfer',
        note: userNote != null
            ? '← ${_fromAccount!.name} • $userNote'
            : '← ${_fromAccount!.name}',
        transactionDate: dateStr,
        transactionTime: timeStr,
        createdAt: now,
      );

      await _txRepo.createTransaction(outTx);
      await _txRepo.createTransaction(inTx);

      // Update balances
      final latestFrom = await _accountRepo.getAccountById(_fromAccount!.id!);
      final latestTo = await _accountRepo.getAccountById(_toAccount!.id!);

      if (latestFrom != null) {
        await _accountRepo.updateAccountBalance(
          latestFrom.id!,
          latestFrom.currentBalance - amount,
        );
      }
      if (latestTo != null) {
        await _accountRepo.updateAccountBalance(
          latestTo.id!,
          latestTo.currentBalance + amount,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transfer completed successfully'),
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
        title: const Text(
          'Balance Transfer',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoadingAccounts
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _accounts.length < 2
          ? EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Need at least 2 accounts',
              subtitle: 'You need at least two accounts to make a transfer.',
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
                    // Transfer illustration
                    _buildTransferHeader(),
                    const SizedBox(height: 24),

                    // From Account
                    const Text(
                      'From Account',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _accountDropdown(
                      value: _fromAccount,
                      items: _fromAccounts,
                      onChanged: (v) => setState(() => _fromAccount = v),
                    ),
                    const SizedBox(height: 4),
                    if (_fromAccount != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          'Balance: ৳${_fromAccount!.currentBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Swap button
                    Center(
                      child: GestureDetector(
                        onTap: _swapAccounts,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.transfer.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.transfer.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.swap_vert_rounded,
                            color: AppColors.transfer,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // To Account
                    const Text(
                      'To Account',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _accountDropdown(
                      value: _toAccount,
                      items: _toAccounts,
                      onChanged: (v) => setState(() => _toAccount = v),
                    ),
                    const SizedBox(height: 16),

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
                      hint: 'e.g. ATM withdrawal',
                      controller: _noteCtrl,
                      maxLines: 2,
                      prefixIcon: const Icon(Icons.notes_outlined, size: 18),
                    ),
                    const SizedBox(height: 32),

                    PrimaryButton(
                      label: 'Transfer Money',
                      isLoading: _isSaving,
                      onPressed: _save,
                      icon: Icons.swap_horiz_rounded,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  void _swapAccounts() {
    if (_fromAccount == null || _toAccount == null) return;
    setState(() {
      final temp = _fromAccount;
      _fromAccount = _toAccount;
      _toAccount = temp;
    });
  }

  Widget _buildTransferHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.transfer.withValues(alpha: 0.08),
            AppColors.transfer.withValues(alpha: 0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.transfer.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.transfer.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.swap_horiz_rounded,
              color: AppColors.transfer,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Move money between accounts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountDropdown({
    required AccountModel? value,
    required List<AccountModel> items,
    required void Function(AccountModel?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AccountModel>(
          value: items.contains(value) ? value : null,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          hint: const Text(
            'Select account',
            style: TextStyle(color: AppColors.textMuted),
          ),
          items: items
              .map(
                (a) => DropdownMenuItem(
                  value: a,
                  child: Text('${a.name} (${a.type})', style: const TextStyle(color: AppColors.textPrimary)),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
