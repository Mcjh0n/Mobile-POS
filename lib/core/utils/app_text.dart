import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';

AppLocalizations appText(BuildContext context) =>
    Localizations.of<AppLocalizations>(context, AppLocalizations) ??
    lookupAppLocalizations(const Locale('en'));
