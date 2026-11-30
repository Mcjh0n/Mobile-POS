import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../auth/data/authentication.dart';
import '../data/settings_repository.dart';

enum _UserAction { rename, resetPin, deactivate }

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  bool _busy = false;

  Future<void> _edit({CashierAccount? account, bool reset = false}) async {
    final add = account == null;
    final editName = !reset;
    final editPin = add || reset;
    var name = account?.name ?? '';
    var pin = '';
    final result = await showPosDialog<({String name, String pin})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            add
                ? 'Add cashier'
                : reset
                ? 'Reset PIN'
                : 'Edit cashier',
          ),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (editName)
                TextFormField(
                  initialValue: name,
                  autofocus: true,
                  maxLength: 80,
                  onChanged: (value) => update(() => name = value),
                  decoration: const InputDecoration(labelText: 'Cashier name'),
                ),
              if (editPin)
                TextField(
                  autofocus: !editName,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Temporary PIN',
                    helperText: 'Cashier chooses a new PIN at next login.',
                  ),
                  onChanged: (value) => update(() => pin = value),
                ),
            ],
          ),
          actions: [
            AppButtonColumn(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed:
                      (editName && name.trim().isEmpty) ||
                          (editPin && pin.length != 4)
                      ? null
                      : () => Navigator.pop(context, (name: name, pin: pin)),
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    final repository = ref.read(settingsRepositoryProvider);
    await _run(() {
      if (add) return repository.addCashier(result.name, result.pin);
      if (reset) return repository.resetPin(account.id, result.pin);
      return repository.renameCashier(account.id, result.name);
    });
  }

  Future<void> _deactivate(CashierAccount account) async {
    final confirmed = await showPosDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Deactivate ${account.name}?'),
        content: const Text(
          'This cashier will no longer be able to sign in. Past sales stay in the records.',
        ),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Deactivate'),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _run(
      () => ref.read(settingsRepositoryProvider).deactivateCashier(account.id),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final message = error is SettingsException
          ? error.message
          : 'Could not save the cashier account.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = ref.watch(cashierAccountsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shopName)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Cashier accounts',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add cashier'),
            ),
            const SizedBox(height: 12),
            ...users.when(
              loading: () => [const LinearProgressIndicator()],
              error: (_, _) => [
                TextButton(
                  onPressed: () => ref.invalidate(cashierAccountsProvider),
                  child: const Text('Could not load accounts. Retry'),
                ),
              ],
              data: (accounts) => [
                if (accounts.isEmpty) const Text('No cashier accounts yet.'),
                for (final account in accounts)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person_outline),
                    title: Text(account.name),
                    subtitle: Text(account.active ? 'Active' : 'Deactivated'),
                    trailing: account.active
                        ? PopupMenuButton<_UserAction>(
                            enabled: !_busy,
                            tooltip: 'Manage ${account.name}',
                            onSelected: (action) {
                              switch (action) {
                                case _UserAction.rename:
                                  _edit(account: account);
                                case _UserAction.resetPin:
                                  _edit(account: account, reset: true);
                                case _UserAction.deactivate:
                                  _deactivate(account);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: _UserAction.rename,
                                child: Text('Edit name'),
                              ),
                              PopupMenuItem(
                                value: _UserAction.resetPin,
                                child: Text('Reset PIN'),
                              ),
                              PopupMenuItem(
                                value: _UserAction.deactivate,
                                child: Text('Deactivate'),
                              ),
                            ],
                          )
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
