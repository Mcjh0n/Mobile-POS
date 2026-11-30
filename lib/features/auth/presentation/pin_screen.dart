import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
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
      body: Column(
        children: [
          PosHeader(
            shop: shopName,
            action: widget.changePin
                ? IconButton(
                    tooltip: 'Log out',
                    color: PosStyle.white,
                    onPressed: _busy
                        ? null
                        : ref.read(sessionProvider.notifier).logout,
                    icon: const Icon(Icons.logout_outlined),
                  )
                : null,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: PosStyle.page,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: PosSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.changePin ? 'Change your PIN' : 'Log in',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: PosStyle.gap),
                          Text(
                            widget.changePin
                                ? (_firstPin == null
                                      ? 'Choose a new 4-digit PIN.'
                                      : 'Enter your new PIN again.')
                                : 'Piliin ang user at ilagay ang 4-digit PIN.',
                          ),
                          const SizedBox(height: PosStyle.formGap),
                          if (users != null)
                            users.when(
                              skipLoadingOnRefresh: false,
                              data: (_) => DropdownButtonFormField<int>(
                                key: ValueKey(selected),
                                initialValue: selected,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Select user',
                                ),
                                items: [
                                  for (final user in accounts)
                                    DropdownMenuItem(
                                      value: user.id,
                                      child: Text(
                                        user.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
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
                              loading: PosSkeleton.new,
                              error: (_, _) => OutlinedButton.icon(
                                onPressed: () =>
                                    ref.invalidate(loginUsersProvider),
                                icon: const Icon(Icons.refresh_outlined),
                                label: const Text(
                                  'Could not load users. Retry',
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: PosStyle.inset,
                            ),
                            child: Semantics(
                              label: '${_pin.length} of 4 PIN digits entered',
                              excludeSemantics: true,
                              child: Text(
                                List.generate(
                                  4,
                                  (i) => i < _pin.length ? '●' : '○',
                                ).join('  '),
                                textAlign: TextAlign.center,
                                style: PosStyle.greeting,
                              ),
                            ),
                          ),
                          if (_error case final error?)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: PosStyle.gap,
                              ),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(error, style: PosStyle.errorText),
                              ),
                            ),
                          for (final row in const ['123', '456', '789', ' 0<'])
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: PosStyle.small,
                              ),
                              child: Row(
                                children: [
                                  for (final key in row.split(''))
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: PosStyle.ring,
                                        ),
                                        child: switch (key) {
                                          ' ' => const SizedBox.shrink(),
                                          '<' => IconButton(
                                            tooltip: 'Delete digit',
                                            onPressed: enabled
                                                ? () => _editPin('')
                                                : null,
                                            icon: const Icon(
                                              Icons.backspace_outlined,
                                            ),
                                          ),
                                          _ => OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(48, 48),
                                            ),
                                            onPressed: enabled
                                                ? () => _editPin(key)
                                                : null,
                                            child: Text(
                                              key,
                                              style: PosStyle.pinDigit,
                                            ),
                                          ),
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          const SizedBox(height: PosStyle.small),
                          FilledButton(
                            onPressed: enabled && _pin.length == 4
                                ? () => _submit(selected)
                                : null,
                            child: Text(
                              _busy
                                  ? 'Please wait…'
                                  : widget.changePin
                                  ? (_firstPin == null
                                        ? 'Continue'
                                        : 'Save PIN')
                                  : 'Log in',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
