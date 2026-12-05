import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_text.dart';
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
    final l10n = appText(context);
    var name = '';
    var pin = '';
    final result = await showPosDialog<({String name, String pin})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(l10n.usersAddCashier),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(l10n.shopInfoName, style: PosStyle.cardTitle),
              ),
              TextField(
                key: const ValueKey('cashier-name-field'),
                autofocus: true,
                maxLength: 80,
                onChanged: (value) => update(() => name = value),
                decoration: InputDecoration(hintText: l10n.usersCashierName),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(l10n.usersTemporaryPin, style: PosStyle.cardTitle),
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
                decoration: InputDecoration(
                  helperText: l10n.usersEnterTemporaryPin,
                ),
              ),
            ],
          ),
          actions: [
            AppButtonColumn(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: name.trim().isEmpty || pin.length != 4
                      ? null
                      : () => Navigator.pop(context, (name: name, pin: pin)),
                  child: Text(l10n.usersCreateAccount),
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
    final l10n = appText(context);
    final adminPin = await requestAdminPin(
      context,
      title: l10n.usersConfirmPinReset,
      description: l10n.usersResetPinDescription(account.name),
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
    final l10n = appText(context);
    final shopName = localizedShopName(
      context,
      ref.read(shopNameProvider).asData?.value ?? defaultShopName,
    );
    await showPosDialog<void>(
      context: context,
      builder: (dialogContext) => SecretScreen(
        child: AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.usersTemporaryPin),
              Text(shopName, style: PosStyle.subtitle),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.usersTemporaryPinMessage(name)),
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
                    label: Text(l10n.usersCopy),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await SharePlus.instance.share(
                        ShareParams(
                          subject: l10n.usersTemporaryPinShareSubject(name),
                          text: l10n.usersTemporaryPinShareText(pin),
                        ),
                      );
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
                    icon: const Icon(Icons.share_outlined),
                    label: Text(l10n.usersShare),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.done),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deactivate(UserAccount account) async {
    final l10n = appText(context);
    final session = ref.read(sessionProvider);
    if (session?.user.id == account.id) return;
    final confirmed = await showPosDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.usersDeactivateQuestion(account.name)),
        content: Text(l10n.usersDeactivateDescription),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.usersDeactivate),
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
    final l10n = appText(context);
    final controller = TextEditingController(text: account.name);
    final name = await showPosDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.usersEditCashierName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.shopInfoName, style: PosStyle.cardTitle),
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 80,
              decoration: InputDecoration(hintText: l10n.usersCashierName),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.save),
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
      final message = appText(context).usersCouldNotSave;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final shopName = localizedShopName(
      context,
      ref.watch(shopNameProvider).asData?.value ?? defaultShopName,
    );
    final session = ref.watch(sessionProvider);
    final accounts = ref.watch(userAccountsProvider);
    final adminCount = ref.watch(adminAccountCountProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shopName)),
      body: SafeArea(
        child: ListView(
          padding: posPagePadding(context),
          children: [
            Text(
              l10n.settingsUsers,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: PosStyle.small),
            Text(l10n.usersDescription, style: PosStyle.subtitle),
            if (adminCount.asData?.value case final count?
                when count.total > 1) ...[
              const SizedBox(height: PosStyle.gap),
              AppCard(
                child: Text(
                  l10n.usersAdminAccountCount(count.total, count.active),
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
                  label: Text(l10n.usersAddCashier),
                ),
              ],
            ),
            const SizedBox(height: PosStyle.gap),
            accounts.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => PosState(
                l10n.usersLoadFailed,
                Icons.error_outline,
                onRetry: () => ref.invalidate(userAccountsProvider),
              ),
              data: (items) => items.isEmpty
                  ? PosState(l10n.usersEmpty, Icons.people_outline)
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
                                      tooltip: l10n.usersManageAccount(
                                        account.name,
                                      ),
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
                                        PopupMenuItem(
                                          value: 'reset',
                                          child: Text(l10n.usersResetPin),
                                        ),
                                        PopupMenuItem(
                                          value: 'rename',
                                          child: Text(l10n.usersEditName),
                                        ),
                                        PopupMenuItem(
                                          value: 'deactivate',
                                          child: Text(l10n.usersDeactivate),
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
