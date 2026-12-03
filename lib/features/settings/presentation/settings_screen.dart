import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/settings_row.dart';
import '../../auth/data/authentication.dart';
import '../../cashier/presentation/cart_activity.dart';
import '../../printer/data/printer_repository.dart';
import '../../auth/data/recovery_repository.dart';
import '../data/settings_repository.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _saving = false;

  Future<void> _changeUser() async {
    final activity = ref.read(cartActivityProvider);
    if (activity.paying) return;
    if (activity.hasItems) {
      final discard = await showPosDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Change user?'),
          content: const Text('The current cart will be cleared.'),
          actions: [
            AppButtonColumn(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Keep cart'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Discard and change'),
                ),
              ],
            ),
          ],
        ),
      );
      if (!mounted ||
          discard != true ||
          ref.read(cartActivityProvider).paying) {
        return;
      }
    }
    ref
        .read(cartActivityProvider.notifier)
        .update(hasItems: false, paying: false);
    ref.read(sessionProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  Future<void> _setAutoPrint(bool enabled) async {
    setState(() => _saving = true);
    try {
      await ref.read(printerRepositoryProvider).setAutoPrint(enabled);
      ref.invalidate(printerAutoPrintProvider);
    } catch (error) {
      if (!mounted) return;
      final message = error is PrinterException
          ? error.message
          : 'Could not save printer settings.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setHomeInventoryValue(bool enabled) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setInventoryDisplay(showOnHome: enabled);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save display settings.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final activity = ref.watch(cartActivityProvider);
    final admin = session?.isAdmin == true;
    final shop = admin ? ref.watch(shopInfoProvider) : null;
    final receiptOptions = admin ? ref.watch(receiptOptionsProvider) : null;
    final recovery = admin ? ref.watch(recoveryStatusProvider) : null;
    final autoPrint = admin ? ref.watch(printerAutoPrintProvider) : null;
    final printerStatus = ref.watch(printerConnectedProvider);
    final printerLabel = printerStatus.isLoading
        ? 'Checking connection…'
        : printerStatus.asData?.value == true
        ? 'Connected'
        : 'Not connected';

    return ListView(
      padding: posPagePadding(context),
      children: [
        if (admin && recovery?.asData?.value.saved == false)
          PosSurface(
            child: Row(
              children: [
                const Icon(Icons.key_outlined, color: PosStyle.blue),
                const SizedBox(width: PosStyle.gap),
                const Expanded(
                  child: Text(
                    'Save an admin recovery code to regain access if you forget your PIN.',
                    style: PosStyle.body,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/settings/security'),
                  child: const Text('Set up'),
                ),
              ],
            ),
          ),
        if (admin)
          _group('Shop', [
            shop!.when(
              loading: PosSkeleton.new,
              error: (_, _) => PosState(
                'Could not load shop info.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(shopInfoProvider),
              ),
              data: (info) => SettingsRow(
                title: 'Shop info',
                icon: Icons.storefront_outlined,
                subtitle: info.name,
                trailing: _chevron,
                onTap: () => context.push('/settings/shop-info'),
              ),
            ),
          ]),
        if (admin)
          _group('Receipt', [
            receiptOptions!.when(
              loading: PosSkeleton.new,
              error: (_, _) => PosState(
                'Could not load receipt settings.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(receiptOptionsProvider),
              ),
              data: (options) => SettingsRow(
                title: 'Receipt',
                icon: Icons.receipt_long_outlined,
                subtitle:
                    '${options.paperWidth} mm · ${options.copies} '
                    '${options.copies == 1 ? 'copy' : 'copies'}',
                trailing: _chevron,
                onTap: () => context.push('/settings/receipt'),
              ),
            ),
          ]),
        if (admin)
          _group('Sales', [
            ref
                .watch(itemDiscountLimitProvider)
                .when(
                  loading: PosSkeleton.new,
                  error: (_, _) => PosState(
                    'Could not load discount settings.',
                    Icons.error_outline,
                    onRetry: () => ref.invalidate(itemDiscountLimitProvider),
                  ),
                  data: (limit) => SettingsRow(
                    icon: Icons.percent_outlined,
                    title: 'Cashier item discount without PIN',
                    subtitle: limit == 0
                        ? 'Always ask for PIN'
                        : 'Up to $limit%',
                    onTap: () => _editLimit(limit),
                  ),
                ),
          ]),
        if (admin)
          if (ref.watch(inventoryDisplayProvider).value case final display?)
            _group('Display', [
              SettingsRow(
                icon: Icons.inventory_2_outlined,
                title: 'Home inventory value',
                subtitle: display.showOnHome ? 'On' : 'Off',
                trailingWidth: 64,
                onTap: _saving
                    ? null
                    : () => _setHomeInventoryValue(!display.showOnHome),
                trailing: MergeSemantics(
                  child: Semantics(
                    label: 'Home inventory value',
                    child: Switch(
                      value: display.showOnHome,
                      onChanged: _saving ? null : _setHomeInventoryValue,
                    ),
                  ),
                ),
              ),
            ]),
        _group('Devices', [
          _link(
            context,
            'Printer',
            Icons.print_outlined,
            '/settings/printer',
            subtitle: printerLabel,
          ),
          if (autoPrint?.asData case final value?)
            SettingsRow(
              icon: Icons.receipt_long_outlined,
              title: 'Auto-print receipt',
              subtitle: value.value ? 'On' : 'Off',
              onTap: _saving ? null : () => _setAutoPrint(!value.value),
              trailing: MergeSemantics(
                child: Semantics(
                  label: 'Auto-print receipt',
                  child: Switch(
                    activeThumbColor: PosStyle.blue,
                    value: value.value,
                    onChanged: _saving ? null : _setAutoPrint,
                  ),
                ),
              ),
            ),
          if (autoPrint?.isLoading == true) const LinearProgressIndicator(),
          if (autoPrint?.hasError == true)
            PosState(
              'Could not load auto-print settings.',
              Icons.error_outline,
              onRetry: () => ref.invalidate(printerAutoPrintProvider),
            ),
        ]),
        if (admin)
          _group('Data', [
            _link(
              context,
              'Backup and restore',
              Icons.backup_outlined,
              '/settings/backup',
              subtitle: 'Manage saved data',
              enabled: !activity.paying,
            ),
            _link(
              context,
              'Audit log',
              Icons.history_outlined,
              '/settings/audit-log',
              subtitle: 'Read security and data changes',
            ),
            _link(
              context,
              'Security',
              Icons.security_outlined,
              '/settings/security',
              subtitle: 'PIN recovery and auto-lock',
            ),
          ]),
        _group('Inventory', [
          _link(
            context,
            'Categories',
            Icons.category_outlined,
            '/settings/categories',
            subtitle: admin ? 'Manage product categories' : 'Browse categories',
          ),
        ]),
        _group('Account', [
          if (session != null)
            SettingsRow(
              icon: Icons.account_circle_outlined,
              title: session.user.name,
              subtitle: admin ? 'Administrator' : 'Cashier',
            ),
          if (session != null)
            _link(
              context,
              'Change PIN',
              Icons.password_outlined,
              '/settings/change-pin',
              subtitle: 'Update your sign-in PIN',
            ),
          if (admin)
            _link(
              context,
              'Users',
              Icons.group_outlined,
              '/settings/users',
              subtitle: 'Manage cashier accounts',
            ),
        ], bottomSpacing: 0),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: PosStyle.inset),
          child: OutlinedButton.icon(
            onPressed: _saving || activity.paying ? null : _changeUser,
            icon: const Icon(Icons.switch_account_outlined),
            label: const Text('Change user'),
          ),
        ),
      ],
    );
  }

  Future<void> _editLimit(int limit) async {
    int? value = limit;
    final selected = await showPosDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Cashier item discount limit'),
          content: TextFormField(
            initialValue: '$limit',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Limit (%)',
              helperText: '0 always requires an admin PIN.',
            ),
            onChanged: (v) => refresh(() => value = int.tryParse(v)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: value != null && value! >= 0 && value! <= 100
                  ? () => Navigator.pop(context, value)
                  : null,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      try {
        await ref
            .read(settingsRepositoryProvider)
            .setItemDiscountLimit(selected);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not save the discount limit.')),
          );
        }
      }
    }
  }

  Widget _group(
    String name,
    List<Widget> rows, {
    double bottomSpacing = PosStyle.roomy,
  }) => Padding(
    padding: EdgeInsets.only(bottom: bottomSpacing),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(name.toUpperCase(), style: PosStyle.sectionLabel),
        const SizedBox(height: PosStyle.small),
        PosSurface(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: 1,
                    indent: SettingsRow.titleInset,
                    endIndent: PosStyle.inset,
                    color: PosStyle.border,
                  ),
                row,
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _link(
    BuildContext context,
    String label,
    IconData icon,
    String route, {
    required String subtitle,
    bool enabled = true,
  }) => SettingsRow(
    icon: icon,
    title: label,
    subtitle: subtitle,
    trailing: _chevron,
    onTap: enabled ? () => context.push(route) : null,
  );

  static const _chevron = Icon(
    Icons.chevron_right,
    size: PosStyle.roomy,
    color: PosStyle.blue,
  );
}
