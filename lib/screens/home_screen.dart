import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/finance_models.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import 'add_transaction_screen.dart';
import 'budget_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: state.reload,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Text(
                        '简账',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                            ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: '账本提醒',
                        onPressed: () => _showBudgetNotice(context, state),
                        icon: const Icon(Icons.notifications_none_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _greeting(),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      MonthSwitcher(
                        month: state.selectedMonth,
                        compact: true,
                        onChanged: state.selectMonth,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SummaryCard(state: state),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: '最近明细',
                    actionLabel: '全部',
                    onAction: onShowAll,
                  ),
                  const SizedBox(height: 8),
                  if (state.recentTransactions.isEmpty)
                    EmptyState(
                      icon: Icons.edit_note_rounded,
                      title: '还没有记过账',
                      subtitle: '记录第一笔收支，简账会自动生成统计和预算进度。',
                      actionLabel: '记一笔',
                      onAction: () => _openAdd(context),
                    )
                  else
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (
                            var i = 0;
                            i < state.recentTransactions.length;
                            i++
                          ) ...[
                            Builder(
                              builder: (context) {
                                final transaction = state.recentTransactions[i];
                                final category = state.categoryFor(
                                  transaction.categoryId,
                                )!;
                                return TransactionTile(
                                  transaction: transaction,
                                  category: category,
                                  account: state.accountFor(
                                    transaction.accountId,
                                  ),
                                  dense: true,
                                  onTap: () => _openAdd(
                                    context,
                                    transaction: transaction,
                                  ),
                                );
                              },
                            ),
                            if (i != state.recentTransactions.length - 1)
                              const Divider(indent: 70),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 6) return '夜深了';
    if (hour < 12) return '早上好';
    if (hour < 18) return '下午好';
    return '晚上好';
  }

  Future<void> _openAdd(
    BuildContext context, {
    BookTransaction? transaction,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTransactionScreen(transaction: transaction),
      ),
    );
  }

  void _showBudgetNotice(BuildContext context, LedgerState state) {
    final budget = state.totalBudget;
    final message = budget <= 0
        ? '本月还没有设置预算。设置预算后，这里会提示消费进度。'
        : state.monthExpense > budget
        ? '本月预算已超出 ${formatMoney(state.monthExpense - budget)}，建议查看分类预算。'
        : '本月预算还剩 ${formatMoney(budget - state.monthExpense)}，消费进度 ${(state.budgetProgress * 100).round()}%。';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('本月提醒'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BudgetScreen()),
              );
            },
            child: const Text('查看预算'),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state});

  final LedgerState state;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const BudgetScreen())),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.green, AppColors.greenLight],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.green.withValues(alpha: 0.22),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '本月结余',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatMoney(state.monthBalance, compact: true),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _SummaryValue(label: '收入', value: state.monthIncome),
                      const SizedBox(width: 28),
                      _SummaryValue(label: '支出', value: state.monthExpense),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 106,
              height: 106,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: state.totalBudget <= 0 ? 0 : state.budgetProgress,
                      strokeWidth: 9,
                      strokeCap: StrokeCap.round,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '本月预算',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.totalBudget <= 0
                            ? '未设置'
                            : '${(state.budgetProgress * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 21,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          formatMoney(value, compact: true),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
