import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/auth/secure_screen.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../data/authentication.dart';

class RecoveryCodeScreen extends ConsumerStatefulWidget {
  const RecoveryCodeScreen({super.key});

  @override
  ConsumerState<RecoveryCodeScreen> createState() => _RecoveryCodeScreenState();
}

class _RecoveryCodeScreenState extends ConsumerState<RecoveryCodeScreen> {
  bool _saved = false;
  bool _busy = false;
  String? _error;

  Future<void> _share(String code) async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        subject: 'JRT Sales recovery code',
        text:
            'JRT Sales admin recovery code: $code\nKeep it private. Anyone with this code can reset the admin PIN.',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _continue() async {
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).confirmRecoverySaved();
      if (mounted) context.go('/home');
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Recovery-code save failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      if (mounted) {
        setState(() {
          _error = kDebugMode
              ? 'Could not save the recovery code: $error'
              : 'Couldn’t save your recovery code. Tap Retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remindLater() async {
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).remindRecoveryLater();
      if (mounted) context.go('/home');
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Recovery reminder failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      if (mounted) {
        setState(() {
          _error = kDebugMode
              ? 'Could not set the reminder: $error'
              : 'Couldn’t set the reminder. Tap Retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final code = ref.read(sessionProvider.notifier).pendingRecoveryCode;
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return SecretScreen(
      child: Scaffold(
        appBar: AppBar(title: Text(shop)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(PosStyle.inset),
            children: [
              const Icon(Icons.key_outlined, size: 56, color: PosStyle.blue),
              const SizedBox(height: PosStyle.gap),
              const Text('Save your recovery code', style: PosStyle.greeting),
              const SizedBox(height: PosStyle.gap),
              const Text(
                'Isulat at itago ito sa ligtas na lugar. Anyone with this code can reset your admin PIN. It is shown only once.',
                style: PosStyle.body,
              ),
              const SizedBox(height: PosStyle.roomy),
              if (code == null)
                const PosState(
                  'This code is no longer available. Sign in and generate a new one in Security settings.',
                  Icons.error_outline,
                )
              else ...[
                PosSurface(
                  child: SelectableText(
                    code,
                    textAlign: TextAlign.center,
                    style: PosStyle.greeting.copyWith(fontSize: 24),
                  ),
                ),
                const SizedBox(height: PosStyle.gap),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: PosStyle.small,
                  runSpacing: PosStyle.small,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              await Clipboard.setData(
                                ClipboardData(text: code),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Code copied.')),
                                );
                              }
                            },
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Copy code'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _share(code),
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Share code'),
                    ),
                  ],
                ),
                const SizedBox(height: PosStyle.gap),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _saved,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _saved = value == true),
                  title: const Text('I saved my recovery code'),
                ),
                if (_error case final error?) ...[
                  const SizedBox(height: PosStyle.small),
                  Text(error, style: PosStyle.errorText),
                ],
                FilledButton(
                  onPressed: _busy || !_saved || session == null
                      ? null
                      : _continue,
                  child: Text(
                    _busy
                        ? 'Please wait…'
                        : _error == null
                        ? 'Continue'
                        : 'Retry',
                  ),
                ),
                if (session?.canRemindRecovery == true)
                  TextButton(
                    onPressed: _busy ? null : _remindLater,
                    child: const Text('Remind me later'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
