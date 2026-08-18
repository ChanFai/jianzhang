import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/finance_models.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    final categories = state.categoriesFor(TransactionType.expense);
    final total = state.totalBudget;
    final remaining = total - state.monthExpense;
    return Scaffold(
      appBar: AppBar(title: const Text('预算')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Center(
            child: MonthSwitcher(
              month: state.selectedMonth,
              compact: true,
              onChanged: state.selectMonth,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).brightness == Brightness.light
                ? const Color(0xFFFFFBF2)
                : null,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _editBudget(
                context,
                state,
                categoryId: 0,
                title: '本月总预算',
                current: total,
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本月预算',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      total <= 0 ? '未设置' : formatMoney(total, compact: true),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      total <= 0
                          ? '点击设置本月预算'
                          : '已用 ${formatMoney(state.monthExpense, compact: true)} · ${remaining >= 0 ? '剩余' : '超出'} ${formatMoney(remaining.abs(), compact: true)}',
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: total <= 0 ? 0 : state.budgetProgress,
                              minHeight: 12,
                              color: state.monthExpense > total && total > 0
                                  ? AppColors.expense
                                  : AppColors.budget,
                              backgroundColor: AppColors.budget.withValues(
                                alpha: 0.15,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          total <= 0
                              ? '0%'
                              : '${(state.budgetProgress * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: '分类预算'),
          const SizedBox(height: 8),
          for (final category in categories) ...[
            _CategoryBudgetTile(category: category, state: state),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  static Future<void> _editBudget(
    BuildContext context,
    LedgerState state, {
    required int categoryId,
    required String title,
    required double current,
  }) async {
    final controller = TextEditingController(
      text: current <= 0 ? '' : current.toStringAsFixed(0),
    );
    final value = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              '输入 0 可取消这项预算',
              style: TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'^\d{0,9}(\.\d{0,2})?'),
                ),
              ],
              decoration: const InputDecoration(
                prefixText: '¥ ',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, double.tryParse(controller.text) ?? 0),
              child: const Text('保存预算'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (value != null) await state.setBudget(categoryId, value);
  }
}

class _CategoryBudgetTile extends StatelessWidget {
  const _CategoryBudgetTile({required this.category, required this.state});

  final FinanceCategory category;
  final LedgerState state;

  @override
  Widget build(BuildContext context) {
    final limit = state.budgetForCategory(category.id);
    final spent = state.categoryExpenses[category.id] ?? 0;
    final progress = limit <= 0
        ? 0.0
        : (spent / limit).clamp(0, 1.0).toDouble();
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => BudgetScreen._editBudget(
          context,
          state,
          categoryId: category.id,
          title: '${category.name}预算',
          current: limit,
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CategoryIcon(category: category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            category.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          limit <= 0
                              ? '已用 ${formatMoney(spent, compact: true)} · 未设置'
                              : '${formatMoney(spent, compact: true)} / ${formatMoney(limit, compact: true)}',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: Color(
                          category.colorValue,
                        ).withValues(alpha: 0.12),
                        color: spent > limit && limit > 0
                            ? AppColors.expense
                            : Color(category.colorValue),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
