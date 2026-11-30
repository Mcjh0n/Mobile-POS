import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/pin_hash.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';

typedef ShopInfo = ({
  String name,
  String address,
  String footer,
  String phone,
  String tin,
});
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

final Provider<SettingsRepository>
settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    () {
      if (!ref.mounted) return;
      // The details and accounts providers already depend on this repository.
      final container = ref.container;
      container.invalidate(shopInfoProvider);
      container.invalidate(shopNameProvider);
      container.invalidate(cashierAccountsProvider);
      container.invalidate(loginUsersProvider);
      container.invalidate(receiptOptionsProvider);
    },
  ),
);

final shopInfoProvider = FutureProvider.autoDispose<ShopInfo>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).shopInfo();
});

final cashierAccountsProvider =
    FutureProvider.autoDispose<List<CashierAccount>>((ref) {
      ref.watch(sessionProvider);
      return ref.watch(settingsRepositoryProvider).cashiers();
    });

final receiptOptionsProvider = FutureProvider.autoDispose<ReceiptOptions>((
  ref,
) {
  ref.watch(sessionProvider);
  return ref.watch(settingsRepositoryProvider).receiptOptions();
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

  void _check(Session session) {
    if (!identical(_session(), session)) {
      throw const SettingsException('Your session changed.');
    }
  }

  Future<ShopInfo> shopInfo() async {
    final session = _authorize(admin: false);
    final row = await _db
        .customSelect(
          'SELECT shop_name, address, receipt_footer, phone, tin '
          'FROM settings WHERE id = 1',
        )
        .getSingle();
    _check(session);
    return (
      name: row.read<String>('shop_name'),
      address: row.read<String>('address'),
      footer: row.read<String>('receipt_footer'),
      phone: row.read<String>('phone'),
      tin: row.read<String>('tin'),
    );
  }

  Future<ReceiptOptions> receiptOptions() async {
    final session = _authorize(admin: false);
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

  Future<void> saveShop(ShopInfo shop) => _write(() async {
    final name = shop.name.trim();
    if (name.isEmpty) throw const SettingsException('Enter a shop name.');
    await _db.customStatement(
      'UPDATE settings SET shop_name = ?, address = ?, receipt_footer = ?, '
      'phone = ?, tin = ? WHERE id = 1',
      [
        name,
        shop.address.trim(),
        shop.footer.trim(),
        shop.phone.trim(),
        shop.tin.trim(),
      ],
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

  Future<void> addCashier(String name, String pin) => _write(() async {
    final value = await _validateName(name);
    final hash = await _hashPin(pin);
    await _db.customStatement(
      "INSERT INTO users (name, role, pin_hash) VALUES (?, 'cashier', ?)",
      [value, hash],
    );
  });

  Future<void> renameCashier(int id, String name) => _write(() async {
    final value = await _validateName(name, except: id);
    await _updateCashier('name = ?', [Variable(value)], id);
  });

  Future<void> resetPin(int id, String pin) => _write(() async {
    final hash = await _hashPin(pin);
    await _updateCashier('pin_hash = ?, must_change_pin = 1', [
      Variable(hash),
    ], id);
  });

  Future<void> deactivateCashier(int id) =>
      _write(() => _updateCashier('active = 0', [], id));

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
    if (!PinHash.isValid(pin) || pin == '1234') {
      throw const SettingsException('Enter a four-digit PIN other than 1234.');
    }
    return compute(PinHash.create, pin);
  }

  Future<void> _write(Future<void> Function() action) async {
    final session = _authorize();
    await _db.transaction(() async {
      _check(session);
      await action();
      _check(session);
    });
    _changed();
  }
}

class SettingsException implements Exception {
  const SettingsException(this.message);
  final String message;
}
