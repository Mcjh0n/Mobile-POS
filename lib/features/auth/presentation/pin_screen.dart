import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/pin_dots.dart';
import '../../../core/widgets/pin_keypad.dart';
import '../data/authentication.dart';
import '../domain/session.dart';
import 'auth_notice.dart';
import 'login_account_picker.dart';

export '../../../core/widgets/pin_keypad.dart';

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

  String get _lockoutMessage =>
      'Try again in ${_lockSeconds ~/ 60}:${(_lockSeconds % 60).toString().padLeft(2, '0')}.';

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
          _error = _lockoutMessage;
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
    final submit = AppButton(
      onPressed: enabled && _pin.length == 4 ? () => _submit(selected) : null,
      loading: _busy,
      label: _busy
          ? 'Please wait…'
          : widget.changePin
          ? (_firstPin == null ? 'Continue' : 'Save PIN')
          : 'Log in',
    );
    return Scaffold(
      body: Column(
        children: [
          AppHeader(
            shop: shopName,
            showMark: true,
            action: widget.changePin
                ? IconButton(
                    tooltip: 'Log out',
                    style: IconButton.styleFrom(
                      foregroundColor: AppColors.surface,
                      minimumSize: const Size.square(AppSpace.target),
                    ),
                    icon: const Icon(
                      Icons.logout_outlined,
                      size: AppSpace.icon,
                    ),
                    onPressed: _busy
                        ? null
                        : ref.read(sessionProvider.notifier).logout,
                  )
                : null,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.lg,
                    vertical: AppSpace.xs,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpace.authMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (users != null) ...[
                          Semantics(
                            header: true,
                            child: Text(
                              "Who's signing in?",
                              style: AppType.title,
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          users.when(
                            skipLoadingOnRefresh: false,
                            data: (_) => accounts.isEmpty
                                ? AuthNotice(
                                    message: 'No active users are available. Ask the owner to check your account.',
                                    icon: Icons.person_off_outlined,
                                    info: true,
                                  )
                                : LoginAccountPicker(
                                    accounts: pendingUserId == null
                                        ? accounts
                                        : accounts
                                              .where(
                                                (user) => user.id == selected,
                                              )
                                              .toList(),
                                    selected: selected,
                                    onSelected: _busy || pendingUserId != null
                                        ? null
                                        : (id) => setState(() {
                                            _userId = id;
                                            _pin = '';
                                            _error = null;
                                          }),
                                  ),
                            loading: LoadingSkeleton.new,
                            error: (_, _) => ErrorState(
                              message: 'Could not load users.',
                              retry: () => ref.invalidate(loginUsersProvider),
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('4-digit PIN', style: AppType.row),
                              PinDots(
                                entered: _pin.length,
                                semanticsLabel:
                                    '${_pin.length} of 4 PIN digits entered',
                              ),
                            ],
                          ),
                        ] else ...[
                          Semantics(
                            header: true,
                            child: Text(
                              'Change your PIN',
                              style: AppType.title,
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Text(
                            session?.pinResetBy != null
                                ? 'Your PIN was reset by ${session!.pinResetBy}${session.pinResetAt == null ? '' : ' on ${_dateTime(session.pinResetAt!)}'}.'
                                : 'Set a personal PIN before using the register.',
                            style: AppType.body,
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            'Use 4 digits. Avoid 1234 and repeated digits.',
                            style: AppType.secondary,
                          ),
                          const SizedBox(height: AppSpace.md),
                          _PinEntryRow(
                            label: 'New PIN',
                            entered: _firstPin == null ? _pin.length : 4,
                            active: _firstPin == null,
                          ),
                          const SizedBox(height: AppSpace.sm),
                          _PinEntryRow(
                            label: 'Confirm new PIN',
                            entered: _firstPin == null ? 0 : _pin.length,
                            active: _firstPin != null,
                          ),
                        ],
                        if (_lockSeconds > 0) ...[
                          const SizedBox(height: AppSpace.sm),
                          AuthNotice(
                            message: _lockoutMessage,
                            icon: Icons.lock_clock_outlined,
                          ),
                        ] else if (_error case final error?) ...[
                          const SizedBox(height: AppSpace.sm),
                          AuthNotice(message: error),
                        ],
                        const SizedBox(height: AppSpace.sm),
                        PinKeypad(
                          enabled: enabled,
                          onKey: _keyPressed,
                          compact: true,
                        ),
                        const SizedBox(height: AppSpace.sm),
                        if (widget.changePin)
                          submit
                        else
                          Row(
                            spacing: AppSpace.sm,
                            children: [
                              Expanded(child: submit),
                              Expanded(
                                child: AppButton(
                                  onPressed: _busy || selected == null
                                      ? null
                                      : () => context.push(
                                          '/forgot-pin?userId=$selected',
                                        ),
                                  label: 'Forgot PIN?',
                                  kind: AppButtonKind.text,
                                ),
                              ),
                            ],
                          ),
                      ],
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

class _PinEntryRow extends StatelessWidget {
  const _PinEntryRow({
    required this.label,
    required this.entered,
    required this.active,
  });

  final String label;
  final int entered;
  final bool active;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ExcludeSemantics(
          excluding: !active,
          child: Text(label, style: active ? AppType.row : AppType.secondary),
        ),
      ),
      PinDots(
        entered: entered,
        label: label,
        semanticsLabel: active ? '$entered of 4 PIN digits entered' : null,
      ),
    ],
  );
}
