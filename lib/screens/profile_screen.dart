import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/backup_service.dart';
import '../state/ledger_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'accounts_screen.dart';
import 'budget_screen.dart';
import 'categories_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<LedgerState>();
    final totalAssets = state.accounts.fold<double>(
      0,
      (sum, account) => sum + state.accountBalance(account.id),
    );
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          Text(
            '我的',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield_outlined, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      '本地私密账本',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('账户总资产', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 6),
                Text(
                  formatMoney(totalAssets, compact: true),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '数据仅保存在本机，请定期备份。',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _MenuCard(
            children: [
              _MenuItem(
                icon: Icons.account_balance_wallet_outlined,
                color: AppColors.green,
                title: '账户管理',
                subtitle: '${state.accounts.length} 个账户',
                onTap: () => _push(context, const AccountsScreen()),
              ),
              _MenuItem(
                icon: Icons.category_outlined,
                color: const Color(0xFF8E67C7),
                title: '分类管理',
                subtitle: '添加自定义收支分类',
                onTap: () => _push(context, const CategoriesScreen()),
              ),
              _MenuItem(
                icon: Icons.track_changes_rounded,
                color: AppColors.budget,
                title: '预算管理',
                subtitle: state.totalBudget <= 0
                    ? '本月未设置'
                    : '本月 ${formatMoney(state.totalBudget, compact: true)}',
                onTap: () => _push(context, const BudgetScreen()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MenuCard(
            children: [
              _MenuItem(
                icon: Icons.palette_outlined,
                color: const Color(0xFF4B8FD8),
                title: '外观模式',
                subtitle: _themeLabel(state.themeMode),
                onTap: () => _chooseTheme(context, state),
              ),
              _MenuItem(
                icon: Icons.ios_share_rounded,
                color: AppColors.green,
                title: '备份并导出',
                subtitle: '生成 JSON 文件后分享保存',
                onTap: () => _export(context),
              ),
              _MenuItem(
                icon: Icons.restore_rounded,
                color: const Color(0xFF4B8FD8),
                title: '从备份恢复',
                subtitle: '恢复会覆盖当前账本',
                onTap: () => _restore(context, state),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MenuCard(
            children: [
              _MenuItem(
                icon: Icons.delete_sweep_outlined,
                color: AppColors.expense,
                title: '清空账本',
                subtitle: '删除全部流水和预算',
                onTap: () => _clearLedger(context, state),
              ),
              _MenuItem(
                icon: Icons.info_outline_rounded,
                color: AppColors.secondaryText,
                title: '关于简账',
                subtitle: '版本 1.0.0 · 离线个人版',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: '简账',
                  applicationVersion: '1.0.0',
                  applicationLegalese: '离线、私密的个人记账应用\n数据归用户本人所有。',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => '跟随系统',
    ThemeMode.light => '浅色模式',
    ThemeMode.dark => '深色模式',
  };

  Future<void> _push(BuildContext context, Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _chooseTheme(BuildContext context, LedgerState state) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                '外观模式',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            for (final mode in ThemeMode.values)
              ListTile(
                leading: Icon(
                  mode == state.themeMode
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: mode == state.themeMode ? AppColors.green : null,
                ),
                title: Text(_themeLabel(mode)),
                onTap: () => Navigator.pop(context, mode),
              ),
          ],
        ),
      ),
    );
    if (selected != null) await state.setThemeMode(selected);
  }

  Future<void> _export(BuildContext context) async {
    try {
      final file = await BackupService().createAndShareBackup();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('备份已生成：${file.path.split('/').last}')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('备份失败：$error')));
      }
    }
  }

  Future<void> _restore(BuildContext context, LedgerState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('从备份恢复？'),
        content: const Text('恢复后，当前账本会被备份文件完整替换。建议先导出当前数据。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('选择备份'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final restored = await BackupService().pickAndRestore();
      if (restored) await state.refreshAfterRestore();
      if (context.mounted && restored) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('账本恢复成功')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('恢复失败：$error')));
      }
    }
  }

  Future<void> _clearLedger(BuildContext context, LedgerState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空全部账目？'),
        content: const Text('所有流水和预算都会永久删除，账户及分类会保留。此操作无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.clearLedger();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('账本已清空')));
      }
    }
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<_MenuItem> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const Divider(indent: 62),
          ],
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 21),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
