import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/generated/app_localizations_en.dart';
import '../../../core/auth/auto_lock_activity.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/db/database_provider.dart';
import '../../auth/data/authentication.dart';
import '../../auth/domain/session.dart';
import '../../cashier/domain/receipt.dart';
import 'esc_pos_receipt.dart';

const _platform = MethodChannel('pos_mobile/printer');

final printerRepositoryProvider = Provider<PrinterRepository>((ref) {
  final autoLockActivity = ref.read(autoLockActivityProvider);
  return PrinterRepository(
    ref.watch(databaseProvider),
    () => ref.read(sessionProvider),
    autoLockActivity: autoLockActivity,
  );
});

final printerStartupProvider = FutureProvider<void>((ref) {
  return ref.watch(printerRepositoryProvider).restoreConnection();
});

final printerConnectedProvider = FutureProvider.autoDispose<bool>((ref) async {
  final repository = ref.watch(printerRepositoryProvider);
  await ref.watch(printerStartupProvider.future);
  return repository.isConnected();
});

final printerAutoPrintProvider = FutureProvider.autoDispose<bool>((ref) {
  ref.watch(sessionProvider);
  return ref.watch(printerRepositoryProvider).autoPrintEnabled();
});

class PrinterRepository {
  PrinterRepository(this._db, this._session, {this.autoLockActivity});

  final AppDatabase _db;
  final Session? Function() _session;
  final AutoLockActivityController? autoLockActivity;
  bool _busy = false;

  bool get supported => !kIsWeb && Platform.isAndroid;

  Session _authorize({bool admin = false}) {
    final session = _session();
    if (session == null ||
        session.mustChangePin ||
        (admin && !session.isAdmin)) {
      throw const PrinterException(PrinterFailure.noAccess);
    }
    return session;
  }

  Future<T> _exclusive<T>(Future<T> Function() action) async {
    if (_busy) {
      throw const PrinterException(PrinterFailure.busy);
    }
    _busy = true;
    try {
      return await action();
    } finally {
      _busy = false;
    }
  }

  Future<bool> _hasPermission() async =>
      supported &&
      (await _platform.invokeMethod<bool>('hasBluetoothPermission') ?? false);

  Future<bool> isConnected() async {
    if (!supported || _busy) return false;
    return _exclusive(
      () async =>
          await _hasPermission() &&
          await PrintBluetoothThermal.bluetoothEnabled &&
          await PrintBluetoothThermal.connectionStatus,
    );
  }

  Future<void> restoreConnection() async {
    if (!supported) return;
    try {
      await _exclusive(() async {
        final row = await _db
            .customSelect('SELECT printer FROM settings WHERE id = 1')
            .getSingle();
        final address = row.readNullable<String>('printer');
        if (!await _hasPermission() ||
            !await PrintBluetoothThermal.bluetoothEnabled) {
          return;
        }
        await PrintBluetoothThermal.disconnect;
        if (address == null) return;
        final paired = await PrintBluetoothThermal.pairedBluetooths;
        if (paired.any((device) => device.macAdress == address)) {
          await PrintBluetoothThermal.connect(macPrinterAddress: address);
        }
      });
    } catch (_) {
      // Startup stays usable when the last printer is unavailable.
    }
  }

  Future<void> _requireBluetooth({required bool requestPermission}) async {
    if (!supported) {
      throw const PrinterException(PrinterFailure.androidRequired);
    }
    if (!await _hasPermission() &&
        (!requestPermission ||
            !await PrintBluetoothThermal.isPermissionBluetoothGranted)) {
      throw const PrinterException(PrinterFailure.nearbyPermission);
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const PrinterException(PrinterFailure.bluetoothOff);
    }
  }

  Future<List<BluetoothInfo>> paired({required bool requestPermission}) {
    _authorize();
    return _exclusive(() async {
      await _requireBluetooth(requestPermission: requestPermission);
      _authorize();
      return PrintBluetoothThermal.pairedBluetooths;
    });
  }

  Future<String?> configuredPrinterAddress() async {
    final session = _authorize(admin: false);
    final row = await _db
        .customSelect('SELECT printer FROM settings WHERE id = 1')
        .getSingle();
    if (!identical(session, _authorize(admin: false))) {
      throw const PrinterException(PrinterFailure.sessionChanged);
    }
    return row.readNullable<String>('printer');
  }

