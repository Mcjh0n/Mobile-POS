import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../data/backup_repository.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  static const _mimeType = 'application/vnd.sqlite3';
  bool _busy = false;
  bool _encrypt = false;
  final _password = TextEditingController();

  BackupRepository get _backup => ref.read(backupRepositoryProvider);

  String _filename() {
    final date = DateTime.now()
        .toIso8601String()
        .substring(0, 19)
        .replaceAll(':', '-');
    return 'pos-backup-$date.sqlite';
  }

  Future<void> _save() => _run(() async {
    final l10n = appText(context);
    final bytes = await _backup.createBackup(
      password: _encrypt ? _password.text : null,
    );
    if (!mounted) return;
    final destination = await FilePicker.saveFile(
      fileName: _filename(),
      bytes: bytes,
      mimeType: _mimeType,
      dialogTitle: l10n.backupSaveTitle,
    );
    if (mounted && destination != null) _message(l10n.backupSaved);
  });

  Future<void> _share() => _run(() async {
    final l10n = appText(context);
    final bytes = await _backup.createBackup(
      password: _encrypt ? _password.text : null,
    );
    if (!mounted) return;
    final renderBox = context.findRenderObject() as RenderBox;
    await SharePlus.instance.share(
      ShareParams(
        subject:
            '${ref.read(shopNameProvider).asData?.value ?? l10n.shopFallback} ${l10n.backupShareSubject}',
        files: [XFile.fromData(bytes, mimeType: _mimeType)],
        fileNameOverrides: [_filename()],
        sharePositionOrigin:
            renderBox.localToGlobal(Offset.zero) & renderBox.size,
      ),
    );
  });

  Future<void> _restore() => _run(() async {
    final l10n = appText(context);
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || !mounted) return;
    final file = files.single;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final password = isEncryptedPosBackup(bytes)
        ? await _requestBackupPassword(context)
        : null;
    if (isEncryptedPosBackup(bytes) && password == null) return;
    if (!mounted) return;
    final pin = await requestAdminPin(
      context,
      title: l10n.backupRestoreTitle,
      description: l10n.backupRestoreDescription(file.name),
    );
    if (pin == null || !mounted) return;
    await _backup.restore(bytes, pin, password: password);
    if (!mounted) return;
    ref.read(restartPosProvider)();
  });

  Future<void> _run(Future<void> Function() action) async {
    final l10n = appText(context);
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      _message(l10n.backupOperationFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(localizedShopName(context, shop))),
        body: SafeArea(
          child: ListView(
            padding: PosStyle.page,
            children: [
              Text(
                l10n.backupTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: PosStyle.blue),
                    const SizedBox(width: PosStyle.gap),
                    Expanded(
                      child: Text(l10n.backupSafety, style: PosStyle.body),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PosStyle.gap),
              Text(l10n.backupProtection, style: PosStyle.section),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_outline),
                title: Text(l10n.backupPasswordProtection),
                subtitle: Text(
                  _encrypt
                      ? l10n.backupPasswordForgot
                      : l10n.backupPasswordUnprotected,
                ),
                value: _encrypt,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _encrypt = value),
              ),
              if (_encrypt) ...[
                const SizedBox(height: PosStyle.small),
                Text(l10n.backupPassword, style: PosStyle.cardTitle),
                const SizedBox(height: PosStyle.small),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: l10n.backupAtLeastEight,
                    helperText: l10n.backupPasswordHelper,
                  ),
                ),
              ],
              const SizedBox(height: PosStyle.roomy),
              Text(l10n.backupSaveOrRestore, style: PosStyle.section),
              const SizedBox(height: PosStyle.gap),
              if (_busy) const LinearProgressIndicator(),
              AppButtonColumn(
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(l10n.backupSave),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: const Icon(Icons.share_outlined),
                    label: Text(l10n.backupShare),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _restore,
                    icon: const Icon(Icons.restore_outlined),
                    label: Text(l10n.backupRestore),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> _requestBackupPassword(BuildContext context) {
  final l10n = appText(context);
  final controller = TextEditingController();
  try {
    return showPosDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.backupEncrypted),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.backupPassword, style: PosStyle.cardTitle),
            TextField(
              controller: controller,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(hintText: l10n.backupEnterPassword),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.backupContinue),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  } catch (_) {
    controller.dispose();
    rethrow;
  }
}
