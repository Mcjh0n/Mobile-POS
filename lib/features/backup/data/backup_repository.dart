import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../../core/auth/admin_pin.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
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
  'products',
  'settings',
  'sales',
  'sale_items',
  'stock_logs',
  'sale_reversals',
];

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

  Future<Uint8List> createBackup() {
    final session = _admin();
    return _withFile((file) async {
      _checkSession(session);
      await _db.customStatement('VACUUM INTO ?', [file.path]);
      final bytes = await file.readAsBytes();
      _checkSession(session);
      return bytes;
    });
  }

  Future<void> restore(Uint8List bytes, String adminPin) {
    final session = _admin();
    return _withFile((file) async {
      if (!await verifyAdminPin(_db, adminPin)) {
        throw const BackupException('Incorrect admin PIN.');
      }
      _checkSession(session);
      await file.writeAsBytes(bytes, flush: true);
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

      // ATTACH is scoped to this SQLite connection. All live writes below
      // explicitly address main and commit together.
      await _db.customStatement('ATTACH DATABASE ? AS backup_source', [
        file.path,
      ]);
      try {
        await _db.transaction(() async {
          _checkSession(session);
          for (final table in _tables) {
            final definitions = await _db
                .customSelect(
                  "SELECT sql FROM main.sqlite_schema WHERE type = 'table' AND name = ? "
                  "UNION ALL SELECT sql FROM backup_source.sqlite_schema WHERE type = 'table' AND name = ?",
                  variables: [Variable(table), Variable(table)],
                )
                .get();
            if (definitions.length != 2 ||
                definitions.first.read<String>('sql') !=
                    definitions.last.read<String>('sql')) {
              throw const BackupException(
                'The backup schema does not match this app.',
              );
            }
          }
          for (final table in _tables.reversed) {
            await _db.customStatement('DELETE FROM main.$table');
          }
          for (final table in _tables) {
            await _db.customStatement(
              'INSERT INTO main.$table SELECT * FROM backup_source.$table',
            );
          }
          _checkSession(session);
        });
      } finally {
        await _db.customStatement('DETACH DATABASE backup_source');
      }
    });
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
    final required = version == 1
        ? legacyTables.take(6)
        : version < 7
        ? legacyTables
        : _tables;
    if (tables.length != required.length ||
        tables.any(
          (row) => row['type'] != 'table' || !required.contains(row['name']),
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
