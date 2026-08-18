import 'package:flutter_test/flutter_test.dart';
import 'package:jianzhang/models/finance_models.dart';
import 'package:jianzhang/utils/formatters.dart';

void main() {
  group('金额与日期格式化', () {
    test('金额包含货币符号和千分位', () {
      expect(formatMoney(12345.6), '¥12,345.60');
      expect(formatSignedMoney(38, income: false), '-¥38');
      expect(formatSignedMoney(18600, income: true), '+¥18,600');
    });

    test('月份键稳定生成', () {
      expect(yearMonthKey(DateTime(2026, 8, 12)), '2026-08');
      expect(isSameMonth(DateTime(2026, 8, 1), DateTime(2026, 8, 31)), isTrue);
    });
  });

  test('流水能够无损转换为数据库 Map', () {
    final now = DateTime(2026, 8, 12, 9, 30);
    final transaction = BookTransaction(
      id: 7,
      type: TransactionType.expense,
      amount: 38,
      categoryId: 1,
      accountId: 2,
      note: '午餐',
      occurredAt: now,
      createdAt: now,
      updatedAt: now,
    );

    final restored = BookTransaction.fromMap(transaction.toMap());
    expect(restored.id, 7);
    expect(restored.type, TransactionType.expense);
    expect(restored.amount, 38);
    expect(restored.note, '午餐');
    expect(restored.occurredAt, now);
  });
}
