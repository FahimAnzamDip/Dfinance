class AccountModel {
  final int? id;
  final String name;
  final String type;
  final double openingBalance;
  final double currentBalance;
  final String? icon;
  final String? color;
  final String createdAt;
  final String? updatedAt;

  const AccountModel({
    this.id,
    required this.name,
    required this.type,
    this.openingBalance = 0,
    this.currentBalance = 0,
    this.icon,
    this.color,
    required this.createdAt,
    this.updatedAt,
  });

  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      openingBalance: (map['opening_balance'] as num?)?.toDouble() ?? 0,
      currentBalance: (map['current_balance'] as num?)?.toDouble() ?? 0,
      icon: map['icon'] as String?,
      color: map['color'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'opening_balance': openingBalance,
      'current_balance': currentBalance,
      'icon': icon,
      'color': color,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  AccountModel copyWith({
    int? id,
    String? name,
    String? type,
    double? openingBalance,
    double? currentBalance,
    String? icon,
    String? color,
    String? createdAt,
    String? updatedAt,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      openingBalance: openingBalance ?? this.openingBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
