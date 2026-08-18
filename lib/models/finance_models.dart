enum TransactionType { expense, income }

extension TransactionTypeX on TransactionType {
  String get dbValue => name;

  String get label => this == TransactionType.expense ? '支出' : '收入';

  static TransactionType fromDb(String value) =>
      value == TransactionType.income.name
      ? TransactionType.income
      : TransactionType.expense;
}

class FinanceCategory {
  const FinanceCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
    required this.isSystem,
  });

  final int id;
  final String name;
  final TransactionType type;
  final int iconCode;
  final int colorValue;
  final bool isSystem;

  factory FinanceCategory.fromMap(Map<String, Object?> map) {
    return FinanceCategory(
      id: map['id'] as int,
      name: map['name'] as String,
      type: TransactionTypeX.fromDb(map['type'] as String),
      iconCode: map['icon_code'] as int,
      colorValue: map['color_value'] as int,
      isSystem: (map['is_system'] as int) == 1,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) => {
    if (includeId) 'id': id,
    'name': name,
    'type': type.dbValue,
    'icon_code': iconCode,
    'color_value': colorValue,
    'is_system': isSystem ? 1 : 0,
  };
}

class LedgerAccount {
  const LedgerAccount({
    required this.id,
    required this.name,
    required this.initialBalance,
    required this.colorValue,
    required this.createdAt,
  });

  final int id;
  final String name;
  final double initialBalance;
  final int colorValue;
  final DateTime createdAt;

  factory LedgerAccount.fromMap(Map<String, Object?> map) {
    return LedgerAccount(
      id: map['id'] as int,
      name: map['name'] as String,
      initialBalance: (map['initial_balance'] as num).toDouble(),
      colorValue: map['color_value'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) => {
    if (includeId) 'id': id,
    'name': name,
    'initial_balance': initialBalance,
    'color_value': colorValue,
    'created_at': createdAt.toIso8601String(),
  };

  LedgerAccount copyWith({
    String? name,
    double? initialBalance,
    int? colorValue,
  }) {
    return LedgerAccount(
      id: id,
      name: name ?? this.name,
      initialBalance: initialBalance ?? this.initialBalance,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt,
    );
  }
}

class BookTransaction {
  const BookTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    required this.note,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final TransactionType type;
  final double amount;
  final int categoryId;
  final int accountId;
  final String note;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory BookTransaction.fromMap(Map<String, Object?> map) {
    return BookTransaction(
      id: map['id'] as int,
      type: TransactionTypeX.fromDb(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      accountId: map['account_id'] as int,
      note: (map['note'] as String?) ?? '',
      occurredAt: DateTime.parse(map['occurred_at'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) => {
    if (includeId && id != null) 'id': id,
    'type': type.dbValue,
    'amount': amount,
    'category_id': categoryId,
    'account_id': accountId,
    'note': note.trim(),
    'occurred_at': occurredAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  BookTransaction copyWith({
    int? id,
    TransactionType? type,
    double? amount,
    int? categoryId,
    int? accountId,
    String? note,
    DateTime? occurredAt,
    DateTime? updatedAt,
  }) {
    return BookTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class MonthlyBudget {
  const MonthlyBudget({
    required this.id,
    required this.yearMonth,
    required this.categoryId,
    required this.limitAmount,
  });

  final int? id;
  final String yearMonth;
  final int categoryId;
  final double limitAmount;

  factory MonthlyBudget.fromMap(Map<String, Object?> map) {
    return MonthlyBudget(
      id: map['id'] as int,
      yearMonth: map['year_month'] as String,
      categoryId: map['category_id'] as int,
      limitAmount: (map['limit_amount'] as num).toDouble(),
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) => {
    if (includeId && id != null) 'id': id,
    'year_month': yearMonth,
    'category_id': categoryId,
    'limit_amount': limitAmount,
  };
}
