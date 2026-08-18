import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_database.dart';
import '../models/finance_models.dart';
import '../utils/formatters.dart';

class LedgerState extends ChangeNotifier {
  LedgerState({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  List<FinanceCategory> categories = const [];
  List<LedgerAccount> accounts = const [];
  List<BookTransaction> transactions = const [];
  List<MonthlyBudget> budgets = const [];
  DateTime selectedMonth = startOfMonth(DateTime.now());
  ThemeMode themeMode = ThemeMode.system;
  bool initialized = false;
  bool busy = false;
  Object? initializationError;

  Future<void> initialize() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      themeMode = switch (preferences.getString('themeMode')) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      await reload();
      initialized = true;
    } catch (error) {
      initializationError = error;
    }
    notifyListeners();
  }

  Future<void> reload() async {
    categories = await _database.getCategories();
    accounts = await _database.getAccounts();
    transactions = await _database.getTransactions();
    budgets = await _database.getBudgets();
    notifyListeners();
  }

  void selectMonth(DateTime month) {
    selectedMonth = startOfMonth(month);
    notifyListeners();
  }

  List<BookTransaction> get monthTransactions => transactions
      .where(
        (transaction) => isSameMonth(transaction.occurredAt, selectedMonth),
      )
      .toList();

  List<BookTransaction> get recentTransactions => transactions.take(5).toList();

  double get monthIncome => monthTransactions
      .where((transaction) => transaction.type == TransactionType.income)
      .fold(0, (sum, transaction) => sum + transaction.amount);

  double get monthExpense => monthTransactions
      .where((transaction) => transaction.type == TransactionType.expense)
      .fold(0, (sum, transaction) => sum + transaction.amount);

  double get monthBalance => monthIncome - monthExpense;

  String get selectedMonthKey => yearMonthKey(selectedMonth);

  double get totalBudget => budgetForCategory(0);

  double get budgetProgress =>
      totalBudget <= 0 ? 0 : (monthExpense / totalBudget).clamp(0, 1.0);

  FinanceCategory? categoryFor(int id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  LedgerAccount? accountFor(int id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  List<FinanceCategory> categoriesFor(TransactionType type) =>
      categories.where((category) => category.type == type).toList();

  Map<int, double> get categoryExpenses {
    final result = <int, double>{};
    for (final transaction in monthTransactions) {
      if (transaction.type == TransactionType.expense) {
        result.update(
          transaction.categoryId,
          (value) => value + transaction.amount,
          ifAbsent: () => transaction.amount,
        );
      }
    }
    return result;
  }

  List<MapEntry<int, double>> get sortedCategoryExpenses {
    final entries = categoryExpenses.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  double budgetForCategory(int categoryId) {
    for (final budget in budgets) {
      if (budget.yearMonth == selectedMonthKey &&
          budget.categoryId == categoryId) {
        return budget.limitAmount;
      }
    }
    return 0;
  }

  double accountBalance(int accountId) {
    final account = accountFor(accountId);
    var balance = account?.initialBalance ?? 0;
    for (final transaction in transactions) {
      if (transaction.accountId == accountId) {
        balance += transaction.type == TransactionType.income
            ? transaction.amount
            : -transaction.amount;
      }
    }
    return balance;
  }

  List<double> get lastSevenDayExpenses {
    final today = DateTime.now();
    final start = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 6));
    final totals = List<double>.filled(7, 0);
    for (final transaction in transactions) {
      if (transaction.type != TransactionType.expense) continue;
      final day = DateTime(
        transaction.occurredAt.year,
        transaction.occurredAt.month,
        transaction.occurredAt.day,
      );
      final index = day.difference(start).inDays;
      if (index >= 0 && index < totals.length) {
        totals[index] += transaction.amount;
      }
    }
    return totals;
  }

  Future<void> saveTransaction(BookTransaction transaction) async {
    await _runBusy(() async {
      if (transaction.id == null) {
        await _database.insertTransaction(transaction);
      } else {
        await _database.updateTransaction(transaction);
      }
      transactions = await _database.getTransactions();
    });
  }

  Future<void> deleteTransaction(int id) async {
    await _runBusy(() async {
      await _database.deleteTransaction(id);
      transactions = await _database.getTransactions();
    });
  }

  Future<void> setBudget(int categoryId, double amount) async {
    await _runBusy(() async {
      if (amount <= 0) {
        await _database.deleteBudget(selectedMonthKey, categoryId);
      } else {
        await _database.upsertBudget(
          MonthlyBudget(
            id: null,
            yearMonth: selectedMonthKey,
            categoryId: categoryId,
            limitAmount: amount,
          ),
        );
      }
      budgets = await _database.getBudgets();
    });
  }

  Future<void> addAccount({
    required String name,
    required double initialBalance,
    required int colorValue,
  }) async {
    await _runBusy(() async {
      await _database.insertAccount(
        LedgerAccount(
          id: 0,
          name: name.trim(),
          initialBalance: initialBalance,
          colorValue: colorValue,
          createdAt: DateTime.now(),
        ),
      );
      accounts = await _database.getAccounts();
    });
  }

  Future<void> updateAccount(LedgerAccount account) async {
    await _runBusy(() async {
      await _database.updateAccount(account);
      accounts = await _database.getAccounts();
    });
  }

  Future<void> deleteAccount(int id) async {
    if (accounts.length <= 1) throw StateError('至少需要保留一个账户');
    if (await _database.accountIsUsed(id)) {
      throw StateError('该账户已有流水，无法删除');
    }
    await _runBusy(() async {
      await _database.deleteAccount(id);
      accounts = await _database.getAccounts();
    });
  }

  Future<void> addCategory({
    required String name,
    required TransactionType type,
    required int iconCode,
    required int colorValue,
  }) async {
    await _runBusy(() async {
      await _database.insertCategory(
        FinanceCategory(
          id: 0,
          name: name.trim(),
          type: type,
          iconCode: iconCode,
          colorValue: colorValue,
          isSystem: false,
        ),
      );
      categories = await _database.getCategories();
    });
  }

  Future<void> deleteCategory(FinanceCategory category) async {
    if (category.isSystem) throw StateError('系统分类不能删除');
    if (await _database.categoryIsUsed(category.id)) {
      throw StateError('该分类已有流水，无法删除');
    }
    await _runBusy(() async {
      await _database.deleteCategory(category.id);
      categories = await _database.getCategories();
    });
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('themeMode', mode.name);
  }

  Future<void> clearLedger() async {
    await _runBusy(() async {
      await _database.clearLedger();
      transactions = const [];
      budgets = const [];
    });
  }

  Future<void> refreshAfterRestore() => reload();

  Future<void> _runBusy(Future<void> Function() operation) async {
    busy = true;
    notifyListeners();
    try {
      await operation();
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
