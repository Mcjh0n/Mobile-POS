import '../../inventory/domain/product.dart';

/// Percent values use hundredths of a percent. Fixed values use centavos.
final class ItemDiscount {
  const ItemDiscount(this.percent, this.value, {this.reason});
  final bool percent;
  final int value;
  final String? reason;
  static const reasons = ['Suki', 'Senior/PWD', 'Damaged box', 'Bulk', 'Other'];

  /// Round the typed amount once, before doing any line arithmetic.
  static int? parseValue(String input) {
    final match = RegExp(r'^(\d*)(?:\.(\d*))?$').firstMatch(input.trim());
    if (match == null) return null;
    final whole = match[1]!;
    final fraction = match[2] ?? '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    final digits = fraction.padRight(3, '0');
    final cents =
        BigInt.parse(
          '${whole.isEmpty ? '0' : whole}${digits.substring(0, 2)}',
        ) +
        (digits.codeUnitAt(2) >= 53 ? BigInt.one : BigInt.zero);
    return cents.isValidInt ? cents.toInt() : null;
  }

  int amount(int gross) => percent
      ? ((BigInt.from(gross) * BigInt.from(value) + BigInt.from(5000)) ~/
                BigInt.from(10000))
            .toInt()
      : value;

  bool valid(int gross) =>
      value > 0 &&
      (percent ? value <= 10000 : value <= gross) &&
      (reason == null || reasons.contains(reason));

  bool withinLimit(int gross, int limit) =>
      limit > 0 &&
      (percent
          ? value <= limit * 100
          : BigInt.from(value) * BigInt.from(100) <=
                BigInt.from(gross) * BigInt.from(limit));

  String get rate => pesoInput(value).replaceFirst(RegExp(r'\.?0+$'), '');
  String get label =>
      percent ? '$rate%' : pesos(value).replaceFirst(RegExp(r'\.00$'), '');
  String get description =>
      'Disc${percent ? ' $rate%' : ''}${reason == null ? '' : ' ($reason)'}';
}
