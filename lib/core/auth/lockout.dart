import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart';

import '../db/app_database.dart';

final trustedClockProvider = Provider<TrustedClock>(
  (ref) => PlatformTrustedClock(),
);

class TrustedInstant {
  const TrustedInstant({
    required this.wallMillis,
    required this.elapsedMillis,
    required this.bootId,
  });

  final int wallMillis;
  final int elapsedMillis;
  final String bootId;
}

abstract interface class TrustedClock {
  Future<TrustedInstant> read();
}

class PlatformTrustedClock implements TrustedClock {
  static const _channel = MethodChannel('pos_mobile/printer');
  static final Stopwatch _fallback = Stopwatch()..start();

  @override
  Future<TrustedInstant> read() async {
    try {
      final result = await _channel.invokeMapMethod<String, Object?>(
        'trustedClock',
      );
      if (result != null &&
          result['elapsedMillis'] is int &&
          result['bootId'] is String) {
        return TrustedInstant(
          wallMillis: DateTime.now().millisecondsSinceEpoch,
          elapsedMillis: result['elapsedMillis']! as int,
          bootId: result['bootId']! as String,
        );
      }
    } on PlatformException {
      // Non-Android targets use a process monotonic clock for development.
    } on MissingPluginException {
      // Flutter tests inject a clock; this fallback keeps other platforms usable.
    }
    return TrustedInstant(
      wallMillis: DateTime.now().millisecondsSinceEpoch,
      elapsedMillis: _fallback.elapsedMilliseconds,
      bootId: 'process',
    );
  }
}

class LockoutStatus {
  const LockoutStatus({
    this.remaining = Duration.zero,
    this.failedAttempts = 0,
    this.lockLevel = 0,
  });

  final Duration remaining;
  final int failedAttempts;
  final int lockLevel;

  bool get isLocked => remaining > Duration.zero;
  int get secondsRemaining => (remaining.inMilliseconds + 999) ~/ 1000;
}

class LockoutManager {
  static const _maximumLockMillis = 300000;

  const LockoutManager(this._db, this._clock);

  final AppDatabase _db;
  final TrustedClock _clock;

  Future<LockoutStatus> status(
    String scope,
    int subjectId, {
    bool persistClockNormalization = true,
  }) async {
    final row = await _db
        .customSelect(
          'SELECT failed_attempts, lock_level, lock_until_wall_ms, '
          'lock_until_elapsed_ms, lock_duration_ms, boot_id '
          'FROM auth_lockouts WHERE scope = ? AND subject_id = ?',
          variables: [Variable(scope), Variable(subjectId)],
        )
        .getSingleOrNull();
    if (row == null) return const LockoutStatus();
    final level = row.read<int>('lock_level');
    final failed = row.read<int>('failed_attempts');
    final duration = row.read<int>('lock_duration_ms');
    final untilElapsed = row.read<int>('lock_until_elapsed_ms');
    if (untilElapsed == 0) {
      return LockoutStatus(failedAttempts: failed, lockLevel: level);
    }
    final now = await _clock.read();
    final storedBoot = row.read<String>('boot_id');
    if (storedBoot != now.bootId) {
      // Rebooting re-anchors the remaining penalty to monotonic uptime. A wall
      // clock change can never shorten a lockout; the safe choice after reboot
      // is to require the full current delay again.
      final waitMs = duration.clamp(0, _maximumLockMillis).toInt();
      if (persistClockNormalization) {
        final anchored = _until(now, waitMs);
        await _save(
          scope,
          subjectId,
          failed: 0,
          level: level,
          untilWall: anchored.wall,
          untilElapsed: anchored.elapsed,
          duration: waitMs,
          bootId: now.bootId,
        );
      }
      return LockoutStatus(
        remaining: Duration(milliseconds: waitMs),
        failedAttempts: failed,
        lockLevel: level,
      );
    }
    final rawRemaining = (untilElapsed - now.elapsedMillis).clamp(0, duration);
    final remaining = rawRemaining.clamp(0, _maximumLockMillis);
    if (persistClockNormalization && duration > _maximumLockMillis) {
      final nowLimited = now.elapsedMillis + remaining;
      await _save(
        scope,
        subjectId,
        failed: failed,
        level: level,
        untilWall: now.wallMillis + remaining,
        untilElapsed: nowLimited,
        duration: _maximumLockMillis,
        bootId: now.bootId,
      );
    }
    return LockoutStatus(
      remaining: Duration(milliseconds: remaining),
      failedAttempts: failed,
      lockLevel: level,
    );
  }

  Future<LockoutStatus> failed(String scope, int subjectId) async {
    final current = await status(scope, subjectId);
    if (current.isLocked) return current;
    final failed = current.failedAttempts + 1;
    if (failed < 5) {
      await _save(scope, subjectId, failed: failed, level: current.lockLevel);
      return LockoutStatus(
        failedAttempts: failed,
        lockLevel: current.lockLevel,
      );
    }
    final level = (current.lockLevel + 1).clamp(1, 5);
    final seconds = (30 * (1 << (level - 1))).clamp(30, 300).toInt();
    final durationMs = seconds * 1000;
    final now = await _clock.read();
    final until = _until(now, durationMs);
    await _save(
      scope,
      subjectId,
      failed: 0,
      level: level,
      untilWall: until.wall,
      untilElapsed: until.elapsed,
      duration: durationMs,
      bootId: now.bootId,
    );
    return LockoutStatus(
      remaining: Duration(milliseconds: durationMs),
      lockLevel: level,
    );
  }

  Future<void> succeeded(String scope, int subjectId) =>
      _save(scope, subjectId, failed: 0, level: 0);

  ({int wall, int elapsed}) _until(TrustedInstant now, int durationMs) => (
    wall: now.wallMillis + durationMs,
    elapsed: now.elapsedMillis + durationMs,
  );

  Future<void> _save(
    String scope,
    int subjectId, {
    required int failed,
    required int level,
    int untilWall = 0,
    int untilElapsed = 0,
    int duration = 0,
    String bootId = '',
  }) => _db.customStatement(
    'INSERT INTO auth_lockouts (scope, subject_id, failed_attempts, lock_level, '
    'lock_until_wall_ms, lock_until_elapsed_ms, lock_duration_ms, boot_id) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(scope, subject_id) DO UPDATE SET '
    'failed_attempts = excluded.failed_attempts, lock_level = excluded.lock_level, '
    'lock_until_wall_ms = excluded.lock_until_wall_ms, '
    'lock_until_elapsed_ms = excluded.lock_until_elapsed_ms, '
    'lock_duration_ms = excluded.lock_duration_ms, boot_id = excluded.boot_id',
    [
      scope,
      subjectId,
      failed,
      level,
      untilWall,
      untilElapsed,
      duration,
      bootId,
    ],
  );
}
