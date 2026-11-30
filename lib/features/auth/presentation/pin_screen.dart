import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../data/authentication.dart';
import '../domain/session.dart';

class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key, this.changePin = false});

  final bool changePin;

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  int? _userId;
  String _pin = '';
  String? _firstPin;
  String? _error;
  bool _busy = false;

  void _editPin(String digit) {
    setState(() {
      _error = null;
      if (digit.isEmpty) {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 4) {
        _pin += digit;
      }
    });
  }

  Future<void> _submit(int? userId) async {
    final controller = ref.read(sessionProvider.notifier);
    if (widget.changePin) {
      if (_pin == '1234' || (_firstPin != null && _firstPin != _pin)) {
        setState(() {
          _error = _pin == '1234'
              ? 'Choose a PIN other than 1234.'
              : 'PINs do not match. Enter your new PIN again.';
          _firstPin = null;
          _pin = '';
        });
        return;
      }
      if (_firstPin == null) {
        setState(() {
          _firstPin = _pin;
          _pin = '';
          _error = null;
        });
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final accepted = widget.changePin
          ? await controller.changeInitialPin(_pin)
          : await controller.login(userId!, _pin);
      if (!mounted || accepted) return;
      setState(() {
        _error = widget.changePin
            ? 'Could not update the PIN. Try again.'
            : 'Incorrect PIN. Try again.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not access the database. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = widget.changePin ? null : ref.watch(loginUsersProvider);
    final accounts = users?.asData?.value ?? const <LoginUser>[];
    final selected = accounts.any((user) => user.id == _userId)
        ? _userId
        : accounts.firstOrNull?.id;
    final enabled = !_busy && (widget.changePin || selected != null);
    return Scaffold(
      appBar: AppBar(
        title: Text(shopName),
        actions: [
          if (widget.changePin)
            IconButton(
              tooltip: 'Log out',
              onPressed: _busy
                  ? null
                  : ref.read(sessionProvider.notifier).logout,
              icon: const Icon(Icons.logout_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.changePin ? 'Change your PIN' : 'Log in',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.changePin
                        ? (_firstPin == null
                              ? 'Choose a new 4-digit PIN.'
                              : 'Enter your new PIN again.')
                        : 'Piliin ang user at ilagay ang 4-digit PIN.',
                  ),
                  const SizedBox(height: 20),
                  if (users != null)
                    users.when(
                      data: (_) => DropdownButtonFormField<int>(
                        key: ValueKey(selected),
                        initialValue: selected,
                        decoration: const InputDecoration(labelText: 'User'),
                        items: [
                          for (final user in accounts)
                            DropdownMenuItem(
                              value: user.id,
                              child: Text(user.name),
                            ),
                        ],
                        onChanged: _busy || accounts.isEmpty
                            ? null
                            : (id) {
                                setState(() {
                                  _userId = id;
                                  _pin = '';
                                  _error = null;
                                });
                              },
                        disabledHint: const Text('No active users'),
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => const Text('Could not load users.'),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Semantics(
                      label: '${_pin.length} of 4 PIN digits entered',
                      excludeSemantics: true,
                      child: Text(
                        List.generate(
                          4,
                          (i) => i < _pin.length ? '●' : '○',
                        ).join('  '),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  for (final row in const ['123', '456', '789', ' 0<'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          for (final key in row.split(''))
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: switch (key) {
                                  ' ' => const SizedBox.shrink(),
                                  '<' => IconButton(
                                    tooltip: 'Delete digit',
                                    onPressed: enabled
                                        ? () => _editPin('')
                                        : null,
                                    icon: const Icon(Icons.backspace_outlined),
                                  ),
                                  _ => OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    onPressed: enabled
                                        ? () => _editPin(key)
                                        : null,
                                    child: Text(key),
                                  ),
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: enabled && _pin.length == 4
                        ? () => _submit(selected)
                        : null,
                    child: Text(
                      _busy
                          ? 'Please wait…'
                          : widget.changePin
                          ? (_firstPin == null ? 'Continue' : 'Save PIN')
                          : 'Log in',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
