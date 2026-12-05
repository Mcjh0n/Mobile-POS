import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/lockout.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/auth/recovery_code.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../domain/session.dart';
import '../../../l10n/generated/app_localizations_en.dart';

final _english = AppLocalizationsEn();

final loginUsersProvider = FutureProvider.autoDispose<List<LoginUser>>((
  ref,
) async {
  ref.watch(sessionProvider);
  final database = ref.watch(databaseProvider);
  final rows = await database
      .customSelect(
        'SELECT id, name, role FROM users WHERE active = 1 ORDER BY name, id',
      )
      .get();
  return [
    for (final row in rows)
      LoginUser(
        row.read<int>('id'),
        row.read<String>('name'),
        displayRole: UserRole.values.byName(row.read<String>('role')),
      ),
  ];
});

final shopNameProvider = FutureProvider<String>((ref) async {
  final database = ref.watch(databaseProvider);
  final row = await database
      .customSelect('SELECT shop_name FROM settings WHERE id = 1')
      .getSingle();
  return row.read<String>('shop_name');
});

final sessionProvider = NotifierProvider<SessionController, Session?>(
  SessionController.new,
);

class LoginAttemptResult {
  const LoginAttemptResult({
    this.accepted = false,
    this.message,
    this.lockout = Duration.zero,
  });

  final bool accepted;
  final String? message;
  final Duration lockout;

  bool get isLocked => lockout > Duration.zero;
}

class PinChangeResult {
  const PinChangeResult({this.success = false, this.recoveryCode});

  final bool success;
  final String? recoveryCode;
}

class SessionController extends Notifier<Session?> {
  bool _busy = false;
  int? _pendingUserId;
  String? _pendingRecoveryCode;

  AppDatabase get _database => ref.read(databaseProvider);
  LockoutManager get _lockouts =>
      LockoutManager(_database, ref.read(trustedClockProvider));

  int? get pendingUserId => _pendingUserId;
  String? get pendingRecoveryCode => _pendingRecoveryCode;

  @override
  Session? build() => null;

  Future<LoginAttemptResult> login(int userId, String pin) async {
    if (_busy || state != null || !PinHash.isValid(pin)) {
      return LoginAttemptResult(message: _english.pinEnterFour);
    }
    if (_pendingUserId case final pending? when pending != userId) {
      return LoginAttemptResult(message: _english.loginUnlockCurrentUser);
    }
    _busy = true;
    try {
      final user = await _database
          .customSelect(
            'SELECT id, name, role, pin_hash, must_change_pin, pin_expires_at, '
            'pin_reset_by, pin_reset_at FROM users WHERE id = ? AND active = 1',
            variables: [Variable(userId)],
          )
          .getSingleOrNull();
      if (user == null) {
        return LoginAttemptResult(message: _english.loginAccountUnavailable);
      }
      final name = user.read<String>('name');
      final lock = await _lockouts.status('login', userId);
      if (lock.isLocked) {
        return LoginAttemptResult(
          message: _countdownMessage(lock.secondsRemaining),
          lockout: lock.remaining,
        );
      }
      final expiryText = user.readNullable<String>('pin_expires_at');
      if (expiryText != null &&
          DateTime.tryParse(expiryText)?.isBefore(DateTime.now().toUtc()) ==
              true) {
        final result = await _lockouts.failed('login', userId);
        await writeAuditLog(
          _database,
          actorId: userId,
          actorName: name,
          action: 'login_failed',
          target: name,
          details: 'Temporary PIN expired',
        );
        if (result.isLocked) {
          await writeAuditLog(
            _database,
            actorId: userId,
            actorName: name,
            action: 'lockout',
            target: name,
            details: 'Login locked for ${result.secondsRemaining} seconds',
          );
        }
        return LoginAttemptResult(
          message: result.isLocked
              ? _countdownMessage(result.secondsRemaining)
              : _english.loginTemporaryPinExpired,
          lockout: result.remaining,
        );
      }
      final stored = user.read<String>('pin_hash');
      if (!await compute(_verify, (pin, stored))) {
        final result = await _lockouts.failed('login', userId);
        await writeAuditLog(
          _database,
          actorId: userId,
          actorName: name,
          action: 'login_failed',
          target: name,
        );
        if (result.isLocked) {
          await writeAuditLog(
            _database,
            actorId: userId,
            actorName: name,
            action: 'lockout',
            target: name,
            details: 'Login locked for ${result.secondsRemaining} seconds',
          );
        }
        return LoginAttemptResult(
          message: result.isLocked
              ? _countdownMessage(result.secondsRemaining)
              : _english.pinIncorrect,
          lockout: result.remaining,
        );
      }
      await _lockouts.succeeded('login', userId);
      if (PinHash.needsUpgrade(stored)) {
        final upgraded = await compute(PinHash.create, pin);
        await _database.customStatement(
          'UPDATE users SET pin_hash = ? WHERE id = ? AND pin_hash = ?',
          [upgraded, userId, stored],
        );
      }
      final role = UserRole.values.byName(user.read<String>('role'));
      final resetAt = user.readNullable<String>('pin_reset_at');
      state = Session(
        user: LoginUser(userId, name),
        role: role,
        mustChangePin: user.read<int>('must_change_pin') == 1,
        pinResetBy: user.readNullable<String>('pin_reset_by'),
        pinResetAt: resetAt == null ? null : DateTime.tryParse(resetAt),
      );
      _pendingUserId = null;
      await writeAuditLog(
        _database,
        actorId: userId,
        actorName: name,
        action: 'login_success',
        target: name,
      );
      return const LoginAttemptResult(accepted: true);
    } finally {
      _busy = false;
    }
  }

