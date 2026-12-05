import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_language.dart';
import '../../../core/config/store_template.dart';
import '../../../core/auth/pin_hash.dart';
import '../../../core/auth/admin_pin.dart';
import '../../../core/auth/lockout.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';

typedef ShopInfo = ({String name, String address, String phone, String tin});
typedef ReceiptOptions = ({
  int paperWidth,
  int copies,
  bool showCashier,
  bool showCustomer,
  bool showBarcode,
  bool showDisclaimer,
  String footer,
  String returnPolicy,
});
typedef CashierAccount = ({int id, String name, bool active});
typedef AdminAccountCount = ({int total, int active});
typedef UserAccount = ({
  int id,
  String name,
  UserRole role,
  bool active,
  bool mustChangePin,
});

final Provider<SettingsRepository>
settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    () {
      if (!ref.mounted) return;
      // The details and accounts providers already depend on this repository.
      final container = ref.container;
      container.invalidate(inventoryDisplayProvider);
      container.invalidate(shopInfoProvider);
      container.invalidate(shopNameProvider);
      container.invalidate(cashierAccountsProvider);
      container.invalidate(userAccountsProvider);
      container.invalidate(loginUsersProvider);
      container.invalidate(receiptOptionsProvider);
      container.invalidate(autoLockMinutesProvider);
      container.invalidate(appLanguageProvider);
      container.invalidate(receiptLanguageProvider);
      container.invalidate(storeTemplateProvider);
    },
  ),
);

typedef InventoryDisplay = ({bool showOnHome, bool expanded});

final inventoryDisplayProvider = FutureProvider.autoDispose<InventoryDisplay>((
  ref,
) {
  if (ref.watch(sessionProvider)?.isAdmin != true) {
    throw const SettingsException('You do not have access to this setting.');
  }
  return ref.watch(settingsRepositoryProvider).inventoryDisplay();
});

final shopInfoProvider = FutureProvider.autoDispose<ShopInfo>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).shopInfo();
});

final autoLockMinutesProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).autoLockMinutes();
});

final cashierAccountsProvider =
    FutureProvider.autoDispose<List<CashierAccount>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(settingsRepositoryProvider).cashiers();
    });

final userAccountsProvider = FutureProvider.autoDispose<List<UserAccount>>((
  ref,
) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).users();
});

final adminAccountCountProvider = FutureProvider.autoDispose<AdminAccountCount>(
  (ref) {
    ref.watch(sessionProvider);
    return ref.watch(settingsRepositoryProvider).adminAccountCount();
  },
);

final receiptOptionsProvider = FutureProvider.autoDispose<ReceiptOptions>((
  ref,
) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).receiptOptions();
});

final receiptLanguageProvider = FutureProvider<AppLanguage>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).receiptLanguagePreference();
});

final appLanguageProvider = FutureProvider<AppLanguage>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).languagePreference();
});

final storeTemplateProvider = FutureProvider<StoreTemplate>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).storeTemplate();
});

class SettingsRepository {
  const SettingsRepository(this._db, this._session, this._changed);

  final AppDatabase _db;
  final Session? Function() _session;
  final VoidCallback _changed;

  Session _authorize({bool admin = true}) {
    final session = _session();
    if (session == null ||
        session.mustChangePin ||
        (admin && !session.isAdmin)) {
      throw const SettingsException('You do not have access to this setting.');
    }
    return session;
  }

  Future<InventoryDisplay> inventoryDisplay() async {
    final session = _authorize();
    final row = await _db
        .customSelect(
          'SELECT show_home_inventory_value, inventory_value_expanded FROM settings WHERE id=1',
        )
        .getSingle();
    _check(session);
    return (
      showOnHome: row.read<int>('show_home_inventory_value') == 1,
      expanded: row.read<int>('inventory_value_expanded') == 1,
    );
  }

  Future<AppLanguage> languagePreference() async =>
      (await _languagePreferences()).app;

  Future<AppLanguage> receiptLanguagePreference() async =>
      (await _languagePreferences()).receipt;

  Future<LanguagePreferences> _languagePreferences() async {
    final row = await _db
        .customSelect('SELECT language_code FROM settings WHERE id = 1')
        .getSingle();
    return LanguagePreferences.decode(row.read<String>('language_code'));
  }

  Future<void> saveLanguagePreference(AppLanguage language) =>
      _saveLanguage(language, forReceipt: false);

  Future<void> saveReceiptLanguagePreference(AppLanguage language) =>
      _saveLanguage(language, forReceipt: true);

