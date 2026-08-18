import 'package:intl/intl.dart';

final _currency = NumberFormat('#,##0.00', 'zh_CN');
final _currencyCompact = NumberFormat('#,##0.##', 'zh_CN');

String formatMoney(double value, {bool compact = false}) {
  return '¥${(compact ? _currencyCompact : _currency).format(value)}';
}

String formatSignedMoney(double value, {required bool income}) {
  return '${income ? '+' : '-'}${formatMoney(value, compact: true)}';
}

String yearMonthKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}';

String monthLabel(DateTime date) => '${date.year}年${date.month}月';

DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month);

DateTime shiftMonth(DateTime date, int delta) =>
    DateTime(date.year, date.month + delta);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

String transactionDateLabel(DateTime date) {
  final today = DateTime.now();
  if (isSameDay(date, today)) return '今天';
  if (isSameDay(date, today.subtract(const Duration(days: 1)))) return '昨天';
  return DateFormat('M月d日 E', 'zh_CN').format(date);
}
