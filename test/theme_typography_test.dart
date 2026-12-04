import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';

void main() {
  test(
    'screen styles outside the theme do not use tiny text or wide tracking',
    () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>();
      final overrides = RegExp(
        r'\b(fontSize|letterSpacing)\s*:\s*(-?(?:\d+(?:\.\d*)?|\.\d+))',
      );
      final violations = <String>[];
      for (final file
          in (files.toList()..sort((a, b) => a.path.compareTo(b.path)))) {
        final path = file.path.replaceAll('\\', '/');
        if (!path.endsWith('.dart') || path.startsWith('lib/core/theme/')) {
          continue;
        }
        final lines = file.readAsLinesSync();
        for (final (index, line) in lines.indexed) {
          for (final match in overrides.allMatches(line)) {
            final property = match[1]!;
            final value = double.parse(match[2]!);
            if ((property == 'fontSize' && value < 14) ||
                (property == 'letterSpacing' && value > .5)) {
              violations.add('$path:${index + 1} uses $property $value');
            }
          }
        }
      }
      expect(violations, isEmpty);
    },
  );

  test('screens use theme colors and spacing tokens', () {
    final files = Directory('lib').listSync(recursive: true).whereType<File>();
    final rawColors = RegExp(
      r'\bColors\.[A-Za-z_]\w*|\bColor\s*\(\s*0x[\da-fA-F]+',
    );
    final edgeInsets = RegExp(
      r'EdgeInsets\.(?:all|only|symmetric|fromLTRB)\s*\(([^)]*)\)',
      dotAll: true,
    );
    final rawSpacing = RegExp(
      r'(?:^|[:,(])\s*(?:[1-9]\d*(?:\.\d*)?|\.\d+)\s*(?=,|$|\))',
    );
    final violations = <String>[];

    for (final file in files) {
      final path = file.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || path.startsWith('lib/core/theme/')) {
        continue;
      }
      final source = file.readAsStringSync();
      for (final match in rawColors.allMatches(source)) {
        final line = source.substring(0, match.start).split('\n').length;
        violations.add('$path:$line uses a raw color');
      }
      for (final match in edgeInsets.allMatches(source)) {
        if (rawSpacing.hasMatch(match.group(1)!)) {
          final line = source.substring(0, match.start).split('\n').length;
          violations.add('$path:$line uses raw spacing');
        }
      }
    }

    expect(violations, isEmpty);
  });

  test('shared labels and status colors each meet 4.5 to 1 contrast', () {
    double ratio(Color a, Color b) {
      final lum = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (lum.last + .05) / (lum.first + .05);
    }

    final theme = buildAppTheme();
    final disabled = theme.filledButtonTheme.style!;
    expect(
      disabled.foregroundColor!.resolve({WidgetState.disabled}),
      PosStyle.disabledInk,
    );
    expect(
      disabled.backgroundColor!.resolve({WidgetState.disabled}),
      PosStyle.chip,
    );
    for (final (foreground, background) in [
      (PosStyle.ink, PosStyle.background),
      (PosStyle.secondary, PosStyle.background),
      (PosStyle.hint, PosStyle.white),
      (PosStyle.disabledInk, PosStyle.chip),
      (PosStyle.white, PosStyle.blue),
      (PosStyle.white, PosStyle.navy),
      (PosStyle.success, PosStyle.successTint),
      (PosStyle.lowInk, PosStyle.lowTint),
      (PosStyle.error, PosStyle.errorTint),
      (PosStyle.chipInk, PosStyle.chip),
    ]) {
      expect(ratio(foreground, background), greaterThanOrEqualTo(4.5));
    }
  });
}