  Future<void> _saveLanguage(
    AppLanguage language, {
    required bool forReceipt,
  }) async {
    final session = _authorize(admin: forReceipt);
    await _db.transaction(() async {
      final current = await _languagePreferences();
      final updated = forReceipt
          ? LanguagePreferences(current.app, language)
          : LanguagePreferences(language, current.receipt);
      _check(session);
      await _db.customStatement(
        'UPDATE settings SET language_code = ? WHERE id = 1',
        [updated.encode()],
      );
      _check(session);
      await writeSessionAudit(
        _db,
        session,
        action: forReceipt
            ? 'receipt_language_changed'
            : 'language_settings_changed',
        target: language.code,
      );
    });
    _changed();
  }

  Future<StoreTemplate> storeTemplate() async {
    final row = await _db
        .customSelect('SELECT store_template FROM settings WHERE id = 1')
        .getSingle();
    return StoreTemplate.fromId(row.read<String>('store_template'));
  }

  Future<void> setInventoryDisplay({bool? showOnHome, bool? expanded}) async {
    final session = _authorize();
    await _db.transaction(() async {
      _check(session);
      await _db.customStatement(
        'UPDATE settings SET show_home_inventory_value=COALESCE(?, show_home_inventory_value), '
        'inventory_value_expanded=COALESCE(?, inventory_value_expanded) WHERE id=1',
        [
          if (showOnHome == null) null else (showOnHome ? 1 : 0),
          if (expanded == null) null else (expanded ? 1 : 0),
        ],
      );
      _check(session);
    });
    _changed();
  }

  void _check(Session session) {
    if (!identical(_session(), session)) {
      throw const SettingsException('Your session changed.');
    }
  }

  Future<ShopInfo> shopInfo() async {
    final session = _authorize();
    final row = await _db
        .customSelect(
          'SELECT shop_name, address, phone, tin '
          'FROM settings WHERE id = 1',
        )
        .getSingle();
    _check(session);
    return (
      name: row.read<String>('shop_name'),
      address: row.read<String>('address'),
      phone: row.read<String>('phone'),
      tin: row.read<String>('tin'),
    );
  }

  Future<ReceiptOptions> receiptOptions() async {
    final session = _authorize();
    final row = await _db
        .customSelect(
          'SELECT paper_width, receipt_copies, show_cashier, show_customer, '
          'show_barcode, show_disclaimer, receipt_footer, return_policy '
          'FROM settings WHERE id = 1',
        )
        .getSingle();
    _check(session);
    return (
      paperWidth: row.read<int>('paper_width'),
      copies: row.read<int>('receipt_copies'),
      showCashier: row.read<int>('show_cashier') == 1,
      showCustomer: row.read<int>('show_customer') == 1,
      showBarcode: row.read<int>('show_barcode') == 1,
      showDisclaimer: row.read<int>('show_disclaimer') == 1,
      footer: row.read<String>('receipt_footer'),
      returnPolicy: row.read<String>('return_policy'),
    );
  }

  Future<int> autoLockMinutes() async {
    final session = _authorize(admin: false);
    final row = await _db
        .customSelect('SELECT auto_lock_minutes FROM settings WHERE id = 1')
        .getSingle();
    _check(session);
    return row.read<int>('auto_lock_minutes');
  }

  Future<void> saveAutoLockMinutes(int minutes) => _write(() async {
    if (![0, 5, 15, 30].contains(minutes)) {
      throw const SettingsException('Choose Off, 5, 15, or 30 minutes.');
    }
    await _db.customStatement(
      'UPDATE settings SET auto_lock_minutes = ? WHERE id = 1',
      [minutes],
    );
    await writeSessionAudit(
      _db,
      _session(),
      action: 'security_settings_changed',
      target: 'Auto-lock',
      details: minutes == 0 ? 'Off' : '$minutes minutes',
    );
  });

  Future<void> saveShop(ShopInfo shop) => _write(() async {
    final name = shop.name.trim();
    if (name.isEmpty) throw const SettingsException('Enter a shop name.');
    await _db.customStatement(
      'UPDATE settings SET shop_name = ?, address = ?, phone = ?, tin = ? '
      'WHERE id = 1',
      [name, shop.address.trim(), shop.phone.trim(), shop.tin.trim()],
    );
    await writeSessionAudit(
      _db,
      _session(),
      action: 'shop_settings_changed',
      target: name,
    );
  });