  Future<PinChangeResult> changeInitialPin(String pin) async {
    final session = state;
    if (_busy ||
        session == null ||
        !session.mustChangePin ||
        !PinHash.isFourDigitPin(pin) ||
        PinHash.isWeak(pin)) {
      return const PinChangeResult();
    }
    _busy = true;
    try {
      final row = await _database
          .customSelect(
            'SELECT recovery_hash FROM users WHERE id = ?',
            variables: [Variable(session.user.id)],
          )
          .getSingle();
      String? recoveryCode;
      if (session.role == UserRole.admin &&
          row.readNullable<String>('recovery_hash') == null) {
        recoveryCode = RecoveryCode.generate();
      }
      final hash = await compute(PinHash.create, pin);
      final updated = await _database.transaction(() async {
        if (!identical(state, session)) {
          throw StateError('The active session changed. Please try again.');
        }
        final count = await _database.customUpdate(
          'UPDATE users SET pin_hash = ?, must_change_pin = 0, '
          'pin_expires_at = NULL, pin_reset_by = NULL, pin_reset_at = NULL '
          'WHERE id = ? AND active = 1 AND must_change_pin = 1',
          variables: [Variable(hash), Variable(session.user.id)],
        );
        if (count != 1) return 0;
        await writeSessionAudit(
          _database,
          session,
          action: 'pin_changed',
          target: session.user.name,
        );
        return count;
      });
      if (updated != 1) return const PinChangeResult();
      _pendingRecoveryCode = recoveryCode;
      state = Session(
        user: session.user,
        role: session.role,
        mustChangePin: false,
        mustSaveRecovery: recoveryCode != null,
      );
      return PinChangeResult(success: true, recoveryCode: recoveryCode);
    } finally {
      _busy = false;
    }
  }

  Future<void> confirmRecoverySaved() async {
    final session = state;
    final code = _pendingRecoveryCode;
    if (session == null ||
        session.role != UserRole.admin ||
        !session.mustSaveRecovery ||
        code == null) {
      throw StateError('The recovery code is no longer available.');
    }
    final hash = await compute(
      PinHash.createSecret,
      RecoveryCode.normalize(code),
    );
    await _database.transaction(() async {
      if (!identical(state, session)) {
        throw StateError('The active session changed. Please retry.');
      }
      final count = await _database.customUpdate(
        'UPDATE users SET recovery_hash = ?, recovery_saved = 1 '
        'WHERE id = ? AND role = \'admin\' AND active = 1',
        variables: [Variable(hash), Variable(session.user.id)],
      );
      if (count != 1 || !identical(state, session)) {
        throw StateError('Could not save the recovery code. Please retry.');
      }
      await writeSessionAudit(
        _database,
        session,
        action: 'recovery_code_saved',
        target: session.user.name,
      );
      await writeSessionAudit(
        _database,
        session,
        action: 'recovery_code_generated',
        target: session.user.name,
      );
    });
    _pendingRecoveryCode = null;
    state = Session(
      user: session.user,
      role: session.role,
      mustChangePin: false,
    );
  }

  void setRecoveryCode(String code, {bool canRemind = false}) {
    _pendingRecoveryCode = code;
    final session = state;
    if (session != null) {
      state = Session(
        user: session.user,
        role: session.role,
        mustChangePin: false,
        mustSaveRecovery: true,
        canRemindRecovery: canRemind,
      );
    }
  }

  Future<void> remindRecoveryLater() async {
    final session = state;
    if (session == null ||
        session.role != UserRole.admin ||
        !session.mustSaveRecovery ||
        !session.canRemindRecovery) {
      throw StateError('A recovery reminder is not available.');
    }
    await _database.transaction(() async {
      if (!identical(state, session)) {
        throw StateError('The active session changed. Please retry.');
      }
      final count = await _database.customUpdate(
        'UPDATE users SET recovery_saved = 0, recovery_reminder_used = 1 '
        'WHERE id = ? AND role = \'admin\' AND active = 1 '
        'AND recovery_reminder_used = 0',
        variables: [Variable(session.user.id)],
      );
      if (count != 1) {
        throw StateError('The recovery reminder has already been used.');
      }
      await writeSessionAudit(
        _database,
        session,
        action: 'recovery_reminded_later',
        target: session.user.name,
      );
    });
    _pendingRecoveryCode = null;
    state = Session(
      user: session.user,
      role: session.role,
      mustChangePin: false,
    );
  }

  void completeRecovery({
    required int userId,
    required String name,
    required String recoveryCode,
  }) {
    _pendingRecoveryCode = recoveryCode;
    state = Session(
      user: LoginUser(userId, name),
      role: UserRole.admin,
      mustChangePin: false,
      mustSaveRecovery: true,
    );
  }

  void autoLock() {
    final session = state;
    if (session == null || session.mustSaveRecovery) return;
    _pendingUserId = session.user.id;
    state = null;
  }

  void logout() {
    _pendingRecoveryCode = null;
    state = null;
  }
}

String _countdownMessage(int seconds) => _english.pinLockout(
  '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
);

bool _verify((String, String) input) => PinHash.matches(input.$1, input.$2);
