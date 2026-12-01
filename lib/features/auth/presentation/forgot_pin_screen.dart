import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../data/authentication.dart';
import '../data/recovery_repository.dart';

class ForgotPinScreen extends ConsumerStatefulWidget {
  const ForgotPinScreen({super.key, this.initialUserId});
  final int? initialUserId;

  @override
  ConsumerState<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends ConsumerState<ForgotPinScreen> {
  final _code = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  int? _selectedUserId;
  Future<bool>? _adminFuture;

  @override
  void dispose() {
    _code.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _recover(int userId, String name) async {
    if (_pin.text != _confirm.text) {
      setState(() => _error = 'PINs do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(recoveryRepositoryProvider)
          .recoverAdmin(userId: userId, code: _code.text, newPin: _pin.text);
      if (!mounted) return;
      if (!result.success) {
        setState(
          () => _error = result.message ?? 'Could not recover this account.',
        );
        return;
      }
      ref
          .read(sessionProvider.notifier)
          .completeRecovery(
            userId: userId,
            name: result.name ?? name,
            recoveryCode: result.recoveryCode!,
          );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not recover this account. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = ref.watch(loginUsersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PosStyle.inset),
          children: [
            const Text('Forgot PIN?', style: PosStyle.greeting),
            const SizedBox(height: PosStyle.small),
            const Text(
              'Admins can recover access with a saved recovery code or erase all local data as a last resort. Cashiers must ask the admin to issue a temporary PIN.',
              style: PosStyle.body,
            ),
            const SizedBox(height: PosStyle.gap),
            users.when(
              loading: () => const PosSkeleton(),
              error: (_, _) =>
                  const PosState('Could not load users.', Icons.error_outline),
              data: (accounts) {
                final currentId =
                    accounts.any((user) => user.id == _selectedUserId)
                    ? _selectedUserId
                    : accounts.any((user) => user.id == widget.initialUserId)
                    ? widget.initialUserId
                    : accounts.firstOrNull?.id;
                if (_selectedUserId != currentId) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _selectedUserId = currentId);
                  });
                }
                final user = accounts
                    .where((item) => item.id == currentId)
                    .firstOrNull;
                if (user == null) {
                  return const PosState(
                    'No active users are available.',
                    Icons.person_off_outlined,
                  );
                }
                _adminFuture ??= ref
                    .read(recoveryRepositoryProvider)
                    .isAdminUser(user.id);
                return FutureBuilder<bool>(
                  future: _adminFuture,
                  builder: (context, snapshot) {
                    final isAdmin = snapshot.data == true;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<int>(
                          initialValue: user.id,
                          decoration: const InputDecoration(
                            labelText: 'Account',
                          ),
                          items: [
                            for (final account in accounts)
                              DropdownMenuItem(
                                value: account.id,
                                child: Text(account.name),
                              ),
                          ],
                          onChanged: _busy
                              ? null
                              : (id) => setState(() {
                                  _selectedUserId = id;
                                  _adminFuture = id == null
                                      ? null
                                      : ref
                                            .read(recoveryRepositoryProvider)
                                            .isAdminUser(id);
                                  _error = null;
                                }),
                        ),
                        if (!snapshot.hasData)
                          const Padding(
                            padding: EdgeInsets.only(top: PosStyle.gap),
                            child: PosSkeleton(),
                          )
                        else if (!isAdmin)
                          const Padding(
                            padding: EdgeInsets.only(top: PosStyle.gap),
                            child: PosSurface(
                              child: Text(
                                'Ask an admin to reset your PIN. They will give you a temporary PIN that expires after 24 hours.',
                                style: PosStyle.body,
                              ),
                            ),
                          )
                        else ...[
                          const SizedBox(height: PosStyle.gap),
                          TextField(
                            controller: _code,
                            enabled: !_busy,
                            textCapitalization: TextCapitalization.characters,
                            autocorrect: false,
                            enableSuggestions: false,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Recovery code',
                            ),
                          ),
                          const SizedBox(height: PosStyle.gap),
                          TextField(
                            controller: _pin,
                            enabled: !_busy,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'New PIN',
                              helperText: 'Use 4 digits. Avoid 1234 and repeated digits.',
                            ),
                          ),
                          const SizedBox(height: PosStyle.gap),
                          TextField(
                            controller: _confirm,
                            enabled: !_busy,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Confirm new PIN',
                            ),
                          ),
                          if (_error case final error?) ...[
                            const SizedBox(height: PosStyle.small),
                            Text(error, style: PosStyle.errorText),
                          ],
                          const SizedBox(height: PosStyle.gap),
                          FilledButton(
                            onPressed:
                                _busy ||
                                    _code.text.isEmpty ||
                                    _pin.text.length != 4 ||
                                    _confirm.text.length != 4
                                ? null
                                : () => _recover(user.id, user.name),
                            child: Text(_busy ? 'Please wait…' : 'Reset PIN'),
                          ),
                        ],
                      ],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: PosStyle.roomy),
            ExpansionTile(
              title: const Text('I have no recovery code'),
              children: [
                const Padding(
                  padding: EdgeInsets.all(PosStyle.inset),
                  child: Text(
                    'If you have no recovery code, erase all local data and start over. Restoring a backup brings back the PINs stored in that backup.',
                    style: PosStyle.body,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/reset-data'),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Erase all data'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
