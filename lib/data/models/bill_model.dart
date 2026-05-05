class BillModel {
  final int? id;
  final String name;
  final double amount;
  final int? accountId;
  final String? category;
  final String dueDate;
  final String status;
  final String repeatType;
  final String? note;
  final String createdAt;
  final String? updatedAt;

  const BillModel({
    this.id,
    required this.name,
    required this.amount,
    this.accountId,
    this.category,
    required this.dueDate,
    this.status = 'unpaid',
    this.repeatType = 'none',
    this.note,
    required this.createdAt,
    this.updatedAt,
  });

  factory BillModel.fromMap(Map<String, dynamic> map) {
    return BillModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      amount: (map['amount'] as num).toDouble(),
      accountId: map['account_id'] as int?,
      category: map['category'] as String?,
      dueDate: map['due_date'] as String,
      status: map['status'] as String? ?? 'unpaid',
      repeatType: map['repeat_type'] as String? ?? 'none',
      note: map['note'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'amount': amount,
      'account_id': accountId,
      'category': category,
      'due_date': dueDate,
      'status': status,
      'repeat_type': repeatType,
      'note': note,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  BillModel copyWith({
    int? id,
    String? name,
    double? amount,
    int? accountId,
    String? category,
    String? dueDate,
    String? status,
    String? repeatType,
    String? note,
    String? createdAt,
    String? updatedAt,
  }) {
    return BillModel(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      repeatType: repeatType ?? this.repeatType,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool isOverdue(String today) => status == 'unpaid' && dueDate.compareTo(today) < 0;
  bool isDueToday(String today) => status == 'unpaid' && dueDate == today;
  bool isUpcoming(String today) => status == 'unpaid' && dueDate.compareTo(today) > 0;
  bool isPaid() => status == 'paid';
}