  Future<void> saveReceiptOptions(ReceiptOptions options) => _write(() async {
    if (options.paperWidth != 58 && options.paperWidth != 80) {
      throw const SettingsException('Choose 58 mm or 80 mm paper.');
    }
    if (options.copies != 1 && options.copies != 2) {
      throw const SettingsException('Choose one or two copies.');
    }
    await _db.customStatement(
      'UPDATE settings SET paper_width = ?, receipt_copies = ?, '
      'show_cashier = ?, show_customer = ?, show_barcode = ?, '
      'show_disclaimer = ?, receipt_footer = ?, return_policy = ? '
      'WHERE id = 1',
      [
        options.paperWidth,
        options.copies,
        options.showCashier ? 1 : 0,
        options.showCustomer ? 1 : 0,
        options.showBarcode ? 1 : 0,
        options.showDisclaimer ? 1 : 0,
        options.footer.trim(),
        options.returnPolicy.trim(),
      ],
    );
    await writeSessionAudit(
      _db,
      _session(),
      action: 'receipt_settings_changed',
      target: 'Receipt options',
    );
  });

  Future<List<CashierAccount>> cashiers() async {
    final session = _authorize();
    final rows = await _db
        .customSelect(
          "SELECT id, name, active FROM users WHERE role = 'cashier' ORDER BY active DESC, name COLLATE NOCASE",
        )
        .get();
    _check(session);
    return [
      for (final row in rows)
        (
          id: row.read<int>('id'),
          name: row.read<String>('name'),
          active: row.read<int>('active') == 1,
        ),
    ];
  }

  Future<List<UserAccount>> users() async {
    final session = _authorize();
    final rows = await _db
        .customSelect(
          'SELECT id, name, role, active, must_change_pin FROM users '
          "WHERE role = 'cashier' ORDER BY active DESC, name COLLATE NOCASE",
        )
        .get();
    _check(session);
    return [
      for (final row in rows)
        (
          id: row.read<int>('id'),
          name: row.read<String>('name'),
          role: UserRole.values.byName(row.read<String>('role')),
          active: row.read<int>('active') == 1,
          mustChangePin: row.read<int>('must_change_pin') == 1,
        ),
    ];
  }

  Future<AdminAccountCount> adminAccountCount() async {
    final session = _authorize();
    final row = await _db
        .customSelect(
          "SELECT COUNT(*) AS total, COALESCE(SUM(active), 0) AS active "
          "FROM users WHERE role = 'admin'",
        )
        .getSingle();
    _check(session);
    return (total: row.read<int>('total'), active: row.read<int>('active'));
  }

  Future<void> addCashier(String name, String pin) => _write(() async {
    final value = await _validateName(name);
    final hash = await _hashPin(pin);
    await _db.customInsert(
      "INSERT INTO users (name, role, pin_hash, pin_expires_at) "
      "VALUES (?, 'cashier', ?, ?)",
      variables: [
        Variable(value),
        Variable(hash),
        Variable(
          DateTime.now()
              .toUtc()
              .add(const Duration(hours: 24))
              .toIso8601String(),
        ),
      ],
    );
    await writeSessionAudit(
      _db,
      _session(),
      action: 'user_created',
      target: value,
      details: 'Cashier',
    );
    return;
  });

  Future<void> renameCashier(int id, String name) => _write(() async {
    final value = await _validateName(name, except: id);
    await _updateCashier('name = ?', [Variable(value)], id);
    await writeSessionAudit(
      _db,
      _session(),
      action: 'user_renamed',
      target: value,
      details: 'Cashier account',
    );
  });