  Future<void> openPairing() async {
    _authorize(admin: true);
    if (!supported) {
      throw const PrinterException(PrinterFailure.androidPairing);
    }
    await _platform.invokeMethod<void>('openBluetoothSettings');
  }

  Future<void> connect(String address) {
    final session = _authorize();
    return _exclusive(() async {
      await _requireBluetooth(requestPermission: true);
      final paired = await PrintBluetoothThermal.pairedBluetooths;
      if (!paired.any((device) => device.macAdress == address)) {
        throw const PrinterException(PrinterFailure.pairFirst);
      }
      if (!identical(session, _authorize())) {
        throw const PrinterException(PrinterFailure.sessionChanged);
      }
      if (!await PrintBluetoothThermal.connect(macPrinterAddress: address)) {
        throw const PrinterException(PrinterFailure.connectionFailed);
      }
      if (!identical(session, _session())) {
        await PrintBluetoothThermal.disconnect;
        throw const PrinterException(PrinterFailure.sessionChanged);
      }
      await _db.customStatement(
        'UPDATE settings SET printer = ? WHERE id = 1',
        [address],
      );
      await writeSessionAudit(
        _db,
        session,
        action: 'printer_connected',
        target: address,
      );
    });
  }

  Future<bool> autoPrintEnabled() async {
    _authorize();
    final row = await _db
        .customSelect('SELECT auto_print FROM settings WHERE id = 1')
        .getSingle();
    return row.read<int>('auto_print') == 1;
  }

  Future<void> setAutoPrint(bool enabled) {
    final session = _authorize(admin: true);
    return _db.transaction(() async {
      await _db.customStatement(
        'UPDATE settings SET auto_print = ? WHERE id = 1',
        [enabled ? 1 : 0],
      );
      await writeSessionAudit(
        _db,
        session,
        action: 'receipt_settings_changed',
        target: 'Auto-print receipt',
        details: enabled ? 'On' : 'Off',
      );
    });
  }

  Future<void> printReceipt(Receipt receipt) =>
      _print(() => receiptBytes(receipt));

  Future<void> testPrint(String shopName, {String languageCode = 'en'}) =>
      _print(() => testPrintBytes(shopName, languageCode: languageCode));

  Future<void> printRecoveryCode(
    String shopName,
    String code, {
    String languageCode = 'en',
  }) => _print(
    () => recoveryCodeBytes(shopName, code, languageCode: languageCode),
  );

  Future<void> _print(Future<List<int>> Function() buildBytes) async {
    final activityToken = autoLockActivity?.begin();
    try {
      final session = _authorize();
      await _exclusive(() async {
        await _requireBluetooth(requestPermission: false);
        if (!await PrintBluetoothThermal.connectionStatus) {
          throw const PrinterException(PrinterFailure.connectFirst);
        }
        final bytes = await buildBytes();
        if (!identical(session, _authorize())) {
          throw const PrinterException(PrinterFailure.sessionChanged);
        }
        if (!await PrintBluetoothThermal.writeBytes(bytes)) {
          await PrintBluetoothThermal.disconnect;
          throw const PrinterException(PrinterFailure.writeFailed);
        }
      });
    } finally {
      if (activityToken != null) autoLockActivity?.end(activityToken);
    }
  }
}

enum PrinterFailure {
  noAccess,
  busy,
  androidRequired,
  nearbyPermission,
  bluetoothOff,
  sessionChanged,
  androidPairing,
  pairFirst,
  connectionFailed,
  connectFirst,
  writeFailed,
}

class PrinterException implements Exception {
  const PrinterException(this.failure);

  final PrinterFailure failure;

  String get message => localizedMessage(AppLocalizationsEn());

  String localizedMessage(AppLocalizations text) => switch (failure) {
    PrinterFailure.noAccess => text.printerNoAccess,
    PrinterFailure.busy => text.printerBusy,
    PrinterFailure.androidRequired => text.printerAndroidRequired,
    PrinterFailure.nearbyPermission => text.printerNearbyPermission,
    PrinterFailure.bluetoothOff => text.printerBluetoothOff,
    PrinterFailure.sessionChanged => text.sessionChanged,
    PrinterFailure.androidPairing => text.printerAndroidPairing,
    PrinterFailure.pairFirst => text.printerPairFirst,
    PrinterFailure.connectionFailed => text.printerConnectionFailed,
    PrinterFailure.connectFirst => text.printerConnectBluetooth,
    PrinterFailure.writeFailed => text.printerWriteFailed,
  };

  @override
  String toString() => message;
}
