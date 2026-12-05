import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Widget text and accessibility arguments are presentation boundaries. Routes,
// SQL, stored identifiers and merchant values do not need catalog entries.
final _copyArguments = RegExp(
  r'''\b(?:(?:Text(?:\.rich)?|TextSpan|TextCellValue|PosState|PosLabeledMoney|PosChip|_fieldLabel|_sectionHeader)\s*\(\s*|(?:label|labelText|hint|hintText|helper|helperText|errorText|actionLabel|semanticsLabel|semanticLabel|tooltip|message|title|subtitle|dialogTitle|description)\s*:\s*)(?:const\s+)?(r?)(['"])((?:\\.|(?!\2)[^\\])*)\2''',
);
final _words = RegExp(r'[a-zA-Z]{2,}');
final _interpolation = RegExp(r'\$\{[^}]*\}|\$[a-zA-Z_]\w*');
final _notation = RegExp(r'^(?:P[\d,.]+|\d+ mm|PIN)$');

bool _looksLikeCopy(String literal) {
  final text = literal.replaceAll(_interpolation, '').trim();
  return _words.hasMatch(text) && !_notation.hasMatch(text);
}

Iterable<RegExpMatch> _findCopy(String source) => _copyArguments
    .allMatches(source)
    .where((match) => _looksLikeCopy(match.group(3)!));

void main() {
  test('detects hardcoded widget copy and accessibility labels', () {
    expect(
      _findCopy(r"""
        Text('Save changes');
        Text('Receipt #${sale.id}');
        IconButton(tooltip: 'Scan item', onPressed: null);
        Semantics(label: 'Loading inventory');
        Text(shop.name);
        Text('$date · $cashier');
        Text('58 mm');
      """).map((match) => match.group(3)),
      [
        'Save changes',
        r'Receipt #${sale.id}',
        'Scan item',
        'Loading inventory',
      ],
    );
  });

  test('production widget copy comes from the text catalog', () {
    const debugOnly = {'lib/debug/design_gallery.dart'};
    final failures = <String>[];
    for (final entry in Directory('lib').listSync(recursive: true)) {
      if (entry is! File || !entry.path.endsWith('.dart')) continue;
      final path = entry.path.replaceAll('\\', '/');
      if (path.startsWith('lib/l10n/') ||
          path.endsWith('.g.dart') ||
          debugOnly.contains(path)) {
        continue;
      }
      final source = entry.readAsStringSync();
      for (final match in _findCopy(source)) {
        final line =
            '\n'
                .allMatches(source)
                .takeWhile((newline) => newline.start < match.start)
                .length +
            1;
        failures.add('$path:$line: ${match.group(3)}');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('the English and Filipino catalogs have the same message keys', () {
    Iterable<String> keys(String locale) => (jsonDecode(
      File('lib/l10n/arb/app_$locale.arb').readAsStringSync(),
    ) as Map<String, dynamic>).keys.where((key) => !key.startsWith('@'));
    expect(keys('fil'), unorderedEquals(keys('en')));
  });
}