  Future<String> resetPin(int id, String adminPin) async {
    final session = _authorize();
    if (id == session.user.id) {
      throw const SettingsException('You cannot reset your own PIN here.');
    }
    final target = await _db
        .customSelect(
          "SELECT name, active FROM users WHERE id = ? AND role = 'cashier'",
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (target == null || target.read<int>('active') != 1) {
      throw const SettingsException('Active cashier not found.');
    }
    final approved = await verifyAdminAccountPin(
      _db,
      session.user.id,
      adminPin,
      clock: PlatformTrustedClock(),
    );
    if (!approved.accepted) {
      throw SettingsException(approved.message ?? 'Incorrect admin PIN.');
    }
    if (!identical(_session(), session)) {
      throw const SettingsException('Your session changed. Try again.');
    }
    final pin = _temporaryPin();
    final hash = await compute(PinHash.create, pin);
    await _writeAs(session, () async {
      final now = DateTime.now().toUtc();
      final expiry = now.add(const Duration(hours: 24));
      final count = await _db.customUpdate(
        'UPDATE users SET pin_hash = ?, must_change_pin = 1, pin_expires_at = ?, '
        'pin_reset_by = ?, pin_reset_at = ? WHERE id = ? AND active = 1',
        variables: [
          Variable(hash),
          Variable(expiry.toIso8601String()),
          Variable(session.user.name),
          Variable(now.toIso8601String()),
          Variable(id),
        ],
      );
      if (count != 1) {
        throw const SettingsException('Active cashier not found.');
      }
      await writeSessionAudit(
        _db,
        session,
        action: 'pin_reset',
        target: target.read<String>('name'),
        details: 'Reset cashier PIN; temporary PIN expires in 24 hours',
      );
    });
    return pin;
  }

  Future<void> deactivateCashier(int id) => deactivateUser(id);

  Future<void> deactivateUser(int id) async {
    final session = _authorize();
    if (id == session.user.id) {
      throw const SettingsException('You cannot deactivate your own account.');
    }
    await _write(() async {
      final user = await _db
          .customSelect(
            "SELECT name, role, active FROM users WHERE id = ? AND role = 'cashier'",
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (user == null || user.read<int>('active') != 1) {
        throw const SettingsException('Active user not found.');
      }
      await _db.customStatement('UPDATE users SET active = 0 WHERE id = ?', [
        id,
      ]);
      await writeSessionAudit(
        _db,
        session,
        action: 'user_deactivated',
        target: user.read<String>('name'),
        details: user.read<String>('role'),
      );
    });
  }

  Future<void> _updateCashier(
    String change,
    List<Variable<Object>> values,
    int id,
  ) async {
    final count = await _db.customUpdate(
      "UPDATE users SET $change WHERE id = ? AND role = 'cashier' AND active = 1",
      variables: [...values, Variable(id)],
    );
    if (count != 1) throw const SettingsException('Active cashier not found.');
  }

  Future<String> _validateName(String name, {int? except}) async {
    final value = name.trim();
    if (value.isEmpty) throw const SettingsException('Enter a cashier name.');
    final duplicate = await _db
        .customSelect(
          'SELECT id FROM users WHERE name = ? COLLATE NOCASE AND id != ? LIMIT 1',
          variables: [Variable(value), Variable(except ?? -1)],
        )
        .getSingleOrNull();
    if (duplicate != null) {
      throw const SettingsException('That user name is already in use.');
    }
    return value;
  }

  Future<String> _hashPin(String pin) {
    if (!PinHash.isFourDigitPin(pin) || PinHash.isWeak(pin)) {
      throw const SettingsException(
        'Enter a 4-digit PIN other than 1234 or repeated digits.',
      );
    }
    return compute(PinHash.create, pin);
  }

  Future<void> changeOwnPin({
    required String currentPin,
    required String newPin,
  }) async {
    final session = _authorize(admin: false);
    final approved = await verifyAccountPin(_db, session.user.id, currentPin);
    if (!approved.accepted) {
      throw SettingsException(approved.message ?? 'Incorrect current PIN.');
    }
    if (!PinHash.isFourDigitPin(newPin) || PinHash.isWeak(newPin)) {
      throw const SettingsException(
        'Enter a 4-digit PIN other than 1234 or repeated digits.',
      );
    }
    if (currentPin == newPin) {
      throw const SettingsException(
        'Choose a PIN different from your current PIN.',
      );
    }
    final hash = await _hashPin(newPin);
    await _db.transaction(() async {
      if (!identical(_session(), session) || session.mustChangePin) {
        throw const SettingsException('Your session changed. Try again.');
      }
      final changed = await _db.customUpdate(
        'UPDATE users SET pin_hash = ?, must_change_pin = 0, '
        'pin_expires_at = NULL, pin_reset_by = NULL, pin_reset_at = NULL '
        'WHERE id = ? AND active = 1',
        variables: [Variable(hash), Variable(session.user.id)],
      );
      if (changed != 1) {
        throw const SettingsException('The active account was not found.');
      }
      await writeSessionAudit(
        _db,
        session,
        action: 'pin_changed',
        target: session.user.name,
      );
    });
    _changed();
  }

  Future<T> _write<T>(Future<T> Function() action) async {
    final session = _authorize();
    return _writeAs(session, action);
  }

  Future<T> _writeAs<T>(Session session, Future<T> Function() action) async {
    final result = await _db.transaction(() async {
      if (!identical(session, _session()) || !_authorize().isAdmin) {
        throw const SettingsException('Your session changed.');
      }
      final result = await action();
      if (!identical(session, _session())) {
        throw const SettingsException('Your session changed.');
      }
      return result;
    });
    _changed();
    return result;
  }

  String _temporaryPin() {
    final random = Random.secure();
    while (true) {
      final value = (1000 + random.nextInt(9000)).toString();
      if (!PinHash.isWeak(value)) return value;
    }
  }
}

class SettingsException implements Exception {
  const SettingsException(this.message);
  final String message;
}
