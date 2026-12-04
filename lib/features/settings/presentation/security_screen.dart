import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../../auth/data/recovery_repository.dart';
import '../data/settings_repository.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  bool _busy = false;

  Future<void> _generateRecoveryCode() async {
    final pin = await requestAdminPin(
      context,
      title: 'Confirm recovery code change',
      description: 'Enter your current admin PIN. The previous recovery code will stop working.',
    );
    if (pin == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final code = await ref
          .read(recoveryRepositoryProvider)
          .issueForCurrentAdmin(pin);
      if (!mounted) return;
      final recoveryStatus = ref.read(recoveryStatusProvider).asData?.value;
      ref
          .read(sessionProvider.notifier)
          .setRecoveryCode(
            code,
            canRemind:
                recoveryStatus != null &&
                !recoveryStatus.saved &&
                !recoveryStatus.reminderUsed,
          );
      context.go('/recovery-code');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is SettingsException
                  ? error.message
                  : 'Could not generate a recovery code.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAutoLock(int value) async {
    setState(() => _busy = true);
    try {
      await ref.read(settingsRepositoryProvider).saveAutoLockMinutes(value);
      ref.invalidate(autoLockMinutesProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is SettingsException
                  ? error.message
                  : 'Could not save security settings.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final lockMinutes = ref.watch(autoLockMinutesProvider);
    final recovery = ref.watch(recoveryStatusProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PosStyle.inset),
          children: [
            const Text('Security', style: PosStyle.greeting),
            const SizedBox(height: PosStyle.gap),
            const Text('Auto-lock', style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            const Text(
              'Lock after the selected time with no touches in the app. Switching apps for under two minutes keeps this screen and cart open.',
              style: PosStyle.body,
            ),
            const SizedBox(height: PosStyle.small),
            const Text('Lock after idle', style: PosStyle.cardTitle),
            const SizedBox(height: PosStyle.small),
            lockMinutes.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => PosState(
                'Could not load auto-lock setting.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(autoLockMinutesProvider),
              ),
              data: (value) => DropdownButtonFormField<int>(
                initialValue: value,
                decoration: const InputDecoration(),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Off')),
                  DropdownMenuItem(value: 5, child: Text('5 minutes')),
                  DropdownMenuItem(value: 15, child: Text('15 minutes')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes')),
                ],
                onChanged: _busy
                    ? null
                    : (next) {
                        if (next != null) _saveAutoLock(next);
                      },
              ),
            ),
            const SizedBox(height: PosStyle.roomy),
            const Text('Admin recovery', style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            recovery.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => PosState(
                'Could not check recovery-code status.',
                Icons.error_outline,
                onRetry: () => ref.invalidate(recoveryStatusProvider),
              ),
              data: (status) => AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      status.saved ? 'Recovery code saved' : 'Save a recovery code so you can regain admin access.',
                      style: PosStyle.cardTitle,
                    ),
                    const SizedBox(height: PosStyle.gap),
                    FilledButton.icon(
                      onPressed: _busy ? null : _generateRecoveryCode,
                      icon: const Icon(Icons.key_outlined),
                      label: Text('Generate new code'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: PosStyle.roomy),
            const SizedBox(height: PosStyle.gap),
            OutlinedButton(
              onPressed: () => context.push('/settings/audit-log'),
              child: const Text('Open audit log'),
            ),
          ],
        ),
      ),
    );
  }
}
