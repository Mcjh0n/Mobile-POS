import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PinHash {
  static final _random = Random.secure();
  static final _format = RegExp(r'^[0-9]{4}$');
  static final _storedFormat = RegExp(
    r'^[A-Za-z0-9+/]{21}[AQgw]==:[A-Za-z0-9+/]{42}[AEIMQUYcgkosw048]=$',
  );
  static const _rounds = 100000;

  static bool isValid(String pin) => pin.length == 4 && _format.hasMatch(pin);

  static bool hasStoredFormat(String stored) =>
      stored.length == 69 && _storedFormat.hasMatch(stored);

  static String create(String pin) {
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    return '${base64.encode(salt)}:${base64.encode(_derive(pin, salt))}';
  }

  static bool matches(String pin, String stored) {
    if (!isValid(pin) || !hasStoredFormat(stored)) return false;
    final parts = stored.split(':');
    final actual = _derive(pin, base64.decode(parts[0]));
    final expected = base64.decode(parts[1]);
    var difference = 0;
    for (var index = 0; index < actual.length; index++) {
      difference |= actual[index] ^ expected[index];
    }
    return difference == 0;
  }

  // PBKDF2-HMAC-SHA256, single 32-byte output block.
  static List<int> _derive(String pin, List<int> salt) {
    final hmac = Hmac(sha256, utf8.encode(pin));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = block.toList();
    for (var round = 1; round < _rounds; round++) {
      block = hmac.convert(block).bytes;
      for (var index = 0; index < result.length; index++) {
        result[index] ^= block[index];
      }
    }
    return result;
  }
}
