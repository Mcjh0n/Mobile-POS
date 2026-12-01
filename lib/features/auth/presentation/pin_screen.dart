import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/auth/pin_hash.dart';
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
  int _lockSeconds = 0;
  Timer? _lockTimer;

  void _editPin(String digit) {
    setState(() {
      _error = null;
      if (digit.isEmpty) {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < (widget.changePin ? 4 : 6)) {
        _pin += digit;
      }
    });
  }

  void _keyPressed(String key) {
    switch (key) {
      case 'clear':
        setState(() {
          _pin = '';
          _error = null;
        });
      case 'backspace':
        _editPin('');
      default:
        _editPin(key);
    }
  }

  Future<void> _submit(int? userId) async {
    final controller = ref.read(sessionProvider.notifier);
    if (widget.changePin) {
      if (!PinHash.isFourDigitPin(_pin) || PinHash.isWeak(_pin)) {
        setState(() {
          _error = 'Choose 4 digits other than 1234 or repeated digits.';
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
      if (_firstPin != _pin) {
        setState(() {
          _error = 'PINs do not match. Enter your new PIN again.';
          _firstPin = null;
          _pin = '';
        });
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (widget.changePin) {
        final result = await controller.changeInitialPin(_pin);
        if (!mounted || result.success) return;
        setState(() => _error = 'Could not update the PIN. Try again.');
      } else {
        final result = await controller.login(userId!, _pin);
        if (!mounted || result.accepted) return;
        setState(() {
          _error = result.message ?? 'Incorrect PIN. Try again.';
          _lockSeconds = (result.lockout.inMilliseconds + 999) ~/ 1000;
        });
        _startLockTimer();
      }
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

  void _startLockTimer() {
    _lockTimer?.cancel();
    if (_lockSeconds <= 0) return;
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        _lockSeconds = (_lockSeconds - 1).clamp(0, 300);
        if (_lockSeconds == 0) {
          timer.cancel();
          _error = null;
        } else {
          _error =
              'Try again in ${_lockSeconds ~/ 60}:${(_lockSeconds % 60).toString().padLeft(2, '0')}.';
        }
      });
    });
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = widget.changePin ? null : ref.watch(loginUsersProvider);
    final accounts = users?.asData?.value ?? const <LoginUser>[];
    final pendingUserId = ref.read(sessionProvider.notifier).pendingUserId;
    final selected = accounts.any((user) => user.id == _userId)
        ? _userId
        : accounts.any((user) => user.id == pendingUserId)
        ? pendingUserId
        : accounts.firstOrNull?.id;
    final session = ref.watch(sessionProvider);
    final enabled =
        !_busy && _lockSeconds == 0 && (widget.changePin || selected != null);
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
                                      ? 'Choose a 4-digit PIN. Avoid 1234 and repeated digits.'
                                      : 'Enter your new PIN again.')
                                : 'Piliin ang user at ilagay ang 4-digit PIN. Existing 6-digit PINs still work.',
                          ),
                          if (widget.changePin && session?.pinResetBy != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: PosStyle.small,
                              ),
                              child: Text(
                                'Your PIN was reset by ${session!.pinResetBy}${session.pinResetAt == null ? '' : ' on ${_dateTime(session.pinResetAt!)}'}.',
                                style: PosStyle.subtitle,
                              ),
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
                                onChanged:
                                    _busy ||
                                        accounts.isEmpty ||
                                        pendingUserId != null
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
                              label:
                                  '${_pin.length} of ${widget.changePin ? 4 : 6} PIN digits entered',
                              excludeSemantics: true,
                              child: Text(
                                List.generate(
                                  widget.changePin ? 4 : 6,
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
                          PinKeypad(enabled: enabled, onKey: _keyPressed),
                          const SizedBox(height: PosStyle.small),
                          FilledButton(
                            onPressed:
                                enabled &&
                                    (widget.changePin
                                        ? _pin.length == 4
                                        : _pin.length >= 4 && _pin.length <= 6)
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
                          if (!widget.changePin)
                            TextButton.icon(
                              onPressed: _busy || selected == null
                                  ? null
                                  : () => context.push(
                                      '/forgot-pin?userId=$selected',
                                    ),
                              icon: const Icon(Icons.help_outline),
                              label: const Text('Forgot PIN?'),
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

  String _dateTime(DateTime value) {
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(value.toLocal());
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(value.toLocal()));
    return '$date · $time';
  }
}

class PinKeypad extends StatefulWidget {
  const PinKeypad({super.key, required this.enabled, required this.onKey});

  final bool enabled;
  final ValueChanged<String> onKey;

  @override
  State<PinKeypad> createState() => _PinKeypadState();
}

class _PinKeypadState extends State<PinKeypad> {
  final Set<int> _pointers = {};
  bool _ignoreMultiTouch = false;

  static const _keys = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['clear', '0', 'backspace'],
  ];

  void _dispatch(String key) {
    if (!widget.enabled || _ignoreMultiTouch) return;
    HapticFeedback.selectionClick();
    widget.onKey(key);
  }

  void _pointerDown(PointerDownEvent event) {
    if (_pointers.isNotEmpty) _ignoreMultiTouch = true;
    _pointers.add(event.pointer);
  }

  void _pointerFinished(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty && _ignoreMultiTouch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ignoreMultiTouch = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _pointerDown,
    onPointerUp: _pointerFinished,
    onPointerCancel: _pointerFinished,
    child: Column(
      children: [
        for (final (rowIndex, row) in _keys.indexed) ...[
          if (rowIndex > 0) const SizedBox(height: 12),
          Row(
            children: [
              for (final (columnIndex, key) in row.indexed) ...[
                if (columnIndex > 0) const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey('pin-key-$key'),
                    onPressed: widget.enabled ? () => _dispatch(key) : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(72),
                      overlayColor: PosStyle.blueTint,
                    ),
                    child: switch (key) {
                      'clear' => const Text('Clear'),
                      'backspace' => const Icon(
                        Icons.backspace_outlined,
                        semanticLabel: 'Backspace',
                      ),
                      _ => Text(key, style: PosStyle.pinDigit),
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    ),
  );
}
