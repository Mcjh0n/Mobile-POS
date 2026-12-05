import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/config/app_language.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';
import 'package:pos_mobile/l10n/generated/app_localizations.dart';

void main() {
  test('Filipino and English catalogs provide the main navigation labels', () {
    expect(lookupAppLocalizations(const Locale('en')).navHome, 'Home');
    expect(lookupAppLocalizations(const Locale('fil')).navHome, 'Bahay');
    expect(AppLanguage.fromCode('system'), AppLanguage.system);
  });

  test(
    'language preference saves for signed-in staff and preserves its audit key',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      const admin = Session(
        user: LoginUser(1, 'Admin'),
        role: UserRole.admin,
        mustChangePin: false,
      );
      final repository = SettingsRepository(db, () => admin, () {});

      expect(await repository.languagePreference(), AppLanguage.system);
      await repository.saveLanguagePreference(AppLanguage.filipino);
      expect(await repository.languagePreference(), AppLanguage.filipino);
      final audit = await db
          .customSelect(
            'SELECT action, target FROM audit_logs WHERE action = ?',
            variables: const [Variable<String>('language_settings_changed')],
          )
          .getSingle();
      expect(audit.read<String>('action'), 'language_settings_changed');
      expect(audit.read<String>('target'), 'fil');
    },
  );
  test('receipt language saves independently and requires the owner', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var session = const Session(
      user: LoginUser(1, 'Owner'),
      role: UserRole.admin,
      mustChangePin: false,
    );
    final settings = SettingsRepository(db, () => session, () {});

    expect(await settings.receiptLanguagePreference(), AppLanguage.system);
    await settings.saveReceiptLanguagePreference(AppLanguage.filipino);
    expect(await settings.languagePreference(), AppLanguage.system);
    await settings.saveLanguagePreference(AppLanguage.english);
    expect(await settings.languagePreference(), AppLanguage.english);
    expect(await settings.receiptLanguagePreference(), AppLanguage.filipino);

    session = const Session(
      user: LoginUser(2, 'Cashier'),
      role: UserRole.cashier,
      mustChangePin: false,
    );
    await expectLater(
      settings.saveReceiptLanguagePreference(AppLanguage.system),
      throwsA(isA<SettingsException>()),
    );
    expect(await settings.receiptLanguagePreference(), AppLanguage.filipino);
  });
}
