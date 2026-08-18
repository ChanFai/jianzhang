import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/finance_models.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  static const _colors = [
    0xFF159B68,
    0xFF1677FF,
    0xFFFFA726,
    0xFFFF5B4A,
    0xFF8E67C7,
    0xFF26A69A,
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    return Scaffold(
      appBar: AppBar(title: const Text('账户管理')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editAccount(context, state),
        icon: const Icon(Icons.add_rounded),
        label: const Text('添加账户'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        itemCount: state.accounts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final account = state.accounts[index];
          final color = Color(account.colorValue);
          return Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(Icons.account_balance_wallet_rounded, color: color),
              ),
              title: Text(
                account.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '初始余额 ${formatMoney(account.initialBalance, compact: true)}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(
                      state.accountBalance(account.id),
                      compact: true,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const Text(
                    '当前余额',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              onTap: () => _editAccount(context, state, account: account),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editAccount(
    BuildContext context,
    LedgerState state, {
    LedgerAccount? account,
  }) async {
    final nameController = TextEditingController(text: account?.name ?? '');
    final balanceController = TextEditingController(
      text: account == null ? '' : account.initialBalance.toStringAsFixed(2),
    );
    var colorValue = account?.colorValue ?? _colors.first;
    final result = await showDialog<_AccountFormResult>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(account == null ? '添加账户' : '编辑账户'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  maxLength: 12,
                  decoration: const InputDecoration(
                    labelText: '账户名称',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^-?\d{0,9}(\.\d{0,2})?'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: '初始余额',
                    prefixText: '¥ ',
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final value in _colors)
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setDialogState(() => colorValue = value),
                        child: Container(
                          width: 34,
                          height: 34,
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
            if (account != null)
              TextButton(
                onPressed: () => Navigator.pop(
                  dialogContext,
                  const _AccountFormResult.delete(),
                ),
                child: const Text(
                  '删除',
                  style: TextStyle(color: AppColors.expense),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  _AccountFormResult.save(
                    nameController.text.trim(),
                    double.tryParse(balanceController.text) ?? 0,
                    colorValue,
                  ),
                );
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    balanceController.dispose();
    if (result == null) return;
    try {
      if (result.delete && account != null) {
        await state.deleteAccount(account.id);
      } else if (account == null) {
        await state.addAccount(
          name: result.name!,
          initialBalance: result.balance!,
          colorValue: result.colorValue!,
        );
      } else {
        await state.updateAccount(
          account.copyWith(
            name: result.name,
            initialBalance: result.balance,
            colorValue: result.colorValue,
          ),
        );
      }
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

class _AccountFormResult {
  const _AccountFormResult.save(this.name, this.balance, this.colorValue)
    : delete = false;
  const _AccountFormResult.delete()
    : name = null,
      balance = null,
      colorValue = null,
      delete = true;

  final String? name;
  final double? balance;
  final int? colorValue;
  final bool delete;
}
