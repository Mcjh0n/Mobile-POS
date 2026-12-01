import 'dart:math';

class RecoveryCode {
  static const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _random = Random.secure();

  static String generate() {
    final value = List.generate(
      12,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
    return '${value.substring(0, 4)}-${value.substring(4, 8)}-${value.substring(8)}';
  }

  static String normalize(String value) =>
      value.replaceAll('-', '').replaceAll(' ', '').toUpperCase();

  static bool isValid(String value) =>
      normalize(value).length == 12 &&
      normalize(value).split('').every(alphabet.contains);
}
