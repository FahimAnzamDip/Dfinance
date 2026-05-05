import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/date_helper.dart';
import '../data/models/bill_model.dart';
import '../data/models/account_model.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/account_repository.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';

class AddBillScreen extends StatefulWidget {
  /// If provided, the screen opens in edit mode for this bill.
  final BillModel? initialBill;

  const AddBillScreen({super.key, this.initialBill});

  bool get isEditing => initialBill != null;

  @override
  State<AddBillScreen> createState() => _AddBillScreenState();
}

class _AddBillScreenState extends State<AddBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<AccountModel> _accounts = [];
  AccountModel? _selectedAccount;
  String? _selectedCategory;
  String _repeatType = 'none';
  DateTime _dueDate = DateTime.now();
  bool _isSaving = false;

  final _billRepo = BillRepository();
  final _accountRepo = AccountRepository();

  @override
  void initState() {
    super.initState();
    _loadAccounts();
    _prefillForEdit();
  }

  void _prefillForEdit() {
    final bill = widget.initialBill;
    if (bill == null) return;
    _nameCtrl.text = bill.name;
    _amountCtrl.text = bill.amount.toString();
    _noteCtrl.text = bill.note ?? '';
    _selectedCategory = bill.category;
    _repeatType = bill.repeatType;
    try {
      _dueDate = DateTime.parse(bill.dueDate);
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
      if (widget.initialBill?.accountId != null) {
        _selectedAccount = accounts.firstWhere(
          (a) => a.id == widget.initialBill!.accountId,
          orElse: () => accounts.isNotEmpty ? accounts.first : accounts.first,
        );
      } else if (accounts.isNotEmpty) {
        _selectedAccount = accounts.first;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final amount = double.parse(_amountCtrl.text.trim());
      final now = DateTime.now().toIso8601String();
      final dueDateStr =
          '${_dueDate.year}-${_dueDate.month.toString().padLeft(2, '0')}-${_dueDate.day.toString().padLeft(2, '0')}';

      if (widget.isEditing) {
        // Update existing bill
        final updated = widget.initialBill!.copyWith(
          name: _nameCtrl.text.trim(),
          amount: amount,
          accountId: _selectedAccount?.id,
          category: _selectedCategory,
          dueDate: dueDateStr,
          repeatType: _repeatType,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          updatedAt: now,
        );
        await _billRepo.updateBill(updated);
      } else {
        // Create new bill
        final bill = BillModel(
          name: _nameCtrl.text.trim(),
          amount: amount,
          accountId: _selectedAccount?.id,
          category: _selectedCategory,
          dueDate: dueDateStr,
          status: 'unpaid',
          repeatType: _repeatType,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
          createdAt: now,
        );
        await _billRepo.createBill(bill);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing ? 'Bill updated successfully' : 'Bill saved successfully'),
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
    final dueDateStr =
        '${_dueDate.year}-${_dueDate.month.toString().padLeft(2, '0')}-${_dueDate.day.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Bill' : 'Add Bill',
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
                label: 'Bill Name',
                hint: 'e.g. Electricity Bill',
                controller: _nameCtrl,
                prefixIcon: const Icon(Icons.receipt_long_outlined, size: 20),
                validator: (v) => v == null || v.trim().isEmpty ? 'Bill name is required' : null,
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

              // Account (optional)
              if (_accounts.isNotEmpty) ...[
                const Text(
                  'Account (optional)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                _dropdownAccount(),
                const SizedBox(height: 16),
              ],

              // Category
              const Text(
                'Category (optional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              _dropdownStr(
                value: _selectedCategory,
                items: AppConstants.billCategories,
                hint: 'Select category',
                onChanged: (v) => setState(() => _selectedCategory = v),
              ),
              const SizedBox(height: 16),

              // Due Date
              GestureDetector(
                onTap: _pickDate,
                child: AbsorbPointer(
                  child: AppTextField(
                    label: 'Due Date',
                    readOnly: true,
                    controller: TextEditingController(text: DateHelper.formatDisplayDate(dueDateStr)),
                    prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                    validator: (v) => v == null || v.isEmpty ? 'Due date is required' : null,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Repeat Type
              const Text(
                'Repeat',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              _dropdownStr(
                value: _repeatType,
                items: AppConstants.repeatTypes,
                hint: 'None',
                onChanged: (v) => setState(() => _repeatType = v ?? 'none'),
              ),
              const SizedBox(height: 16),

              AppTextField(
                label: 'Note (optional)',
                hint: 'Add a note...',
                controller: _noteCtrl,
                maxLines: 2,
                prefixIcon: const Icon(Icons.notes_outlined, size: 18),
              ),
              const SizedBox(height: 32),

              PrimaryButton(
                label: widget.isEditing ? 'Update Bill' : 'Save Bill',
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
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<AccountModel>(
          value: _selectedAccount,
          isExpanded: true,
          dropdownColor: AppColors.backgroundLight,
          items: _accounts
              .map((a) => DropdownMenuItem(value: a, child: Text('${a.name} (${a.type})', style: const TextStyle(color: AppColors.textPrimary))))
              .toList(),
          onChanged: (v) => setState(() => _selectedAccount = v),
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
          hint: Text(hint, style: const TextStyle(color: AppColors.textMuted)),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(color: AppColors.textPrimary))))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
