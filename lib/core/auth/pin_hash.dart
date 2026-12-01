import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class PinHash {
  static final _random = Random.secure();
  static final _digits = RegExp(r'^[0-9]{4,6}$');
  static final _legacyFormat = RegExp(
    r'^[A-Za-z0-9+/]{21}[AQgw]==:[A-Za-z0-9+/]{42}[AEIMQUYcgkosw048]=$',
  );
  static const _scheme = 'pbkdf2-sha256';
  static const _rounds = 150000;
  static const _legacyRounds = 100000;

  static bool isValid(String pin) => _digits.hasMatch(pin);

  static bool isWeak(String pin) {
    if (!isValid(pin)) return true;
    if (pin.split('').toSet().length == 1) return true;
    final ascending = List.generate(pin.length, (index) => index).every(
      (index) =>
          index == 0 || int.parse(pin[index]) == int.parse(pin[index - 1]) + 1,
    );
    final descending = List.generate(pin.length, (index) => index).every(
      (index) =>
          index == 0 || int.parse(pin[index]) == int.parse(pin[index - 1]) - 1,
    );
    if (ascending || descending) return true;
    if (pin.length.isEven &&
        pin.substring(0, pin.length ~/ 2) == pin.substring(pin.length ~/ 2)) {
      return true;
    }
    return false;
  }

  static bool isLegacyFormat(String stored) =>
      stored.length == 69 && _legacyFormat.hasMatch(stored);

  static bool hasStoredFormat(String stored) {
    if (isLegacyFormat(stored)) return true;
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds < 100000 || rounds > 2000000) return false;
    try {
      return base64.decode(parts[2]).length == 16 &&
          base64.decode(parts[3]).length == 32;
    } on FormatException {
      return false;
    }
  }

  static bool needsUpgrade(String stored) =>
      isLegacyFormat(stored) ||
      (stored.startsWith('$_scheme\$') &&
          int.tryParse(stored.split(r'$').elementAtOrNull(1) ?? '') != _rounds);

  static String create(String pin) {
    if (!isValid(pin)) throw ArgumentError.value(pin, 'pin', 'Invalid PIN.');
    return createSecret(pin);
  }

  static String createSecret(String secret) {
    if (secret.isEmpty) {
      throw ArgumentError.value(secret, 'secret', 'Secret cannot be empty.');
    }
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    final digest = _derive(secret, salt, _rounds);
    return '$_scheme\$$_rounds\$${base64.encode(salt)}\$${base64.encode(digest)}';
  }

  static bool matches(String pin, String stored) {
    if (!isValid(pin)) return false;
    return matchesSecret(pin, stored);
  }

  static bool matchesSecret(String secret, String stored) {
    if (secret.isEmpty || !hasStoredFormat(stored)) return false;
    late final List<String> parts;
    late final int rounds;
    late final List<int> salt;
    late final List<int> expected;
    if (isLegacyFormat(stored)) {
      parts = stored.split(':');
      rounds = _legacyRounds;
      salt = base64.decode(parts[0]);
      expected = base64.decode(parts[1]);
    } else {
      parts = stored.split(r'$');
      rounds = int.parse(parts[1]);
      salt = base64.decode(parts[2]);
      expected = base64.decode(parts[3]);
    }
    final actual = _derive(secret, salt, rounds);
    var difference = actual.length ^ expected.length;
    for (var index = 0; index < max(actual.length, expected.length); index++) {
      final left = index < actual.length ? actual[index] : 0;
      final right = index < expected.length ? expected[index] : 0;
      difference |= left ^ right;
    }
    return difference == 0;
  }

  // PBKDF2-HMAC-SHA256, a single 32-byte output block.
  static List<int> _derive(String secret, List<int> salt, int rounds) {
    final hmac = Hmac(sha256, utf8.encode(secret));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = block.toList();
    for (var round = 1; round < rounds; round++) {
      block = hmac.convert(block).bytes;
      for (var index = 0; index < result.length; index++) {
        result[index] ^= block[index];
      }
    }
    return result;
  }
}
