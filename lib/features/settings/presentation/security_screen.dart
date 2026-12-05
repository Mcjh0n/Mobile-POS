import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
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
    final l10n = appText(context);
    final pin = await requestAdminPin(
      context,
      title: l10n.securityRecoveryConfirm,
      description: l10n.securityRecoveryConfirmDescription,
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
          SnackBar(content: Text(l10n.securityCouldNotGenerateCode)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAutoLock(int value) async {
    final l10n = appText(context);
    setState(() => _busy = true);
    try {
      await ref.read(settingsRepositoryProvider).saveAutoLockMinutes(value);
      ref.invalidate(autoLockMinutesProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.securityCouldNotSave)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final shop = localizedShopName(
      context,
      ref.watch(shopNameProvider).asData?.value ?? defaultShopName,
    );
    final lockMinutes = ref.watch(autoLockMinutesProvider);
    final recovery = ref.watch(recoveryStatusProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PosStyle.inset),
          children: [
            Text(l10n.securityTitle, style: PosStyle.greeting),
            const SizedBox(height: PosStyle.gap),
            Text(l10n.securityAutoLock, style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            Text(l10n.securityAutoLockDescription, style: PosStyle.body),
            const SizedBox(height: PosStyle.small),
            Text(l10n.securityLockAfterIdle, style: PosStyle.cardTitle),
            const SizedBox(height: PosStyle.small),
            lockMinutes.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => PosState(
                l10n.securityCouldNotLoadAutoLock,
                Icons.error_outline,
                onRetry: () => ref.invalidate(autoLockMinutesProvider),
              ),
              data: (value) => DropdownButtonFormField<int>(
                initialValue: value,
                decoration: const InputDecoration(),
                items: [
                  DropdownMenuItem(value: 0, child: Text(l10n.securityOff)),
                  DropdownMenuItem(
                    value: 5,
                    child: Text(l10n.securityMinutes(5)),
                  ),
                  DropdownMenuItem(
                    value: 15,
                    child: Text(l10n.securityMinutes(15)),
                  ),
                  DropdownMenuItem(
                    value: 30,
                    child: Text(l10n.securityMinutes(30)),
                  ),
                ],
                onChanged: _busy
                    ? null
                    : (next) {
                        if (next != null) _saveAutoLock(next);
                      },
              ),
            ),
            const SizedBox(height: PosStyle.roomy),
            Text(l10n.securityAdminRecovery, style: PosStyle.section),
            const SizedBox(height: PosStyle.small),
            recovery.when(
              loading: () => const PosSkeleton(),
              error: (_, _) => PosState(
                l10n.securityCouldNotCheckRecovery,
                Icons.error_outline,
                onRetry: () => ref.invalidate(recoveryStatusProvider),
              ),
              data: (status) => AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      status.saved
                          ? l10n.securityRecoverySaved
                          : l10n.securityRecoverySavePrompt,
                      style: PosStyle.cardTitle,
                    ),
                    const SizedBox(height: PosStyle.gap),
                    FilledButton.icon(
                      onPressed: _busy ? null : _generateRecoveryCode,
                      icon: const Icon(Icons.key_outlined),
                      label: Text(l10n.securityGenerateNewCode),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: PosStyle.roomy),
            const SizedBox(height: PosStyle.gap),
            OutlinedButton(
              onPressed: () => context.push('/settings/audit-log'),
              child: Text(l10n.securityOpenAuditLog),
            ),
          ],
        ),
      ),
    );
  }
}
