import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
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

  int get _limit => 4;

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
        setState(() => _error = appText(context).changePinEnterFourDigits);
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
        setState(() => _error = appText(context).changePinChooseNew);
        return;
      }
      if (_digits == _currentPin) {
        setState(() => _error = appText(context).changePinDifferent);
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
        _error = appText(context).changePinEnterAgain;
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
        SnackBar(content: Text(appText(context).changePinSuccess)),
      );
      context.pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _digits = '';
          final resetCurrent =
              error is SettingsException &&
              (error.message.contains('Incorrect') ||
                  error.message.contains('Try again'));
          _error = resetCurrent
              ? appText(context).changePinIncorrectCurrent
              : appText(context).changePinFailed;
          if (resetCurrent) {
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
    final l10n = appText(context);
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
                      l10n.pinChangeTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: PosStyle.gap),
                    Text(switch (_stage) {
                      _PinStage.current => l10n.changePinCurrent,
                      _PinStage.next => l10n.pinNew,
                      _PinStage.confirm => l10n.pinConfirmNew,
                    }, style: PosStyle.cardTitle),
                    const SizedBox(height: PosStyle.small),
                    Text(switch (_stage) {
                      _PinStage.current => l10n.changePinEnterCurrent,
                      _PinStage.next => l10n.changePinChooseNew,
                      _PinStage.confirm => l10n.changePinEnterAgain,
                    }, style: PosStyle.body),
                    const SizedBox(height: PosStyle.gap),
                    Semantics(
                      label: l10n.pinDigitsEnteredTotal(
                        _digits.length,
                        capacity,
                      ),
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
                      child: Text(
                        _busy ? l10n.pleaseWait : l10n.recoveryContinue,
                      ),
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
