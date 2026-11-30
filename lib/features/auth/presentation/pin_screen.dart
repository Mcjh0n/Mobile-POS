import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
                          PinKeypad(enabled: enabled, onKey: _keyPressed),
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
