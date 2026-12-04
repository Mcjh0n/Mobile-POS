String pesos(int centavos) {
  final digits = centavos.toString().replaceFirst('-', '').padLeft(3, '0');
  final whole = digits
      .substring(0, digits.length - 2)
      .replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (match) => '${match[0]},');
  return '${centavos < 0 ? '-' : ''}P$whole.${digits.substring(digits.length - 2)}';
}
