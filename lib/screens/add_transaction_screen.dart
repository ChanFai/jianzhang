import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/finance_models.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key, this.transaction});

  final BookTransaction? transaction;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  TransactionType _type = TransactionType.expense;
  int? _categoryId;
  int? _accountId;
  DateTime _date = DateTime.now();
  bool _prepared = false;

  bool get _editing => widget.transaction != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prepared) return;
    final state = context.read<LedgerState>();
    final transaction = widget.transaction;
    if (transaction != null) {
      _type = transaction.type;
      _amountController.text = transaction.amount.toStringAsFixed(2);
      _noteController.text = transaction.note;
      _categoryId = transaction.categoryId;
      _accountId = transaction.accountId;
      _date = transaction.occurredAt;
    } else {
      _categoryId = state.categoriesFor(_type).firstOrNull?.id;
      _accountId = state.accounts.firstOrNull?.id;
    }
    _prepared = true;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    final categories = state.categoriesFor(_type);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? '编辑账目' : '记一笔'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: '删除',
              onPressed: state.busy ? null : () => _delete(context, state),
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.expense,
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('支出'),
                ),
                ButtonSegment(value: TransactionType.income, label: Text('收入')),
              ],
              selected: {_type},
              showSelectedIcon: false,
              style: ButtonStyle(
                visualDensity: const VisualDensity(vertical: 2),
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected)
                      ? AppColors.green
                      : null;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.selected)
                      ? Colors.white
                      : null;
                }),
              ),
              onSelectionChanged: (selection) {
                setState(() {
                  _type = selection.first;
                  _categoryId = state.categoriesFor(_type).firstOrNull?.id;
                });
              },
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _amountController,
              autofocus: !_editing,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'^\d{0,9}(\.\d{0,2})?'),
                ),
              ],
              style: const TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
              decoration: const InputDecoration(
                prefixText: '¥ ',
                hintText: '0.00',
                filled: false,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
              ),
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null || amount <= 0) return '请输入大于 0 的金额';
                return null;
              },
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 0.85,
                mainAxisSpacing: 12,
                crossAxisSpacing: 10,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final selected = category.id == _categoryId;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _categoryId = category.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: selected
                          ? Color(category.colorValue).withValues(alpha: 0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? Color(category.colorValue)
                            : Theme.of(context).dividerColor,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CategoryIcon(
                          category: category,
                          selected: selected,
                          size: 44,
                        ),
                        const SizedBox(height: 7),
                        Text(
                          category.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected ? FontWeight.w700 : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  TextFormField(
                    controller: _noteController,
                    textInputAction: TextInputAction.done,
                    maxLength: 50,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.edit_note_rounded),
                      labelText: '备注',
                      hintText: '写点什么（选填）',
                      counterText: '',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('账户'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(state.accountFor(_accountId ?? -1)?.name ?? '请选择'),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    onTap: () => _pickAccount(context, state),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('日期'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(DateFormat('yyyy年M月d日 HH:mm').format(_date)),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    onTap: () => _pickDateTime(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: state.busy ? null : () => _save(state),
              child: state.busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_editing ? '保存修改' : '保存'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAccount(BuildContext context, LedgerState state) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text(
                '选择账户',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ),
            for (final account in state.accounts)
              ListTile(
                leading: Icon(
                  account.id == _accountId
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: account.id == _accountId ? AppColors.green : null,
                ),
                title: Text(account.name),
                subtitle: Text(
                  '当前余额 ${state.accountBalance(account.id).toStringAsFixed(2)}',
                ),
                onTap: () => Navigator.pop(context, account.id),
              ),
          ],
        ),
      ),
    );
    if (selected != null) setState(() => _accountId = selected);
  }

  Future<void> _pickDateTime(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (time == null) return;
    setState(
      () => _date = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save(LedgerState state) async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null || _accountId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请选择分类和账户')));
      return;
    }
    final now = DateTime.now();
    final existing = widget.transaction;
    await state.saveTransaction(
      BookTransaction(
        id: existing?.id,
        type: _type,
        amount: double.parse(_amountController.text),
        categoryId: _categoryId!,
        accountId: _accountId!,
        note: _noteController.text.trim(),
        occurredAt: _date,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete(BuildContext context, LedgerState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除这笔账？'),
        content: const Text('删除后无法撤销。'),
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
    if (confirmed == true && widget.transaction?.id != null) {
      await state.deleteTransaction(widget.transaction!.id!);
      if (mounted) Navigator.pop(this.context);
    }
  }
}
