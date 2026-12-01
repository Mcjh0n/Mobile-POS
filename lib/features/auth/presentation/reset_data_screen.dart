import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../data/app_reset_repository.dart';
import '../data/authentication.dart';

class ResetDataScreen extends ConsumerStatefulWidget {
  const ResetDataScreen({super.key});

  @override
  ConsumerState<ResetDataScreen> createState() => _ResetDataScreenState();
}

class _ResetDataScreenState extends ConsumerState<ResetDataScreen> {
  final _confirmation = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _erase() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(appResetRepositoryProvider).erase(_confirmation.text);
      if (!mounted) return;
      ref.read(sessionProvider.notifier).logout();
      context.go('/reset-complete');
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is AppResetException
              ? error.message
              : 'Could not erase local data. Try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PosStyle.inset),
          children: [
            const Text('Erase all local data?', style: PosStyle.greeting),
            const SizedBox(height: PosStyle.gap),
            const PosSurface(
              child: Text(
                'This permanently deletes products, sales, users, settings, and the saved recovery code from this device. You will start over with a default admin account and must choose a new PIN. Restoring a backup afterwards brings back the PINs saved in that backup.',
                style: PosStyle.body,
              ),
            ),
            const SizedBox(height: PosStyle.gap),
            const Text('Type RESET to confirm.', style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            TextField(
              controller: _confirmation,
              enabled: !_busy,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Confirmation'),
            ),
            if (_error != null) ...[
              const SizedBox(height: PosStyle.gap),
              Text(_error!, style: PosStyle.errorText),
            ],
            const SizedBox(height: PosStyle.roomy),
            FilledButton.icon(
              onPressed: _busy || _confirmation.text.trim() != 'RESET'
                  ? null
                  : _erase,
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(_busy ? 'Erasing…' : 'Erase all data'),
            ),
            TextButton(
              onPressed: _busy ? null : () => context.pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class ResetCompleteScreen extends ConsumerWidget {
  const ResetCompleteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final resetAt = ref.watch(resetCompletedAtProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(PosStyle.inset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 56,
                color: PosStyle.success,
              ),
              const SizedBox(height: PosStyle.gap),
              const Text('Data erased', style: PosStyle.greeting),
              const SizedBox(height: PosStyle.small),
              resetAt.when(
                loading: () => const PosSkeleton(),
                error: (_, _) => const Text('Reset completed.'),
                data: (time) => Text(
                  time == null
                      ? 'Reset completed.'
                      : 'Reset completed on ${MaterialLocalizations.of(context).formatFullDate(time)} at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(time))}.',
                  style: PosStyle.body,
                ),
              ),
              const SizedBox(height: PosStyle.gap),
              const Text(
                'Sign in as Admin with the default temporary PIN 1234, then choose a new PIN immediately.',
                style: PosStyle.body,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => context.go('/login'),
                child: const Text('Continue to login'),
              ),
              const SizedBox(height: PosStyle.small),
              OutlinedButton.icon(
                onPressed: () => context.go('/login'),
                icon: const Icon(Icons.backup_outlined),
                label: const Text('Sign in to restore from backup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
