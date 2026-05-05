import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../data/models/account_model.dart';
import '../data/repositories/account_repository.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';

class AddAccountScreen extends StatefulWidget {
  final AccountModel? accountToEdit;

  const AddAccountScreen({super.key, this.accountToEdit});

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController(text: '0');
  String _selectedType = AppConstants.accountTypes.first;
  bool _isSaving = false;
  final _repo = AccountRepository();

  @override
  void initState() {
    super.initState();
    if (widget.accountToEdit != null) {
      final a = widget.accountToEdit!;
      _nameCtrl.text = a.name;
      _balanceCtrl.text = a.openingBalance.toString();
      _selectedType = a.type;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final balance = double.tryParse(_balanceCtrl.text.trim()) ?? 0;
      final now = DateTime.now().toIso8601String();

      if (widget.accountToEdit != null) {
        final old = widget.accountToEdit!;
        final delta = balance - old.openingBalance;
        final account = AccountModel(
          id: old.id,
          name: _nameCtrl.text.trim(),
          type: _selectedType,
          openingBalance: balance,
          currentBalance: old.currentBalance + delta,
          createdAt: old.createdAt,
          updatedAt: now,
        );
        await _repo.updateAccount(account);
      } else {
        final account = AccountModel(
          name: _nameCtrl.text.trim(),
          type: _selectedType,
          openingBalance: balance,
          currentBalance: balance,
          createdAt: now,
        );
        await _repo.createAccount(account);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.accountToEdit != null
              ? 'Account updated successfully'
              : 'Account saved successfully'),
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
          widget.accountToEdit != null ? 'Edit Account' : 'Add Account',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'Account Name',
                hint: 'e.g. BRAC Bank, Personal Cash',
                controller: _nameCtrl,
                prefixIcon: const Icon(Icons.label_outline, size: 20),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Account name is required'
                    : null,
              ),
              const SizedBox(height: 16),

              // Type dropdown
              const Text(
                'Account Type',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedType,
                    isExpanded: true,
                    dropdownColor: AppColors.backgroundLight,
                    items: AppConstants.accountTypes
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type, style: const TextStyle(color: AppColors.textPrimary))),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedType = v!),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              AppTextField(
                label: 'Opening Balance',
                hint: '0',
                controller: _balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    '৳',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final val = double.tryParse(v.trim());
                  if (val == null) return 'Enter a valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              PrimaryButton(
                label: widget.accountToEdit != null ? 'Update Account' : 'Save Account',
                isLoading: _isSaving,
                onPressed: _save,
                icon: widget.accountToEdit != null ? Icons.edit : Icons.save_outlined,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
