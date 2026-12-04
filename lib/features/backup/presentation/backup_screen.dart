import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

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
    return 'motor-parts-pos-$date.sqlite';
  }

  Future<void> _save() => _run(() async {
    final bytes = await _backup.createBackup(
      password: _encrypt ? _password.text : null,
    );
    if (!mounted) return;
    final destination = await FilePicker.saveFile(
      fileName: _filename(),
      bytes: bytes,
      mimeType: _mimeType,
      dialogTitle: 'Save POS backup',
    );
    if (mounted && destination != null) _message('Backup saved.');
  });

  Future<void> _share() => _run(() async {
    final bytes = await _backup.createBackup(
      password: _encrypt ? _password.text : null,
    );
    if (!mounted) return;
    final renderBox = context.findRenderObject() as RenderBox;
    await SharePlus.instance.share(
      ShareParams(
        subject: 'Motor Parts POS backup',
        files: [XFile.fromData(bytes, mimeType: _mimeType)],
        fileNameOverrides: [_filename()],
        sharePositionOrigin:
            renderBox.localToGlobal(Offset.zero) & renderBox.size,
      ),
    );
  });

  Future<void> _restore() => _run(() async {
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
      title: 'Restore POS backup?',
      description:
          'Replace all local sales, inventory, users, and settings with ${file.name}? '
          'Save a backup first if you need the current data. You will sign in again using an account from the restored backup.',
    );
    if (pin == null || !mounted) return;
    await _backup.restore(bytes, pin, password: password);
    if (!mounted) return;
    ref.read(restartPosProvider)();
  });

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      _message(
        error is BackupException
            ? error.message
            : 'Could not complete the backup operation.',
      );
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
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(shop)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Backup and restore',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: PosStyle.blue),
                    const SizedBox(width: PosStyle.gap),
                    const Expanded(
                      child: Text(
                        'Backups include shop data and account PIN hashes. Keep each file private.',
                        style: PosStyle.body,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PosStyle.gap),
              const Text('Backup protection', style: PosStyle.section),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_outline),
                title: const Text('Protect backups with a password'),
                subtitle: Text(
                  _encrypt
                      ? 'If you forget this password, the backup cannot be opened.'
                      : 'Plain backups are not protected and can be opened by anyone with the file.',
                ),
                value: _encrypt,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _encrypt = value),
              ),
              if (_encrypt) ...[
                const SizedBox(height: PosStyle.small),
                const Text('Backup password', style: PosStyle.cardTitle),
                const SizedBox(height: PosStyle.small),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    hintText: 'At least 8 characters',
                    helperText:
                        'Use at least 8 characters. Password is not stored.',
                  ),
                ),
              ],
              const SizedBox(height: PosStyle.roomy),
              const Text('Save or restore', style: PosStyle.section),
              const SizedBox(height: PosStyle.gap),
              if (_busy) const LinearProgressIndicator(),
              AppButtonColumn(
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save backup'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _share,
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share backup'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _restore,
                    icon: const Icon(Icons.restore_outlined),
                    label: const Text('Restore from file'),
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
  final controller = TextEditingController();
  try {
    return showPosDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Encrypted backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Backup password', style: PosStyle.cardTitle),
            TextField(
              controller: controller,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(hintText: 'Enter password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Continue'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  } catch (_) {
    controller.dispose();
    rethrow;
  }
}
