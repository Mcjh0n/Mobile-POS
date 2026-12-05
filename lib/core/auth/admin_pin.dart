import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../l10n/generated/app_localizations_en.dart';
import '../../l10n/generated/app_localizations.dart';

import '../db/app_database.dart';
import '../db/audit_log.dart';
import 'lockout.dart';
import 'pin_hash.dart';

final _english = AppLocalizationsEn();

const adminApprovalScope = 'admin_prompt';

class PinCheckResult {
  const PinCheckResult({
    required this.accepted,
    this.message,
    this.approverId,
    this.lockout = Duration.zero,
  });

  final bool accepted;
  final int? approverId;
  final String? message;
  final Duration lockout;
}

Future<PinCheckResult> verifyAdminPin(
  AppDatabase db,
  String pin, {
  TrustedClock? clock,
  AppLocalizations? text,
}) async {
  final copy = text ?? _english;
  if (!PinHash.isValid(pin)) {
    return PinCheckResult(accepted: false, message: copy.pinEnterFour);
  }
  const scope = adminApprovalScope;
  final lockouts = LockoutManager(db, clock ?? PlatformTrustedClock());
  final status = await lockouts.status(scope, 0);
  if (status.isLocked) return _lockedResult(status, copy);
  final admins = await db
      .customSelect(
        "SELECT id, name, pin_hash FROM users WHERE role = 'admin' AND active = 1 AND must_change_pin = 0",
      )
      .get();
  for (final admin in admins) {
    final matches = await compute(_matches, (
      pin,
      admin.read<String>('pin_hash'),
    ));
    if (!matches) continue;
    await lockouts.succeeded(scope, 0);
    await writeAuditLog(
      db,
      actorId: admin.read<int>('id'),
      actorName: admin.read<String>('name'),
      action: 'admin_pin_approved',
      target: 'Protected action',
    );
    return PinCheckResult(accepted: true, approverId: admin.read<int>('id'));
  }
  final failed = await lockouts.failed(scope, 0);
  await writeAuditLog(
    db,
    action: 'admin_pin_failed',
    target: 'Protected action',
  );
  if (failed.isLocked) {
    await writeAuditLog(
      db,
      action: 'lockout',
      target: 'Admin approval PIN',
      details: 'Prompt locked for ${failed.secondsRemaining} seconds',
    );
    return _lockedResult(failed, copy);
  }
  return PinCheckResult(accepted: false, message: copy.pinIncorrectAdmin);
}

Future<PinCheckResult> verifyAdminAccountPin(
  AppDatabase db,
  int adminId,
  String pin, {
  TrustedClock? clock,
}) async {
  if (!PinHash.isValid(pin)) {
    return PinCheckResult(accepted: false, message: _english.pinEnterFour);
  }
  final lockouts = LockoutManager(db, clock ?? PlatformTrustedClock());
  final status = await lockouts.status('admin_confirm', adminId);
  if (status.isLocked) return _lockedResult(status);
  final row = await db
      .customSelect(
        "SELECT name, pin_hash FROM users WHERE id = ? AND role = 'admin' AND active = 1 AND must_change_pin = 0",
        variables: [Variable(adminId)],
      )
      .getSingleOrNull();
  final matches =
      row != null &&
      await compute(_matches, (pin, row.read<String>('pin_hash')));
  if (matches) {
    await lockouts.succeeded('admin_confirm', adminId);
    return const PinCheckResult(accepted: true);
  }
  final failed = await lockouts.failed('admin_confirm', adminId);
  await writeAuditLog(
    db,
    actorId: adminId,
    actorName: row?.read<String>('name') ?? 'Admin',
    action: 'admin_pin_failed',
    target: 'Account confirmation',
  );
  if (failed.isLocked) {
    await writeAuditLog(
      db,
      actorId: adminId,
      actorName: row?.read<String>('name') ?? 'Admin',
      action: 'lockout',
      target: 'Account confirmation',
      details: 'PIN locked for ${failed.secondsRemaining} seconds',
    );
    return _lockedResult(failed);
  }
  return PinCheckResult(accepted: false, message: _english.pinIncorrect);
}

Future<PinCheckResult> verifyAccountPin(
  AppDatabase db,
  int userId,
  String pin, {
  TrustedClock? clock,
}) async {
  if (!PinHash.isValid(pin)) {
    return PinCheckResult(accepted: false, message: _english.pinEnterFour);
  }
  final lockouts = LockoutManager(db, clock ?? PlatformTrustedClock());
  final status = await lockouts.status('account_confirm', userId);
  if (status.isLocked) return _lockedResult(status);
  final row = await db
      .customSelect(
        'SELECT name, pin_hash FROM users WHERE id = ? AND active = 1',
        variables: [Variable(userId)],
      )
      .getSingleOrNull();
  final matches =
      row != null &&
      await compute(_matches, (pin, row.read<String>('pin_hash')));
  if (matches) {
    await lockouts.succeeded('account_confirm', userId);
    return const PinCheckResult(accepted: true);
  }
  final failed = await lockouts.failed('account_confirm', userId);
  await writeAuditLog(
    db,
    actorId: userId,
    actorName: row?.read<String>('name') ?? 'Account',
    action: 'pin_confirmation_failed',
    target: 'Account confirmation',
  );
  if (failed.isLocked) {
    await writeAuditLog(
      db,
      actorId: userId,
      actorName: row?.read<String>('name') ?? 'Account',
      action: 'lockout',
      target: 'Account confirmation',
      details: 'PIN locked for ${failed.secondsRemaining} seconds',
    );
    return _lockedResult(failed);
  }
  return PinCheckResult(accepted: false, message: _english.pinIncorrect);
}

PinCheckResult _lockedResult(
  LockoutStatus status, [
  AppLocalizations? text,
]) => PinCheckResult(
  accepted: false,
  lockout: status.remaining,
  message: (text ?? _english).pinLockout(
    '${status.secondsRemaining ~/ 60}:${(status.secondsRemaining % 60).toString().padLeft(2, '0')}',
  ),
);

bool _matches((String, String) input) => PinHash.matches(input.$1, input.$2);
