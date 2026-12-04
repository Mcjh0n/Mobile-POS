import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/auth/secure_screen.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/settings_row.dart';
import '../../auth/data/authentication.dart';
import '../data/settings_repository.dart';

part 'users_screen_widgets.part.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  bool _busy = false;

  Future<void> _addCashier() async {
    var name = '';
    var pin = '';
    final result = await showPosDialog<({String name, String pin})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Add cashier'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Name', style: PosStyle.cardTitle),
              ),
              TextField(
                key: const ValueKey('cashier-name-field'),
                autofocus: true,
                maxLength: 80,
                onChanged: (value) => update(() => name = value),
                decoration: const InputDecoration(hintText: 'Cashier name'),
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Temporary PIN', style: PosStyle.cardTitle),
              ),
              TextField(
                key: const ValueKey('temporary-pin-field'),
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: (value) => update(() => pin = value),
                decoration: const InputDecoration(
                  helperText: 'Enter a 4-digit PIN. It expires in 24 hours.',
                ),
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
                  onPressed: name.trim().isEmpty || pin.length != 4
                      ? null
                      : () => Navigator.pop(context, (name: name, pin: pin)),
                  child: const Text('Create account'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    String? temporaryPin;
    await _run(() async {
      final repository = ref.read(settingsRepositoryProvider);
      await repository.addCashier(result.name, result.pin);
      temporaryPin = result.pin;
    });
    if (mounted && temporaryPin != null) {
      await _showTemporaryPin(result.name.trim(), temporaryPin!);
    }
  }

  Future<void> _resetPin(UserAccount account) async {
    final adminPin = await requestAdminPin(
      context,
      title: 'Confirm PIN reset',
      description: 'Enter your own admin PIN to reset ${account.name}.',
    );
    if (!mounted || adminPin == null) return;
    String? temporaryPin;
    await _run(() async {
      temporaryPin = await ref
          .read(settingsRepositoryProvider)
          .resetPin(account.id, adminPin);
    });
    if (mounted && temporaryPin != null) {
      await _showTemporaryPin(account.name, temporaryPin!);
    }
  }

  Future<void> _showTemporaryPin(String name, String pin) async {
    final shopName =
        ref.read(shopNameProvider).asData?.value ?? defaultShopName;
    await showPosDialog<void>(
      context: context,
      builder: (dialogContext) => SecretScreen(
        child: AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Temporary PIN'),
              Text(shopName, style: PosStyle.subtitle),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$name must change this PIN after signing in. It expires in 24 hours and is shown once.',
              ),
              const SizedBox(height: PosStyle.gap),
              SelectableText(
                pin,
                textAlign: TextAlign.center,
                style: PosStyle.greeting.copyWith(fontSize: 28),
              ),
              const SizedBox(height: PosStyle.gap),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: PosStyle.small,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: pin));
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await SharePlus.instance.share(
                        ShareParams(
                          subject: 'Temporary PIN for $name',
                          text:
                              'Temporary POS PIN: $pin. Change it after signing in.',
                        ),
                      );
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deactivate(UserAccount account) async {
    final session = ref.read(sessionProvider);
    if (session?.user.id == account.id) return;
    final confirmed = await showPosDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
      () => ref.read(settingsRepositoryProvider).deactivateUser(account.id),
    );
  }

  Future<void> _rename(UserAccount account) async {
    final controller = TextEditingController(text: account.name);
    final name = await showPosDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit cashier name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Name', style: PosStyle.cardTitle),
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 80,
              decoration: const InputDecoration(hintText: 'Cashier name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || name == null) return;
    await _run(
      () =>
          ref.read(settingsRepositoryProvider).renameCashier(account.id, name),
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
          : 'Could not save the user account.';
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
    final session = ref.watch(sessionProvider);
    final accounts = ref.watch(userAccountsProvider);
    final adminCount = ref.watch(adminAccountCountProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shopName)),
      body: SafeArea(
        child: ListView(
          padding: posPagePadding(context),
          children: [
            Text('Users', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: PosStyle.small),
            const Text(
              'Cashier accounts on this device.',
              style: PosStyle.subtitle,
            ),
            if (adminCount.asData?.value case final count?
                when count.total > 1) ...[
              const SizedBox(height: PosStyle.gap),
              AppCard(
                child: Text(
                  '${count.total} admin accounts exist (${count.active} active). '
                  'Existing accounts were kept; adding admins is disabled.',
                  style: PosStyle.body,
                ),
              ),
            ],
            const SizedBox(height: PosStyle.gap),
            Wrap(
              spacing: PosStyle.small,
              runSpacing: PosStyle.small,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : _addCashier,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Add cashier'),
                ),
              ],
            ),
            const SizedBox(height: PosStyle.gap),
            accounts.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => PosState(
                'Could not load accounts.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(userAccountsProvider),
              ),
              data: (items) => items.isEmpty
                  ? const PosState(
                      'No user accounts yet.',
                      Icons.people_outline,
                    )
                  : AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (index, account) in items.indexed) ...[
                            if (index > 0)
                              const Divider(
                                height: 1,
                                indent: SettingsRow.titleInset,
                                endIndent: PosStyle.inset,
                              ),
                            ListTile(
                              leading: Icon(
                                account.role == UserRole.admin
                                    ? Icons.admin_panel_settings_outlined
                                    : Icons.person_outline,
                              ),
                              title: Text(
                                account.name,
                                style: PosStyle.rowTitle,
                              ),
                              subtitle: _CashierStatus(account: account),
                              trailing:
                                  !account.active ||
                                      session?.user.id == account.id
                                  ? null
                                  : PopupMenuButton<String>(
                                      enabled: !_busy,
                                      tooltip: 'Manage ${account.name}',
                                      onSelected: (action) {
                                        if (action == 'reset') {
                                          _resetPin(account);
                                        }
                                        if (action == 'deactivate') {
                                          _deactivate(account);
                                        }
                                        if (action == 'rename') {
                                          _rename(account);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        const PopupMenuItem(
                                          value: 'reset',
                                          child: Text('Reset PIN'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'rename',
                                          child: Text('Edit name'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'deactivate',
                                          child: Text('Deactivate'),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
