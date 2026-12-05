import 'package:flutter/material.dart';

import '../../../core/utils/app_text.dart';

import '../../../core/config/app_language.dart';
import '../../../core/config/store_template.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_overlays.dart';
import '../../../l10n/generated/app_localizations.dart';

Future<AppLanguage?> showLanguagePreferenceSheet(
  BuildContext context, {
  required AppLanguage selected,
  String? title,
  String? description,
  String? defaultOption,
}) => AppSheet.show<AppLanguage>(
  context,
  title: title ?? appText(context).languageTitle,
  aboveDockedNavigation: true,
  builder: (context) {
    var current = selected;
    return StatefulBuilder(
      builder: (context, setState) {
        final l10n = appText(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (description != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                child: Text(description),
              ),
            RadioGroup<AppLanguage>(
              groupValue: current,
              onChanged: (value) {
                if (value != null) setState(() => current = value);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final language in AppLanguage.values)
                    RadioListTile<AppLanguage>(
                      value: language,
                      title: Text(switch (language) {
                        AppLanguage.system =>
                          defaultOption ?? l10n.languageSystem,
                        AppLanguage.english => l10n.languageEnglish,
                        AppLanguage.filipino => l10n.languageFilipino,
                      }),
                    ),
                ],
              ),
            ),
            AppButtonColumn(
              children: [
                AppButton(
                  label: l10n.apply,
                  onPressed: () => Navigator.pop(context, current),
                ),
                AppButton(
                  label: l10n.cancel,
                  kind: AppButtonKind.text,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ],
        );
      },
    );
  },
);

Future<StoreTemplate?> showStoreTemplateSheet(
  BuildContext context, {
  required StoreTemplate selected,
}) => AppSheet.show<StoreTemplate>(
  context,
  title: appText(context).storeTemplateTitle,
  aboveDockedNavigation: true,
  builder: (context) {
    var current = selected;
    return StatefulBuilder(
      builder: (context, setState) {
        final l10n = appText(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Text(l10n.storeTemplateDescription),
            ),
            RadioGroup<StoreTemplate>(
              groupValue: current,
              onChanged: (value) {
                if (value != null) setState(() => current = value);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final template in StoreTemplate.values)
                    RadioListTile<StoreTemplate>(
                      value: template,
                      title: Text(templateName(l10n, template)),
                      subtitle: Text(
                        l10n.templateCategoryCount(
                          template.categories.length,
                          template.defaultLowStockLevel,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            AppButtonColumn(
              children: [
                AppButton(
                  label: l10n.apply,
                  onPressed: () => Navigator.pop(context, current),
                ),
                AppButton(
                  label: l10n.cancel,
                  kind: AppButtonKind.text,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ],
        );
      },
    );
  },
);

String languageName(AppLocalizations l10n, AppLanguage language) =>
    switch (language) {
      AppLanguage.system => l10n.languageSystem,
      AppLanguage.english => l10n.languageEnglish,
      AppLanguage.filipino => l10n.languageFilipino,
    };

String templateName(AppLocalizations l10n, StoreTemplate template) =>
    switch (template) {
      StoreTemplate.generalRetail => l10n.templateGeneralRetail,
      StoreTemplate.autoMotorParts => l10n.templateAutoMotorParts,
      StoreTemplate.hardware => l10n.templateHardware,
      StoreTemplate.schoolOffice => l10n.templateSchoolOffice,
      StoreTemplate.mobileAccessories => l10n.templateMobileAccessories,
    };
