class RecurringIncomeModel {
  final int? id;
  final String name;
  final double amount;
  final int accountId;
  final String category;
  final String startDate;
  final String nextDate;
  final String frequency;
  final bool isActive;
  final String? note;
  final String createdAt;
  final String? updatedAt;

  // Joined field
  final String? accountName;

  const RecurringIncomeModel({
    this.id,
    required this.name,
    required this.amount,
    required this.accountId,
    required this.category,
    required this.startDate,
    required this.nextDate,
    this.frequency = 'monthly',
    this.isActive = true,
    this.note,
    required this.createdAt,
    this.updatedAt,
    this.accountName,
  });

  factory RecurringIncomeModel.fromMap(Map<String, dynamic> map) {
    return RecurringIncomeModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      accountId: map['account_id'] as int,
      category: map['category'] as String,
      startDate: map['start_date'] as String,
      nextDate: map['next_date'] as String,
      frequency: map['frequency'] as String? ?? 'monthly',
      isActive: (map['is_active'] as int?) == 1,
      note: map['note'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String?,
      accountName: map['account_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'amount': amount,
      'account_id': accountId,
      'category': category,
      'start_date': startDate,
      'next_date': nextDate,
      'frequency': frequency,
      'is_active': isActive ? 1 : 0,
      'note': note,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  RecurringIncomeModel copyWith({
    int? id,
    String? name,
    double? amount,
    int? accountId,
    String? category,
    String? startDate,
    String? nextDate,
    String? frequency,
    bool? isActive,
    String? note,
    String? createdAt,
    String? updatedAt,
    String? accountName,
  }) {
    return RecurringIncomeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      category: category ?? this.category,
      startDate: startDate ?? this.startDate,
      nextDate: nextDate ?? this.nextDate,
      frequency: frequency ?? this.frequency,
      isActive: isActive ?? this.isActive,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      accountName: accountName ?? this.accountName,
    );
  }
}
