import 'package:flutter/widgets.dart';

/// The settings row stores the POS language and an optional receipt override
/// as a pair. A single code is the original format and follows the POS.
class LanguagePreferences {
  const LanguagePreferences(this.app, this.receipt);

  factory LanguagePreferences.decode(String stored) {
    final parts = stored.split('|');
    return LanguagePreferences(
      AppLanguage.fromCode(parts.first),
      AppLanguage.fromCode(parts.length == 2 ? parts.last : ''),
    );
  }

  final AppLanguage app;
  final AppLanguage receipt;

  String encode() =>
      receipt == AppLanguage.system ? app.code : '${app.code}|${receipt.code}';
}

enum AppLanguage {
  system('system'),
  english('en'),
  filipino('fil');

  const AppLanguage(this.code);

  final String code;

  Locale? get locale => switch (this) {
    AppLanguage.system => null,
    AppLanguage.english => const Locale('en'),
    AppLanguage.filipino => const Locale('fil'),
  };

  static AppLanguage fromCode(String code) => AppLanguage.values.firstWhere(
    (language) => language.code == code,
    orElse: () => AppLanguage.system,
  );
}
