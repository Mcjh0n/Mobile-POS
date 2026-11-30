import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import 'pin_hash.dart';

Future<bool> verifyAdminPin(AppDatabase db, String pin) async {
  if (!PinHash.isValid(pin)) return false;
  final admins = await db
      .customSelect(
        "SELECT pin_hash FROM users WHERE role = 'admin' AND active = 1 AND must_change_pin = 0",
      )
      .get();
  final hashes = admins.map((row) => row.read<String>('pin_hash')).toList();
  return compute(_matchesAdmin, (pin, hashes));
}

bool _matchesAdmin((String, List<String>) input) =>
    input.$2.any((hash) => PinHash.matches(input.$1, hash));
