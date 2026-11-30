import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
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
    final result = await showDialog<ShopInfo>(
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

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final shop = ref.watch(shopInfoProvider);
    final activity = ref.watch(cartActivityProvider);
    final admin = session?.isAdmin == true;
    final autoPrint = admin ? ref.watch(printerAutoPrintProvider) : null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (session != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: Text(session.user.name),
              subtitle: Text(admin ? 'Administrator' : 'Cashier'),
            ),
          ),
        const SizedBox(height: 8),
        shop.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => ListTile(
            title: const Text('Could not load shop info'),
            trailing: IconButton(
              onPressed: () => ref.invalidate(shopInfoProvider),
              icon: const Icon(Icons.refresh_outlined),
              tooltip: 'Retry',
            ),
          ),
          data: (info) => ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Shop info'),
            subtitle: Text(
              [
                info.name,
                if (info.address.isNotEmpty) info.address,
                if (info.footer.isNotEmpty) info.footer,
              ].join('\n'),
            ),
            trailing: admin
                ? IconButton(
                    onPressed: _saving ? null : () => _editShop(info),
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit shop info',
                  )
                : null,
          ),
        ),
        _link(context, 'Printer', Icons.print_outlined, '/settings/printer'),
        if (admin) ...[
          if (autoPrint?.asData case final value?)
            SwitchListTile(
              secondary: const Icon(Icons.receipt_long_outlined),
              title: const Text('Auto-print receipt'),
              value: value.value,
              onChanged: _saving
                  ? null
                  : (enabled) => _save(() async {
                      await ref
                          .read(printerRepositoryProvider)
                          .setAutoPrint(enabled);
                      ref.invalidate(printerAutoPrintProvider);
                    }),
            ),
          _link(
            context,
            'Backup and restore',
            Icons.backup_outlined,
            '/settings/backup',
            enabled: !activity.paying,
          ),
          _link(context, 'Users', Icons.group_outlined, '/settings/users'),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _saving || activity.paying ? null : _changeUser,
          icon: const Icon(Icons.switch_account_outlined),
          label: const Text('Change user'),
        ),
      ],
    );
  }

  Widget _link(
    BuildContext context,
    String label,
    IconData icon,
    String route, {
    bool enabled = true,
  }) => ListTile(
    enabled: enabled,
    leading: Icon(icon),
    title: Text(label),
    trailing: const Icon(Icons.chevron_right),
    onTap: enabled ? () => context.push(route) : null,
  );
}
