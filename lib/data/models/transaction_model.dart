class TransactionModel {
  final int? id;
  final String type;
  final double amount;
  final int accountId;
  final String category;
  final String? note;
  final String transactionDate;
  final String? transactionTime;
  final String createdAt;
  final String? updatedAt;

  // Joined field (not stored in DB, populated via query)
  final String? accountName;

  const TransactionModel({
    this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.category,
    this.note,
    required this.transactionDate,
    this.transactionTime,
    required this.createdAt,
    this.updatedAt,
    this.accountName,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      accountId: map['account_id'] as int,
      category: map['category'] as String,
      note: map['note'] as String?,
      transactionDate: map['transaction_date'] as String,
      transactionTime: map['transaction_time'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String?,
      accountName: map['account_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type,
      'amount': amount,
      'account_id': accountId,
      'category': category,
      'note': note,
      'transaction_date': transactionDate,
      'transaction_time': transactionTime,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  TransactionModel copyWith({
    int? id,
    String? type,
    double? amount,
    int? accountId,
    String? category,
    String? note,
    String? transactionDate,
    String? transactionTime,
    String? createdAt,
    String? updatedAt,
    String? accountName,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      category: category ?? this.category,
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      transactionTime: transactionTime ?? this.transactionTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      accountName: accountName ?? this.accountName,
    );
  }
}
