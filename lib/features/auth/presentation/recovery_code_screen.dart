import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../printer/data/printer_repository.dart';
import '../data/authentication.dart';

class RecoveryCodeScreen extends ConsumerStatefulWidget {
  const RecoveryCodeScreen({super.key});

  @override
  ConsumerState<RecoveryCodeScreen> createState() => _RecoveryCodeScreenState();
}

class _RecoveryCodeScreenState extends ConsumerState<RecoveryCodeScreen> {
  bool _saved = false;
  bool _busy = false;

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

  Future<void> _print(String code) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(printerRepositoryProvider)
          .printRecoveryCode(
            ref.read(shopNameProvider).asData?.value ?? defaultShopName,
            code,
          );
      final session = ref.read(sessionProvider);
      if (session != null) {
        await writeSessionAudit(
          ref.read(databaseProvider),
          session,
          action: 'recovery_code_printed',
          target: session.user.name,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recovery code sent to printer.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not print the recovery code.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continue() async {
    setState(() => _busy = true);
    try {
      final saved = await ref
          .read(sessionProvider.notifier)
          .confirmRecoverySaved();
      if (!saved && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not confirm the saved recovery code.'),
          ),
        );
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
    final printer = ref.watch(printerConnectedProvider).asData?.value == true;
    return Scaffold(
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
                            await Clipboard.setData(ClipboardData(text: code));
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
                  if (printer)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _print(code),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Print code'),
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
              FilledButton(
                onPressed: _busy || !_saved || session == null
                    ? null
                    : _continue,
                child: Text(_busy ? 'Please wait…' : 'Continue'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
