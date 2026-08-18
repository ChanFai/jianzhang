import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/finance_models.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const _databaseName = 'jianzhang.db';
  static const _databaseVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = p.join(await getDatabasesPath(), _databaseName);
    _database = await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createDatabase,
    );
    return _database!;
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_system INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        initial_balance REAL NOT NULL DEFAULT 0,
        color_value INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL CHECK(amount > 0),
        category_id INTEGER NOT NULL,
        account_id INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        occurred_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY(category_id) REFERENCES categories(id) ON DELETE RESTRICT,
        FOREIGN KEY(account_id) REFERENCES accounts(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year_month TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        limit_amount REAL NOT NULL CHECK(limit_amount >= 0),
        UNIQUE(year_month, category_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_occurred_at ON transactions(occurred_at)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions(category_id)',
    );
    await _seedDefaults(db);
  }

  Future<void> _seedDefaults(DatabaseExecutor db) async {
    final categories = <Map<String, Object?>>[
      _category(
        '餐饮',
        TransactionType.expense,
        Icons.restaurant_rounded,
        0xFF169B68,
      ),
      _category(
        '交通',
        TransactionType.expense,
        Icons.directions_bus_rounded,
        0xFF4B8FD8,
      ),
      _category(
        '购物',
        TransactionType.expense,
        Icons.shopping_bag_rounded,
        0xFFFFA726,
      ),
      _category('居家', TransactionType.expense, Icons.home_rounded, 0xFFFF6F61),
      _category(
        '娱乐',
        TransactionType.expense,
        Icons.sports_esports_rounded,
        0xFF8E67C7,
      ),
      _category(
        '医疗',
        TransactionType.expense,
        Icons.medical_services_rounded,
        0xFFEC5B75,
      ),
      _category(
        '教育',
        TransactionType.expense,
        Icons.school_rounded,
        0xFF5C6BC0,
      ),
      _category(
        '通讯',
        TransactionType.expense,
        Icons.phone_android_rounded,
        0xFF26A69A,
      ),
      _category(
        '人情',
        TransactionType.expense,
        Icons.card_giftcard_rounded,
        0xFFEF5350,
      ),
      _category(
        '其他',
        TransactionType.expense,
        Icons.more_horiz_rounded,
        0xFF90A4AE,
      ),
      _category(
        '工资',
        TransactionType.income,
        Icons.account_balance_wallet_rounded,
        0xFF159B68,
      ),
      _category(
        '奖金',
        TransactionType.income,
        Icons.workspace_premium_rounded,
        0xFFFFA726,
      ),
      _category(
        '理财',
        TransactionType.income,
        Icons.trending_up_rounded,
        0xFF4B8FD8,
      ),
      _category('兼职', TransactionType.income, Icons.work_rounded, 0xFF8E67C7),
      _category('红包', TransactionType.income, Icons.redeem_rounded, 0xFFEF5350),
      _category(
        '其他收入',
        TransactionType.income,
        Icons.add_circle_rounded,
        0xFF26A69A,
      ),
    ];
    for (final category in categories) {
      await db.insert('categories', category);
    }

    final createdAt = DateTime.now().toIso8601String();
    final accounts = <Map<String, Object?>>[
      {
        'name': '现金',
        'initial_balance': 0.0,
        'color_value': 0xFF159B68,
        'created_at': createdAt,
      },
      {
        'name': '微信',
        'initial_balance': 0.0,
        'color_value': 0xFF2DBD76,
        'created_at': createdAt,
      },
      {
        'name': '支付宝',
        'initial_balance': 0.0,
        'color_value': 0xFF1677FF,
        'created_at': createdAt,
      },
      {
        'name': '银行卡',
        'initial_balance': 0.0,
        'color_value': 0xFFFFA726,
        'created_at': createdAt,
      },
    ];
    for (final account in accounts) {
      await db.insert('accounts', account);
    }
  }

  Map<String, Object?> _category(
    String name,
    TransactionType type,
    IconData icon,
    int color,
  ) => {
    'name': name,
    'type': type.dbValue,
    'icon_code': icon.codePoint,
    'color_value': color,
    'is_system': 1,
  };

  Future<List<FinanceCategory>> getCategories() async {
    final db = await database;
    final rows = await db.query('categories', orderBy: 'id ASC');
    return rows.map(FinanceCategory.fromMap).toList();
  }

  Future<int> insertCategory(FinanceCategory category) async {
    final db = await database;
    return db.insert('categories', category.toMap(includeId: false));
  }

  Future<void> deleteCategory(int id) async {
    final db = await database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<LedgerAccount>> getAccounts() async {
    final db = await database;
    final rows = await db.query('accounts', orderBy: 'created_at ASC');
    return rows.map(LedgerAccount.fromMap).toList();
  }

  Future<int> insertAccount(LedgerAccount account) async {
    final db = await database;
    return db.insert('accounts', account.toMap(includeId: false));
  }

  Future<void> updateAccount(LedgerAccount account) async {
    final db = await database;
    await db.update(
      'accounts',
      account.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<void> deleteAccount(int id) async {
    final db = await database;
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<BookTransaction>> getTransactions() async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      orderBy: 'occurred_at DESC, id DESC',
    );
    return rows.map(BookTransaction.fromMap).toList();
  }

  Future<int> insertTransaction(BookTransaction transaction) async {
    final db = await database;
    return db.insert('transactions', transaction.toMap(includeId: false));
  }

  Future<void> updateTransaction(BookTransaction transaction) async {
    final db = await database;
    await db.update(
      'transactions',
      transaction.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<void> deleteTransaction(int id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<MonthlyBudget>> getBudgets() async {
    final db = await database;
    final rows = await db.query('budgets');
    return rows.map(MonthlyBudget.fromMap).toList();
  }

  Future<void> upsertBudget(MonthlyBudget budget) async {
    final db = await database;
    await db.insert(
      'budgets',
      budget.toMap(includeId: false),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(String yearMonth, int categoryId) async {
    final db = await database;
    await db.delete(
      'budgets',
      where: 'year_month = ? AND category_id = ?',
      whereArgs: [yearMonth, categoryId],
    );
  }

  Future<bool> accountIsUsed(int id) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM transactions WHERE account_id = ?',
        [id],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<bool> categoryIsUsed(int id) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM transactions WHERE category_id = ?',
        [id],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<Map<String, Object?>> exportData() async {
    final db = await database;
    return {
      'app': '简账',
      'schemaVersion': _databaseVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': await db.query('categories'),
      'accounts': await db.query('accounts'),
      'transactions': await db.query('transactions'),
      'budgets': await db.query('budgets'),
    };
  }

  Future<void> importData(Map<String, Object?> data) async {
    final tables = ['categories', 'accounts', 'transactions', 'budgets'];
    for (final table in tables) {
      if (data[table] is! List) {
        throw const FormatException('备份文件内容不完整');
      }
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('categories');
      await txn.delete('accounts');

      for (final row in data['categories']! as List) {
        await txn.insert('categories', Map<String, Object?>.from(row as Map));
      }
      for (final row in data['accounts']! as List) {
        await txn.insert('accounts', Map<String, Object?>.from(row as Map));
      }
      for (final row in data['transactions']! as List) {
        await txn.insert('transactions', Map<String, Object?>.from(row as Map));
      }
      for (final row in data['budgets']! as List) {
        await txn.insert('budgets', Map<String, Object?>.from(row as Map));
      }
    });
  }

  Future<void> clearLedger() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
    });
  }
}
