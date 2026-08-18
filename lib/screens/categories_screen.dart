import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/finance_models.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TransactionType _type = TransactionType.expense;

  static const _icons = [
    Icons.label_rounded,
    Icons.coffee_rounded,
    Icons.pets_rounded,
    Icons.flight_rounded,
    Icons.fitness_center_rounded,
    Icons.child_friendly_rounded,
    Icons.build_rounded,
    Icons.favorite_rounded,
  ];
  static const _colors = [
    0xFF159B68,
    0xFF4B8FD8,
    0xFFFFA726,
    0xFFFF5B4A,
    0xFF8E67C7,
    0xFF26A69A,
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    final categories = state.categoriesFor(_type);
    return Scaffold(
      appBar: AppBar(title: const Text('分类管理')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addCategory(context, state),
        icon: const Icon(Icons.add_rounded),
        label: const Text('自定义分类'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('支出分类'),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('收入分类'),
                ),
              ],
              selected: {_type},
              showSelectedIcon: false,
              onSelectionChanged: (value) =>
                  setState(() => _type = value.first),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 100),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.05,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                return Card(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onLongPress: category.isSystem
                        ? null
                        : () => _deleteCategory(context, state, category),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CategoryIcon(category: category),
                        const SizedBox(height: 9),
                        Text(
                          category.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          category.isSystem ? '系统' : '长按删除',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addCategory(BuildContext context, LedgerState state) async {
    final nameController = TextEditingController();
    var icon = _icons.first;
    var colorValue = _colors.first;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('添加${_type.label}分类'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: '分类名称',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final item in _icons)
                      InkWell(
                        onTap: () => setDialogState(() => icon = item),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: item == icon
                                ? Color(colorValue)
                                : Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item,
                            color: item == icon ? Colors.white : null,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final value in _colors)
                      InkWell(
                        onTap: () => setDialogState(() => colorValue = value),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Color(value),
                            shape: BoxShape.circle,
                            border: value == colorValue
                                ? Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    width: 3,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await state.addCategory(
        name: nameController.text,
        type: _type,
        iconCode: icon.codePoint,
        colorValue: colorValue,
      );
    }
    nameController.dispose();
  }

  Future<void> _deleteCategory(
    BuildContext context,
    LedgerState state,
    FinanceCategory category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('删除“${category.name}”？'),
        content: const Text('仅没有流水记录的自定义分类可以删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await state.deleteCategory(category);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Bad state: ', '')),
          ),
        );
      }
    }
  }
}
