import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../../../l10n/generated/app_localizations.dart';

part 'audit_log_catalog.part.dart';
part 'audit_log_state.part.dart';
part 'audit_log_page.part.dart';
part 'audit_log_filter_widgets.part.dart';
part 'audit_log_feed_widgets.part.dart';
part 'audit_log_detail_widgets.part.dart';
part 'audit_log_filter_sheets.part.dart';
part 'audit_log_categories.part.dart';
