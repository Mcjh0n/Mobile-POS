import 'dart:io';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../../core/auth/admin_pin.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';

final restartPosProvider = Provider<VoidCallback>(
  (ref) =>
      () => ref.read(sessionProvider.notifier).logout(),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => BackupRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
  ),
);

const _tables = [
  'users',
  'categories',
  'category_migration_log',
  'auth_lockouts',
  'audit_logs',
  'products',
  'settings',
  'sales',
  'sale_items',
  'stock_logs',
  'sale_reversals',
  'expense_categories',
  'expenses',
];
const _backupMagic = [0x4A, 0x52, 0x54, 0x42, 0x4B, 0x50]; // JRTBKP
const _backupFormatVersion = 1;
const _backupKdfIterations = 250000;
const _backupHeaderLength = 39;
const _backupTagLength = 16;

class BackupRepository {
  BackupRepository(
    this._db,
    this._session, {
    Future<Directory> Function()? temporaryDirectory,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final AppDatabase _db;
  final Session? Function() _session;
  final Future<Directory> Function() _temporaryDirectory;
  bool _busy = false;

  Session _admin() {
    final session = _session();
    if (session == null || !session.isAdmin) {
      throw const BackupException('Only an administrator can access backups.');
    }
    return session;
  }

  void _checkSession(Session session) {
    if (!identical(_admin(), session)) {
      throw const BackupException('Your session changed.');
    }
  }

  Future<T> _withFile<T>(Future<T> Function(File) action) async {
    if (_busy) {
      throw const BackupException('Another backup operation is running.');
    }
    _busy = true;
    Directory? directory;
    try {
      directory = await (await _temporaryDirectory()).createTemp('pos-backup-');
      return await action(File('${directory.path}/backup.sqlite'));
    } finally {
      _busy = false;
      try {
        await directory?.delete(recursive: true);
      } on FileSystemException {
        // The temporary directory can be cleared by the operating system.
      }
    }
  }

  Future<Uint8List> createBackup({String? password}) {
    final session = _admin();
    return _withFile((file) async {
      _checkSession(session);
      await writeSessionAudit(
        _db,
        session,
        action: 'backup_export',
        target: password == null ? 'Unencrypted backup' : 'Encrypted backup',
      );
      await _db.customStatement('VACUUM INTO ?', [file.path]);
      final bytes = Uint8List.fromList(await file.readAsBytes());
      _checkSession(session);
      if (password == null) return bytes;
      return await _encryptBackup(bytes, password);
    });
  }

  Future<void> restore(Uint8List bytes, String adminPin, {String? password}) {
    final session = _admin();
    return _withFile((file) async {
      final approval = await verifyAdminPin(_db, adminPin);
      if (!approval.accepted) {
        throw BackupException(approval.message ?? 'Incorrect admin PIN.');
      }
      _checkSession(session);
      final clearBackup = await _decodeBackup(bytes, password);
      await file.writeAsBytes(clearBackup, flush: true);
      final version = _db.schemaVersion;
      final sourceVersion = await compute(_validateBackup, (
        file.path,
        version,
      ));
      if (sourceVersion < version) {
        final staged = AppDatabase(NativeDatabase(file));
        try {
          await staged.customSelect('SELECT 1').getSingle();
        } finally {
          await staged.close();
        }
      }
      _checkSession(session);
      final safetyFile = File('${file.parent.path}/safety.sqlite');
      await _db.customStatement('VACUUM INTO ?', [safetyFile.path]);
      try {
        await _applyValidatedBackup(file, session);
      } catch (_) {
        await _applyValidatedBackup(safetyFile, session);
        rethrow;
      }
      await writeSessionAudit(
        _db,
        session,
        action: 'backup_restore',
        target: 'Restored local database',
      );
    });
  }

  Future<void> _applyValidatedBackup(File file, Session session) async {
    // ATTACH is scoped to this SQLite connection. All live writes below
    // explicitly address main and commit together.
    await _db.customStatement('ATTACH DATABASE ? AS backup_source', [
      file.path,
    ]);
    try {
      await _db.transaction(() async {
        _checkSession(session);
        for (final table in _tables.reversed) {
          await _db.customStatement('DELETE FROM main.$table');
        }
        for (final table in _tables) {
          Future<Set<String>> columns(String schema) async {
            final rows = await _db
                .customSelect('PRAGMA $schema.table_info($table)')
                .get();
            return rows.map((row) => row.read<String>('name')).toSet();
          }

          final destination = await columns('main');
          final source = await columns('backup_source');
          if (source.length != destination.length ||
              !source.containsAll(destination)) {
            throw const BackupException(
              'The backup columns do not match this app.',
            );
          }
          if (source.isEmpty && table == 'expense_categories') {
            const categories = [
              'Rent',
              'Electricity and Water',
              'Salary',
              'Transportation and Fuel',
              'Supplies',
              'Repairs',
              'Load and Internet',
              'Others',
            ];
            for (final (index, name) in categories.indexed) {
              await _db.customStatement(
                'INSERT INTO main.expense_categories(name,sort_order) VALUES (?,?)',
                [name, index],
              );
            }
            continue;
          }
          if (source.isEmpty && table == 'expenses') continue;
          final names = destination.map((name) => '"$name"').join(', ');
          await _db.customStatement(
            'INSERT INTO main.$table ($names) SELECT $names FROM backup_source.$table',
          );
        }
        _checkSession(session);
      });
    } finally {
      await _db.customStatement('DETACH DATABASE backup_source');
    }
  }
}

bool isEncryptedPosBackup(List<int> bytes) {
  if (bytes.length < _backupMagic.length) return false;
  for (var index = 0; index < _backupMagic.length; index++) {
    if (bytes[index] != _backupMagic[index]) return false;
  }
  return true;
}

Uint8List _randomBytes(int length) {
  final random = Random.secure();
  return Uint8List.fromList(List.generate(length, (_) => random.nextInt(256)));
}

Future<Uint8List> _encryptBackup(List<int> clear, String password) async {
  if (password.trim().length < 8) {
    throw const BackupException(
      'Backup passwords must be at least 8 characters.',
    );
  }
  final salt = _randomBytes(16);
  final nonce = _randomBytes(12);
  final kdfByteData = ByteData(4)
    ..setUint32(0, _backupKdfIterations, Endian.big);
  final kdfBytes = kdfByteData.buffer.asUint8List();
  final header = Uint8List.fromList([
    ..._backupMagic,
    _backupFormatVersion,
    ...kdfBytes,
    ...salt,
    ...nonce,
  ]);
  final kdf = Pbkdf2.hmacSha256(iterations: _backupKdfIterations, bits: 256);
  final key = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(password)),
    nonce: salt,
  );
  final encrypted = await AesGcm.with256bits().encrypt(
    clear,
    secretKey: key,
    nonce: nonce,
    aad: header,
  );
  return Uint8List.fromList([
    ...header,
    ...encrypted.cipherText,
    ...encrypted.mac.bytes,
  ]);
}

