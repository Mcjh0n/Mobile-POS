import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/settings_row.dart';
import '../../auth/data/authentication.dart';
import '../../cashier/presentation/cart_activity.dart';
import '../../printer/data/printer_repository.dart';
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

  Future<void> _save(Future<void> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final message = error is SettingsException
          ? error.message
          : 'Could not save settings.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editShop(ShopInfo shop) async {
    var name = shop.name;
    var address = shop.address;
    var footer = shop.footer;
    final result = await showPosDialog<ShopInfo>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit shop info'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: name,
              decoration: const InputDecoration(labelText: 'Shop name'),
              onChanged: (value) => name = value,
              maxLength: 100,
            ),
            TextFormField(
              initialValue: address,
              decoration: const InputDecoration(labelText: 'Address'),
              onChanged: (value) => address = value,
              maxLength: 250,
              maxLines: 2,
            ),
            TextFormField(
              initialValue: footer,
              decoration: const InputDecoration(labelText: 'Receipt footer'),
              onChanged: (value) => footer = value,
              maxLength: 250,
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, (
              name: name,
              address: address,
              footer: footer,
            )),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    await _save(() => ref.read(settingsRepositoryProvider).saveShop(result));
  }

  Future<void> _setAutoPrint(bool enabled) => _save(() async {
    await ref.read(printerRepositoryProvider).setAutoPrint(enabled);
    ref.invalidate(printerAutoPrintProvider);
  });

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final shop = ref.watch(shopInfoProvider);
    final activity = ref.watch(cartActivityProvider);
    final admin = session?.isAdmin == true;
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
        _group('Shop', [
          shop.when(
            loading: PosSkeleton.new,
            error: (_, _) => PosState(
              'Could not load shop info.',
              Icons.error_outline,
              onRetry: () => ref.invalidate(shopInfoProvider),
            ),
            data: (info) => SettingsRow(
              title: 'Shop info',
              icon: Icons.storefront_outlined,
              trailing: admin
                  ? IconButton(
                      onPressed: _saving ? null : () => _editShop(info),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: PosStyle.blue,
                      ),
                      iconSize: PosStyle.roomy,
                      tooltip: 'Edit shop info',
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.zero,
                    )
                  : null,
              details: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (label, value) in [
                    ('Name', info.name),
                    ('Address', info.address),
                    ('Receipt footer', info.footer),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: PosStyle.small),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: PosStyle.subtitle),
                          const SizedBox(height: PosStyle.small),
                          Text(
                            value.isEmpty ? '—' : value,
                            style: PosStyle.rowTitle,
                          ),
                        ],
                      ),
                    ),
                ],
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
          ]),
        _group('Account', [
          if (session != null)
            SettingsRow(
              icon: Icons.account_circle_outlined,
              title: session.user.name,
              subtitle: admin ? 'Administrator' : 'Cashier',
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
    trailing: const Icon(
      Icons.chevron_right,
      size: PosStyle.roomy,
      color: PosStyle.blue,
    ),
    onTap: enabled ? () => context.push(route) : null,
  );
}
