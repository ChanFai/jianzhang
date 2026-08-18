import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/finance_models.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'add_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchController = TextEditingController();
  TransactionType? _typeFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    final filtered = state.monthTransactions.where((transaction) {
      if (_typeFilter != null && transaction.type != _typeFilter) return false;
      final query = _searchController.text.trim().toLowerCase();
      if (query.isEmpty) return true;
      final category = state.categoryFor(transaction.categoryId)?.name ?? '';
      final account = state.accountFor(transaction.accountId)?.name ?? '';
      return transaction.note.toLowerCase().contains(query) ||
          category.toLowerCase().contains(query) ||
          account.toLowerCase().contains(query);
    }).toList();
    final grouped = <DateTime, List<BookTransaction>>{};
    for (final transaction in filtered) {
      final date = DateTime(
        transaction.occurredAt.year,
        transaction.occurredAt.month,
        transaction.occurredAt.day,
      );
      grouped.putIfAbsent(date, () => []).add(transaction);
    }

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(
              children: [
                Text(
                  '明细',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                MonthSwitcher(
                  month: state.selectedMonth,
                  compact: true,
                  onChanged: state.selectMonth,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '搜索备注、分类或账户',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _FilterChip(
                  label: '全部',
                  selected: _typeFilter == null,
                  onTap: () => setState(() => _typeFilter = null),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: '支出',
                  selected: _typeFilter == TransactionType.expense,
                  onTap: () =>
                      setState(() => _typeFilter = TransactionType.expense),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: '收入',
                  selected: _typeFilter == TransactionType.income,
                  onTap: () =>
                      setState(() => _typeFilter = TransactionType.income),
                ),
                const Spacer(),
                Text(
                  '${filtered.length} 笔',
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: _searchController.text.isEmpty
                        ? '本月暂无明细'
                        : '没有找到相关明细',
                    subtitle: _searchController.text.isEmpty
                        ? '点击底部加号，开始记录本月收支。'
                        : '换个关键词或筛选条件试试。',
                  )
                : RefreshIndicator(
                    onRefresh: state.reload,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      itemCount: grouped.length,
                      itemBuilder: (context, index) {
                        final date = grouped.keys.elementAt(index);
                        final items = grouped[date]!;
                        final dayExpense = items
                            .where(
                              (item) => item.type == TransactionType.expense,
                            )
                            .fold<double>(0, (sum, item) => sum + item.amount);
                        final dayIncome = items
                            .where(
                              (item) => item.type == TransactionType.income,
                            )
                            .fold<double>(0, (sum, item) => sum + item.amount);
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      transactionDateLabel(date),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '收 ${formatMoney(dayIncome, compact: true)}  支 ${formatMoney(dayExpense, compact: true)}',
                                      style: const TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    for (var i = 0; i < items.length; i++) ...[
                                      Builder(
                                        builder: (context) {
                                          final transaction = items[i];
                                          return TransactionTile(
                                            transaction: transaction,
                                            category: state.categoryFor(
                                              transaction.categoryId,
                                            )!,
                                            account: state.accountFor(
                                              transaction.accountId,
                                            ),
                                            onTap: () =>
                                                Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        AddTransactionScreen(
                                                          transaction:
                                                              transaction,
                                                        ),
                                                  ),
                                                ),
                                          );
                                        },
                                      ),
                                      if (i != items.length - 1)
                                        const Divider(indent: 76),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.green,
      labelStyle: TextStyle(
        color: selected ? Colors.white : null,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? AppColors.green : Theme.of(context).dividerColor,
      ),
    );
  }
}
