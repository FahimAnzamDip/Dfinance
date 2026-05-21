import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/currency_helper.dart';
import '../data/models/account_model.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../widgets/app_text_field.dart';
import '../widgets/empty_state.dart';
import '../widgets/primary_button.dart';
import 'add_account_screen.dart';

class BalanceAdjustmentScreen extends StatefulWidget {
  final TransactionModel? transactionToEdit;

  const BalanceAdjustmentScreen({super.key, this.transactionToEdit});

  @override
  State<BalanceAdjustmentScreen> createState() =>
      _BalanceAdjustmentScreenState();
}

class _BalanceAdjustmentScreenState extends State<BalanceAdjustmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  final _accountRepo = AccountRepository();
  final _txRepo = TransactionRepository();

  List<AccountModel> _accounts = [];
  AccountModel? _selectedAccount;
  String _adjustmentType = AppConstants.adjustmentAdd;
  bool _isLoadingAccounts = true;
  bool _isSaving = false;

  bool get _isEditing => widget.transactionToEdit != null;
  bool get _isAddAdjustment => _adjustmentType == AppConstants.adjustmentAdd;

  @override
  void initState() {
    super.initState();
    final tx = widget.transactionToEdit;
    if (tx != null) {
      _adjustmentType = tx.type == AppConstants.adjustmentSub
          ? AppConstants.adjustmentSub
          : AppConstants.adjustmentAdd;
      _amountCtrl.text = tx.amount.toString();
      _reasonCtrl.text = tx.note ?? '';
    }
    _loadAccounts();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      final editAccountId = widget.transactionToEdit?.accountId;
      if (editAccountId != null) {
        for (final account in accounts) {
          if (account.id == editAccountId) {
            _selectedAccount = account;
            break;
          }
        }
      } else if (accounts.isNotEmpty) {
        _selectedAccount = accounts.first;
      }
      _isLoadingAccounts = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add an account first.')),
      );
      return;
    }

    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid amount greater than zero.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final now = DateTime.now();
      final nowIso = now.toIso8601String();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final timeStr =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final note = _reasonCtrl.text.trim().isEmpty
          ? null
          : _reasonCtrl.text.trim();

      if (_isEditing) {
        final oldTx = widget.transactionToEdit!;
        final oldAccount = await _accountRepo.getAccountById(oldTx.accountId);
        if (oldAccount != null) {
          await _accountRepo.updateAccountBalance(
            oldAccount.id!,
            oldAccount.currentBalance - _balanceDelta(oldTx.type, oldTx.amount),
          );
        }
      }

      final freshSelectedAccount = await _accountRepo.getAccountById(
        _selectedAccount!.id!,
      );
      if (freshSelectedAccount == null) {
        throw StateError('Selected account not found');
      }

      final transaction = TransactionModel(
        id: widget.transactionToEdit?.id,
        type: _adjustmentType,
        amount: amount,
        accountId: freshSelectedAccount.id!,
        category: AppConstants.balanceAdjustmentCategory,
        note: note,
        transactionDate: _isEditing
            ? widget.transactionToEdit!.transactionDate
            : dateStr,
        transactionTime: _isEditing
            ? widget.transactionToEdit!.transactionTime
            : timeStr,
        createdAt: widget.transactionToEdit?.createdAt ?? nowIso,
        updatedAt: _isEditing ? nowIso : null,
      );

      if (_isEditing) {
        await _txRepo.updateTransaction(transaction);
      } else {
        await _txRepo.createTransaction(transaction);
      }

      await _accountRepo.updateAccountBalance(
        freshSelectedAccount.id!,
        freshSelectedAccount.currentBalance +
            _balanceDelta(_adjustmentType, amount),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Balance adjustment updated successfully'
                : 'Balance adjustment saved successfully',
          ),
          backgroundColor: AppColors.income,
        ),
      );
      Navigator.pop(context);
    } catch (_) {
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

  double _balanceDelta(String type, double amount) {
    return type == AppConstants.adjustmentSub ? -amount : amount;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Balance Adjustment' : 'Balance Adjustment',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _isLoadingAccounts
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _accounts.isEmpty
          ? EmptyState(
              icon: Icons.tune_rounded,
              title: 'No accounts yet',
              subtitle: 'Add an account before making a balance adjustment.',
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
                    _buildHeader(),
                    const SizedBox(height: 24),
                    const Text(
                      'Account',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _accountDropdown(),
                    const SizedBox(height: 8),
                    if (_selectedAccount != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Current balance: ${CurrencyHelper.formatMoney(_selectedAccount!.currentBalance)}',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    const Text(
                      'Adjustment Type',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _typeChip(
                            label: 'Add',
                            type: AppConstants.adjustmentAdd,
                            icon: Icons.add_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _typeChip(
                            label: 'Subtract',
                            type: AppConstants.adjustmentSub,
                            icon: Icons.remove_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Amount is required';
                        }
                        final parsed = double.tryParse(value.trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid amount > 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Reason (optional)',
                      hint: 'Why are you adjusting this balance?',
                      controller: _reasonCtrl,
                      maxLines: 2,
                      prefixIcon: const Icon(Icons.notes_outlined, size: 18),
                    ),
                    const SizedBox(height: 32),
                    PrimaryButton(
                      label: _isEditing
                          ? 'Update Adjustment'
                          : 'Save Adjustment',
                      isLoading: _isSaving,
                      onPressed: _save,
                      icon: Icons.tune_rounded,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    const accent = AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.12),
            accent.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: AppColors.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAddAdjustment
                      ? 'Increase or correct a balance'
                      : 'Decrease or correct a balance',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'This saves a separate adjustment activity without affecting income or expense summaries.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeChip({
    required String label,
    required String type,
    required IconData icon,
  }) {
    final isSelected = _adjustmentType == type;
    return GestureDetector(
      onTap: () => setState(() => _adjustmentType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.warning.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.warning : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? AppColors.warning : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.warning : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AccountModel>(
          value: _accounts.contains(_selectedAccount) ? _selectedAccount : null,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          hint: const Text(
            'Select account',
            style: TextStyle(color: AppColors.textMuted),
          ),
          items: _accounts
              .map(
                (account) => DropdownMenuItem<AccountModel>(
                  value: account,
                  child: Text(
                    '${account.name} (${account.type})',
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedAccount = value),
        ),
      ),
    );
  }
}
