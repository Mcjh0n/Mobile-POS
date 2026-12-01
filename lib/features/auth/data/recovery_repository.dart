import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/admin_pin.dart';
import '../../../core/auth/lockout.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/auth/recovery_code.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/session.dart';
import 'authentication.dart';

final recoveryRepositoryProvider = Provider<RecoveryRepository>((ref) {
  return RecoveryRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    ref.read(trustedClockProvider),
  );
});

final recoveryStatusProvider = FutureProvider.autoDispose<RecoveryStatus>((
  ref,
) {
  ref.watch(sessionProvider);
  return ref.watch(recoveryRepositoryProvider).status();
});

class RecoveryStatus {
  const RecoveryStatus({required this.saved, required this.activeAdmins});
  final bool saved;
  final int activeAdmins;
}

class RecoveryResult {
  const RecoveryResult({
    this.success = false,
    this.name,
    this.recoveryCode,
    this.message,
  });
  final bool success;
  final String? name;
  final String? recoveryCode;
  final String? message;
}

class RecoveryRepository {
  const RecoveryRepository(this._db, this._session, this._clock);

  final AppDatabase _db;
  final Session? Function() _session;
  final TrustedClock _clock;

  Future<RecoveryStatus> status() async {
    final session = _session();
    if (session == null || !session.isAdmin) {
      throw const SettingsException(
        'Only an administrator can view recovery settings.',
      );
    }
    final row = await _db
        .customSelect(
          "SELECT COALESCE((SELECT recovery_saved FROM users WHERE id = ?), 0) AS saved, "
          "(SELECT COUNT(*) FROM users WHERE role = 'admin' AND active = 1) AS total",
          variables: [Variable(session.user.id)],
        )
        .getSingle();
    if (!identical(_session(), session)) {
      throw const SettingsException('Your session changed.');
    }
    return RecoveryStatus(
      saved: row.read<int>('saved') == 1,
      activeAdmins: row.read<int>('total'),
    );
  }

  Future<bool> isAdminUser(int userId) async {
    final row = await _db
        .customSelect(
          "SELECT 1 FROM users WHERE id = ? AND role = 'admin' AND active = 1",
          variables: [Variable(userId)],
        )
        .getSingleOrNull();
    return row != null;
  }

  Future<String> issueForCurrentAdmin(String adminPin) async {
    final session = _session();
    if (session == null || !session.isAdmin) {
      throw const SettingsException(
        'Only an administrator can change recovery codes.',
      );
    }
    final checked = await verifyAdminAccountPin(
      _db,
      session.user.id,
      adminPin,
      clock: _clock,
    );
    if (!checked.accepted) {
      throw SettingsException(checked.message ?? 'Incorrect admin PIN.');
    }
    final code = RecoveryCode.generate();
    final hash = await compute(
      PinHash.createSecret,
      RecoveryCode.normalize(code),
    );
    await _db.transaction(() async {
      if (!identical(_session(), session) || !session.isAdmin) {
        throw const SettingsException('Your session changed. Try again.');
      }
      final changed = await _db.customUpdate(
        'UPDATE users SET recovery_hash = ?, recovery_saved = 0 '
        'WHERE id = ? AND active = 1 AND role = \'admin\'',
        variables: [Variable(hash), Variable(session.user.id)],
      );
      if (changed != 1 || !identical(_session(), session)) {
        throw const SettingsException('Your session changed. Try again.');
      }
      await writeSessionAudit(
        _db,
        session,
        action: 'recovery_code_generated',
        target: session.user.name,
      );
    });
    return code;
  }

  Future<RecoveryResult> recoverAdmin({
    required int userId,
    required String code,
    required String newPin,
  }) async {
    if (!PinHash.isValid(newPin) || PinHash.isWeak(newPin)) {
      return const RecoveryResult(
        message: 'Choose a strong 4 to 6 digit PIN first.',
      );
    }
    final lockouts = LockoutManager(_db, _clock);
    final locked = await lockouts.status('recovery', userId);
    if (locked.isLocked) {
      return RecoveryResult(message: _lockMessage(locked.secondsRemaining));
    }
    final user = await _db
        .customSelect(
          "SELECT id, name, recovery_hash FROM users "
          "WHERE id = ? AND role = 'admin' AND active = 1",
          variables: [Variable(userId)],
        )
        .getSingleOrNull();
    final stored = user?.readNullable<String>('recovery_hash');
    final matched =
        user != null &&
        stored != null &&
        RecoveryCode.isValid(code) &&
        await compute(_matchesRecovery, (RecoveryCode.normalize(code), stored));
    if (!matched) {
      final failed = await lockouts.failed('recovery', userId);
      final name = user?.read<String>('name') ?? 'Admin account';
      await writeAuditLog(
        _db,
        actorId: userId,
        actorName: name,
        action: 'recovery_failed',
        target: name,
      );
      if (failed.isLocked) {
        await writeAuditLog(
          _db,
          actorId: userId,
          actorName: name,
          action: 'lockout',
          target: 'Recovery code',
          details: 'Recovery locked for ${failed.secondsRemaining} seconds',
        );
      }
      return RecoveryResult(
        message: failed.isLocked
            ? _lockMessage(failed.secondsRemaining)
            : 'Recovery code is not valid. Try again.',
        name: user?.read<String>('name'),
      );
    }
    final name = user.read<String>('name');
    final newRecoveryCode = RecoveryCode.generate();
    final recoveryHash = await compute(
      PinHash.createSecret,
      RecoveryCode.normalize(newRecoveryCode),
    );
    final pinHash = await compute(PinHash.create, newPin);
    await _db.transaction(() async {
      final changed = await _db.customUpdate(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0, pin_expires_at = NULL, '
        'recovery_hash = ?, recovery_saved = 0, pin_reset_by = NULL, pin_reset_at = NULL '
        'WHERE id = ? AND recovery_hash = ? AND active = 1 AND role = \'admin\'',
        variables: [
          Variable(pinHash),
          Variable(recoveryHash),
          Variable(userId),
          Variable(stored),
        ],
      );
      if (changed != 1) {
        throw const SettingsException(
          'The recovery code changed. Start again.',
        );
      }
      await lockouts.succeeded('recovery', userId);
      await writeAuditLog(
        _db,
        actorId: userId,
        actorName: name,
        action: 'recovery_code_used',
        target: name,
        details: 'Admin PIN reset; a new code was issued',
      );
      await writeAuditLog(
        _db,
        actorId: userId,
        actorName: name,
        action: 'recovery_code_generated',
        target: name,
      );
    });
    return RecoveryResult(
      success: true,
      name: name,
      recoveryCode: newRecoveryCode,
    );
  }
}

bool _matchesRecovery((String, String) input) =>
    PinHash.matchesSecret(input.$1, input.$2);

String _lockMessage(int seconds) =>
    'Try again in ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}.';
