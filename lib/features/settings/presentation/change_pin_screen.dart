import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../auth/presentation/pin_screen.dart';
import '../data/settings_repository.dart';

class ChangePinScreen extends ConsumerStatefulWidget {
  const ChangePinScreen({super.key});

  @override
  ConsumerState<ChangePinScreen> createState() => _ChangePinScreenState();
}

enum _PinStage { current, next, confirm }

class _ChangePinScreenState extends ConsumerState<ChangePinScreen> {
  _PinStage _stage = _PinStage.current;
  String _digits = '';
  String _currentPin = '';
  String _newPin = '';
  String? _error;
  bool _busy = false;

  int get _limit => _stage == _PinStage.current ? 6 : 4;

  String get _title => switch (_stage) {
    _PinStage.current => 'Current PIN',
    _PinStage.next => 'New PIN',
    _PinStage.confirm => 'Confirm new PIN',
  };

  String get _hint => switch (_stage) {
    _PinStage.current => 'Enter your current PIN.',
    _PinStage.next => 'Choose 4 digits other than 1234 or repeated digits.',
    _PinStage.confirm => 'Enter the new PIN again.',
  };

  void _press(String key) {
    setState(() {
      _error = null;
      if (key == 'clear') {
        _digits = '';
      } else if (key == 'backspace') {
        if (_digits.isNotEmpty) {
          _digits = _digits.substring(0, _digits.length - 1);
        }
      } else if (_digits.length < _limit) {
        _digits += key;
      }
    });
  }

  Future<void> _continue() async {
    if (_stage == _PinStage.current) {
      if (!PinHash.isValid(_digits)) {
        setState(() => _error = 'Enter 4 to 6 digits.');
        return;
      }
      setState(() {
        _currentPin = _digits;
        _digits = '';
        _stage = _PinStage.next;
      });
      return;
    }
    if (_stage == _PinStage.next) {
      if (!PinHash.isFourDigitPin(_digits) || PinHash.isWeak(_digits)) {
        setState(
          () => _error = 'Choose 4 digits other than 1234 or repeated digits.',
        );
        return;
      }
      if (_digits == _currentPin) {
        setState(
          () => _error = 'Choose a PIN different from your current PIN.',
        );
        return;
      }
      setState(() {
        _newPin = _digits;
        _digits = '';
        _stage = _PinStage.confirm;
      });
      return;
    }
    if (_digits != _newPin) {
      setState(() {
        _digits = '';
        _stage = _PinStage.next;
        _error = 'PINs do not match. Enter your new PIN again.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(settingsRepositoryProvider)
          .changeOwnPin(currentPin: _currentPin, newPin: _newPin);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN changed successfully.')),
      );
      context.pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _digits = '';
          _error = error is SettingsException
              ? error.message
              : 'Could not change the PIN. Please try again.';
          if (_error!.contains('Incorrect') || _error!.contains('Try again')) {
            _stage = _PinStage.current;
            _currentPin = '';
            _newPin = '';
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final capacity = _stage == _PinStage.current ? 6 : 4;
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: posPagePadding(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: PosSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Change PIN',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: PosStyle.gap),
                    Text(_title, style: PosStyle.cardTitle),
                    const SizedBox(height: PosStyle.small),
                    Text(_hint, style: PosStyle.body),
                    const SizedBox(height: PosStyle.gap),
                    Semantics(
                      label:
                          '${_digits.length} of $capacity PIN digits entered',
                      excludeSemantics: true,
                      child: Text(
                        List.generate(
                          capacity,
                          (index) => index < _digits.length ? '●' : '○',
                        ).join('  '),
                        textAlign: TextAlign.center,
                        style: PosStyle.greeting,
                      ),
                    ),
                    if (_error case final error?) ...[
                      const SizedBox(height: PosStyle.small),
                      Text(error, style: PosStyle.errorText),
                    ],
                    const SizedBox(height: PosStyle.gap),
                    PinKeypad(enabled: !_busy, onKey: _press),
                    const SizedBox(height: PosStyle.gap),
                    FilledButton(
                      onPressed:
                          _busy || _digits.length < 4 || _digits.length > _limit
                          ? null
                          : _continue,
                      child: Text(_busy ? 'Please wait…' : 'Continue'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
