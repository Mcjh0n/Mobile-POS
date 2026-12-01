import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/pin_hash.dart';
import '../../../core/auth/secure_store.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';

final appResetRepositoryProvider = Provider<AppResetRepository>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  return AppResetRepository(
    ref.watch(databaseProvider),
    clearSecureStorage: secureStorage.deleteAll,
    saveCompletionTime: (value) => secureStorage.write(
      key: AppResetRepository.completionKey,
      value: value.toIso8601String(),
    ),
  );
});

final resetCompletedAtProvider = FutureProvider<DateTime?>((ref) async {
  final value = await ref
      .watch(secureStorageProvider)
      .read(key: AppResetRepository.completionKey);
  return value == null ? null : DateTime.tryParse(value)?.toLocal();
});

class AppResetRepository {
  const AppResetRepository(
    this._db, {
    required this._clearSecureStorage,
    required this._saveCompletionTime,
  });

  static const completionKey = 'app_reset_completed_at';
  final AppDatabase _db;
  final Future<void> Function() _clearSecureStorage;
  final Future<void> Function(DateTime) _saveCompletionTime;

  Future<DateTime> erase(String confirmation) async {
    if (confirmation.trim() != 'RESET') {
      throw const AppResetException('Type RESET exactly to erase this device.');
    }
    final now = DateTime.now().toUtc();
    await writeAuditLog(
      _db,
      action: 'app_data_reset',
      target: 'All local POS data',
      details: 'Reset requested at ${now.toIso8601String()}',
    );
    final defaultPinHash = await compute(PinHash.create, '1234');
    await _db.transaction(() async {
      for (final table in const [
        'sale_reversals',
        'sale_items',
        'sales',
        'stock_logs',
        'products',
        'category_migration_log',
        'categories',
        'auth_lockouts',
        'audit_logs',
        'users',
        'settings',
      ]) {
        await _db.customStatement('DELETE FROM $table');
      }
      for (final (index, name) in defaultProductCategories.indexed) {
        await _db.customStatement(
          'INSERT INTO categories (name, sort_order, is_active, is_default) '
          'VALUES (?, ?, 1, 1)',
          [name, index],
        );
      }
      await _db.customStatement(
        'INSERT INTO users (name, role, pin_hash, must_change_pin, active) '
        'VALUES (?, ?, ?, 1, 1)',
        ['Admin', UserRole.admin.name, defaultPinHash],
      );
      await _db.customStatement(
        'INSERT INTO settings (id, shop_name, auto_lock_minutes) VALUES (1, ?, 15)',
        [defaultShopName],
      );
    });
    await _clearSecureStorage();
    await _saveCompletionTime(now);
    return now;
  }
}

class AppResetException implements Exception {
  const AppResetException(this.message);
  final String message;
}
