import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/auth/secure_screen.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/authentication.dart';
import 'auth_notice.dart';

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

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) AppSnackbar.show(context, 'Code copied.');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final code = ref.read(sessionProvider.notifier).pendingRecoveryCode;
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return SecretScreen(
      child: Scaffold(
        bottomNavigationBar: code == null
            ? null
            : Material(
                color: AppColors.surface,
                child: SafeArea(
                  top: false,
                  minimum: AppSpace.page,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppButton(
                        onPressed: _busy || !_saved || session == null
                            ? null
                            : _continue,
                        loading: _busy,
                        label: _busy
                            ? 'Please wait…'
                            : _error == null
                            ? 'Continue'
                            : 'Retry',
                      ),
                      if (session?.canRemindRecovery == true)
                        AppButton(
                          onPressed: _busy ? null : _remindLater,
                          label: 'Remind me later',
                          kind: AppButtonKind.text,
                        ),
                    ],
                  ),
                ),
              ),
        body: Column(
          children: [
            AppHeader(shop: shop, showMark: true),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: AppSpace.page,
                  children: [
                    const Icon(
                      Icons.key_outlined,
                      size: AppSpace.icon,
                      color: AppColors.brand,
                    ),
                    const SizedBox(height: AppSpace.md),
                    Semantics(
                      header: true,
                      child: Text(
                        'Save your recovery code',
                        style: AppType.title,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    const Text(
                      'Itago sa ligtas na lugar. This code is shown once. Anyone with it can reset your admin PIN.',
                      style: AppType.body,
                    ),
                    const SizedBox(height: AppSpace.xl),
                    if (code == null)
                      const AuthNotice(
                        message: 'This code is no longer available. Sign in and generate a new one in Security settings.',
                      )
                    else ...[
                      AppCard(
                        child: SelectableText(
                          code,
                          textAlign: TextAlign.center,
                          style: AppType.recoveryCode,
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.sm,
                        children: [
                          AppButton(
                            label: 'Copy code',
                            icon: Icons.copy_outlined,
                            kind: AppButtonKind.secondary,
                            onPressed: _busy ? null : () => _copy(code),
                          ),
                          AppButton(
                            label: 'Share code',
                            icon: Icons.share_outlined,
                            kind: AppButtonKind.secondary,
                            onPressed: _busy ? null : () => _share(code),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.md),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _saved,
                        onChanged: _busy
                            ? null
                            : (value) => setState(() => _saved = value == true),
                        title: const Text(
                          'I saved my recovery code',
                          style: AppType.body,
                        ),
                      ),
                      if (_error case final error?) ...[
                        const SizedBox(height: AppSpace.sm),
                        AuthNotice(message: error),
                      ],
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
