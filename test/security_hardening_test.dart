import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/lockout.dart';
import 'package:pos_mobile/core/auth/pin_hash.dart';
import 'package:pos_mobile/core/auth/recovery_code.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/database_provider.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/data/app_reset_repository.dart';
import 'package:pos_mobile/features/auth/data/recovery_repository.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/backup/data/backup_repository.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('new PIN hashes are salted, slow, and reject weak PINs', () {
    final first = PinHash.create('5392');
    final second = PinHash.create('5392');
    expect(first, isNot(second));
    expect(PinHash.matches('5392', first), isTrue);
    expect(PinHash.matches('5393', first), isFalse);
    expect(PinHash.needsUpgrade(first), isFalse);
    for (final weak in ['0000', '1234', '111111', '9876', '1212']) {
      expect(PinHash.isWeak(weak), isTrue, reason: weak);
    }
    expect(PinHash.isValid('2468'), isTrue);
    expect(PinHash.isValid('1234567'), isFalse);
  });

  test('legacy PIN is rehashed after a successful login', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final legacy = _legacyHash('2468');
    await db.customStatement(
      'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
      [legacy],
    );
    final clock = _FakeClock();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        trustedClockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(container.dispose);
    final result = await container
        .read(sessionProvider.notifier)
        .login(1, '2468');
    expect(result.accepted, isTrue);
    final row = await db
        .customSelect('SELECT pin_hash FROM users WHERE id = 1')
        .getSingle();
    final upgraded = row.read<String>('pin_hash');
    expect(PinHash.isLegacyFormat(upgraded), isFalse);
    expect(PinHash.matches('2468', upgraded), isTrue);
  });

  test(
    'lockout survives repository restart and ignores wall clock changes',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'pos-lockout-test',
      );
      addTearDown(() => directory.delete(recursive: true));
      var db = AppDatabase(
        NativeDatabase(File('${directory.path}/pos.sqlite')),
      );
      final clock = _FakeClock();
      var manager = LockoutManager(db, clock);
      for (var attempt = 0; attempt < 4; attempt++) {
        expect((await manager.failed('login', 1)).isLocked, isFalse);
      }
      final locked = await manager.failed('login', 1);
      expect(locked.secondsRemaining, 30);
      await db.close();

      db = AppDatabase(NativeDatabase(File('${directory.path}/pos.sqlite')));
      manager = LockoutManager(db, clock);
      addTearDown(db.close);
      clock.wallMillis += const Duration(days: 3).inMilliseconds;
      final persisted = await manager.status('login', 1);
      expect(persisted.secondsRemaining, 30);
      clock.elapsedMillis += const Duration(seconds: 5).inMilliseconds;
      expect((await manager.status('login', 1)).secondsRemaining, 25);
    },
  );

  test('lockout delay doubles after each completed lock', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final clock = _FakeClock();
    final manager = LockoutManager(db, clock);
    for (var attempt = 0; attempt < 5; attempt++) {
      await manager.failed('login', 1);
    }
    expect((await manager.status('login', 1)).secondsRemaining, 30);
    clock.elapsedMillis += const Duration(seconds: 30).inMilliseconds;
    for (var attempt = 0; attempt < 5; attempt++) {
      await manager.failed('login', 1);
    }
    expect((await manager.status('login', 1)).secondsRemaining, 60);
  });

  test(
    'admin can reset another account with own PIN, but not their own',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      await db.customStatement(
        "INSERT INTO users (name, role, pin_hash, must_change_pin) VALUES ('Cashier', 'cashier', ?, 0)",
        [PinHash.create('4682')],
      );
      const admin = Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      final repository = SettingsRepository(db, () => admin, () {});
      final temporary = await repository.resetPin(2, '2468');
      final row = await db
          .customSelect(
            'SELECT pin_hash, must_change_pin, pin_expires_at FROM users WHERE id = 2',
          )
          .getSingle();
      expect(temporary.length, 6);
      expect(PinHash.matches(temporary, row.read<String>('pin_hash')), isTrue);
      expect(row.read<int>('must_change_pin'), 1);
      expect(row.readNullable<String>('pin_expires_at'), isNotNull);
      final clock = _FakeClock();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          trustedClockProvider.overrideWithValue(clock),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(sessionProvider.notifier);
      final signedIn = await controller.login(2, temporary);
      expect(signedIn.accepted, isTrue);
      expect(container.read(sessionProvider)?.mustChangePin, isTrue);
      expect((await controller.changeInitialPin('8462')).success, isTrue);
      controller.autoLock();
      expect(container.read(sessionProvider), isNull);
      expect(controller.pendingUserId, 2);
      final reusedTemporaryPin = await controller.login(2, temporary);
      expect(reusedTemporaryPin.accepted, isFalse);

      final expiredPin = await repository.resetPin(2, '2468');
      await db.customStatement(
        'UPDATE users SET pin_expires_at = ? WHERE id = 2',
        [DateTime.utc(2000).toIso8601String()],
      );
      final expired = await controller.login(2, expiredPin);
      expect(expired.accepted, isFalse);
      expect(expired.message, contains('expired'));
      await expectLater(
        repository.resetPin(1, '2468'),
        throwsA(isA<SettingsException>()),
      );
      final audits = await db
          .customSelect(
            "SELECT action FROM audit_logs WHERE action = 'pin_reset'",
          )
          .get();
      expect(audits, hasLength(2));
    },
  );

  test(
    'second admin can reset first admin and cannot remove own account',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      await db.customStatement(
        "INSERT INTO users (name, role, pin_hash, must_change_pin) "
        "VALUES ('Backup Admin', 'admin', ?, 0)",
        [PinHash.create('5392')],
      );
      const secondAdmin = Session(
        user: LoginUser(2, 'Backup Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      final repository = SettingsRepository(db, () => secondAdmin, () {});
      final temporary = await repository.resetPin(1, '5392');
      final firstAdmin = await db
          .customSelect(
            'SELECT pin_hash, must_change_pin, pin_reset_by FROM users WHERE id = 1',
          )
          .getSingle();
      expect(
        PinHash.matches(temporary, firstAdmin.read<String>('pin_hash')),
        isTrue,
      );
      expect(firstAdmin.read<int>('must_change_pin'), 1);
      expect(firstAdmin.read<String>('pin_reset_by'), 'Backup Admin');
      await expectLater(
        repository.resetPin(2, '5392'),
        throwsA(isA<SettingsException>()),
      );
      await expectLater(
        repository.deactivateUser(2),
        throwsA(isA<SettingsException>()),
      );
      final activeAdmins = await db
          .customSelect(
            "SELECT COUNT(*) AS count FROM users WHERE role = 'admin' AND active = 1",
          )
          .getSingle();
      expect(activeAdmins.read<int>('count'), 2);
    },
  );

  test(
    'recovery code is stored only as a hash and rotates after use',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      const admin = Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      final clock = _FakeClock();
      final repository = RecoveryRepository(db, () => admin, clock);
      final code = await repository.issueForCurrentAdmin('2468');
      final saved = await db
          .customSelect(
            'SELECT recovery_hash, recovery_saved FROM users WHERE id = 1',
          )
          .getSingle();
      final storedHash = saved.read<String>('recovery_hash');
      expect(storedHash, isNot(code));
      expect(
        PinHash.matchesSecret(RecoveryCode.normalize(code), storedHash),
        isTrue,
      );
      expect(saved.read<int>('recovery_saved'), 0);

      final recovered = await repository.recoverAdmin(
        userId: 1,
        code: code,
        newPin: '5392',
      );
      expect(recovered.success, isTrue);
      final newCode = recovered.recoveryCode!;
      final rotated = await db
          .customSelect(
            'SELECT recovery_hash, pin_hash FROM users WHERE id = 1',
          )
          .getSingle();
      expect(
        PinHash.matchesSecret(
          RecoveryCode.normalize(code),
          rotated.read<String>('recovery_hash'),
        ),
        isFalse,
      );
      expect(
        PinHash.matchesSecret(
          RecoveryCode.normalize(newCode),
          rotated.read<String>('recovery_hash'),
        ),
        isTrue,
      );
      expect(PinHash.matches('5392', rotated.read<String>('pin_hash')), isTrue);
      final oldCodeResult = await repository.recoverAdmin(
        userId: 1,
        code: code,
        newPin: '8462',
      );
      expect(oldCodeResult.success, isFalse);
    },
  );

  test(
    'recovery code failures use persistent lockout and audit attempts',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      const admin = Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      final clock = _FakeClock();
      final repository = RecoveryRepository(db, () => admin, clock);
      await repository.issueForCurrentAdmin('2468');
      for (var attempt = 0; attempt < 5; attempt++) {
        await repository.recoverAdmin(
          userId: 1,
          code: 'BAD-CODE',
          newPin: '5392',
        );
      }
      final locked = await repository.recoverAdmin(
        userId: 1,
        code: 'BAD-CODE',
        newPin: '5392',
      );
      expect(locked.message, contains('0:30'));
      final attempts = await db
          .customSelect(
            "SELECT COUNT(*) AS count FROM audit_logs WHERE action = 'recovery_failed'",
          )
          .getSingle();
      expect(attempts.read<int>('count'), 5);
    },
  );

  test(
    'app data reset requires exact confirmation and restarts onboarding',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        "INSERT INTO products (name, barcode, category, category_id, stock, "
        "low_stock_level, price, cost) VALUES ('Tire', 'RESET-TEST-01', "
        "'Tires and Wheels', (SELECT id FROM categories "
        "WHERE name = 'Tires and Wheels'), 8, 5, 10000, 7000)",
      );
      var storageCleared = false;
      DateTime? savedAt;
      final repository = AppResetRepository(
        db,
        clearSecureStorage: () async => storageCleared = true,
        saveCompletionTime: (time) async => savedAt = time,
      );
      await expectLater(
        repository.erase('reset'),
        throwsA(isA<AppResetException>()),
      );
      final completedAt = await repository.erase('RESET');
      expect(storageCleared, isTrue);
      expect(savedAt, completedAt);
      final products = await db
          .customSelect('SELECT COUNT(*) AS count FROM products')
          .getSingle();
      expect(products.read<int>('count'), 0);
      final onboardingAdmin = await db
          .customSelect(
            'SELECT pin_hash, must_change_pin, role FROM users WHERE id = 1',
          )
          .getSingle();
      expect(onboardingAdmin.read<String>('role'), 'admin');
      expect(onboardingAdmin.read<int>('must_change_pin'), 1);
      expect(
        PinHash.matches('1234', onboardingAdmin.read<String>('pin_hash')),
        isTrue,
      );
    },
  );

  test(
    'encrypted backup requires the password and rejects tampering',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'pos-encrypted-backup',
      );
      addTearDown(() => directory.delete(recursive: true));
      final db = AppDatabase(
        NativeDatabase(File('${directory.path}/live.sqlite')),
      );
      addTearDown(db.close);
      await db.customStatement(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0 WHERE id = 1',
        [PinHash.create('2468')],
      );
      const admin = Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      final repository = BackupRepository(
        db,
        () => admin,
        temporaryDirectory: () async => directory,
      );
      final encrypted = await repository.createBackup(
        password: 'a-long-backup-password',
      );
      expect(isEncryptedPosBackup(encrypted), isTrue);
      await expectLater(
        repository.restore(encrypted, '2468', password: 'wrong-password'),
        throwsA(isA<BackupException>()),
      );
      final damaged = Uint8List.fromList(encrypted)
        ..[encrypted.length - 1] ^= 1;
      await expectLater(
        repository.restore(damaged, '2468', password: 'a-long-backup-password'),
        throwsA(isA<BackupException>()),
      );
      await repository.restore(
        encrypted,
        '2468',
        password: 'a-long-backup-password',
      );
    },
  );
}

class _FakeClock implements TrustedClock {
  int wallMillis = DateTime.utc(2026).millisecondsSinceEpoch;
  int elapsedMillis = 1000;
  String bootId = 'test-boot';

  @override
  Future<TrustedInstant> read() async => TrustedInstant(
    wallMillis: wallMillis,
    elapsedMillis: elapsedMillis,
    bootId: bootId,
  );
}

String _legacyHash(String pin) {
  final salt = List<int>.filled(16, 7);
  final hmac = Hmac(sha256, pin.codeUnits);
  var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final result = block.toList();
  for (var round = 1; round < 100000; round++) {
    block = hmac.convert(block).bytes;
    for (var index = 0; index < result.length; index++) {
      result[index] ^= block[index];
    }
  }
  return '${base64Encode(salt)}:${base64Encode(result)}';
}