Future<Uint8List> _decodeBackup(List<int> bytes, String? password) async {
  if (!isEncryptedPosBackup(bytes)) return Uint8List.fromList(bytes);
  if (password == null || password.isEmpty) {
    throw const BackupException('This backup requires its password.');
  }
  if (bytes.length < _backupHeaderLength + _backupTagLength ||
      bytes[6] != _backupFormatVersion) {
    throw const BackupException('The encrypted backup header is not valid.');
  }
  final data = Uint8List.fromList(bytes);
  final iterations = ByteData.sublistView(data, 7, 11).getUint32(0, Endian.big);
  if (iterations < 100000 || iterations > 1000000) {
    throw const BackupException('The backup uses an unsupported key setting.');
  }
  final salt = data.sublist(11, 27);
  final nonce = data.sublist(27, 39);
  final header = data.sublist(0, _backupHeaderLength);
  final tag = data.sublist(data.length - _backupTagLength);
  final cipherText = data.sublist(
    _backupHeaderLength,
    data.length - _backupTagLength,
  );
  final kdf = Pbkdf2.hmacSha256(iterations: iterations, bits: 256);
  final key = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(password)),
    nonce: salt,
  );
  try {
    final clear = await AesGcm.with256bits().decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(tag)),
      secretKey: key,
      aad: header,
    );
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    throw const BackupException(
      'Backup password is incorrect or the file is damaged.',
    );
  }
}

int _validateBackup((String, int) input) {
  sqlite.Database? db;
  try {
    db = sqlite.sqlite3.open(input.$1, mode: sqlite.OpenMode.readOnly);
    db.execute('PRAGMA trusted_schema = OFF');
    final version =
        db.select('PRAGMA user_version').single['user_version'] as int;
    if (version < 1 || version > input.$2) {
      throw const BackupException(
        'This backup is from an unsupported POS version.',
      );
    }
    if (db.select('PRAGMA integrity_check').single.values.single != 'ok' ||
        db.select('PRAGMA foreign_key_check').isNotEmpty) {
      throw const BackupException(
        'The backup contains damaged or inconsistent data.',
      );
    }
    final tables = db.select(
      "SELECT name, type FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%' "
      "AND type IN ('table', 'view', 'trigger')",
    );
    const legacyTables = [
      'users',
      'products',
      'settings',
      'sales',
      'sale_items',
      'stock_logs',
      'sale_reversals',
    ];
    const categoryTables = [
      ...legacyTables,
      'categories',
      'category_migration_log',
    ];
    const expenseTables = ['expenses', 'expense_categories'];
    final required = version == 1
        ? legacyTables.take(6)
        : version < 7
        ? legacyTables
        : version < 8
        ? categoryTables
        : _tables.where((name) => !expenseTables.contains(name)).toList();
    final requiredPresent = [
      ...required,
      ...expenseTables.where(
        (name) => tables.any((row) => row['name'] == name),
      ),
    ];
    if (tables.length != requiredPresent.length ||
        tables.any(
          (row) =>
              row['type'] != 'table' || !requiredPresent.contains(row['name']),
        )) {
      throw const BackupException('This file is not a Motor Parts POS backup.');
    }
    final accounts = db.select('SELECT role, active, pin_hash FROM users');
    if (accounts.any((row) {
      final hash = row['pin_hash'];
      return hash is! String || !PinHash.hasStoredFormat(hash);
    })) {
      throw const BackupException(
        'The backup contains invalid account PIN data.',
      );
    }
    if (!accounts.any((row) => row['role'] == 'admin' && row['active'] == 1) ||
        db
            .select(
              "SELECT 1 FROM settings WHERE id = 1 AND length(trim(shop_name)) > 0",
            )
            .isEmpty) {
      throw const BackupException(
        'The backup has no usable admin account or shop settings.',
      );
    }
    return version;
  } on sqlite.SqliteException {
    throw const BackupException(
      'This file is not a readable POS SQLite backup.',
    );
  } finally {
    db?.close();
  }
}

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
}
