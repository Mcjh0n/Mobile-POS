import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_tokens.dart';
import '../utils/app_text.dart';

part 'pos_theme_helpers.dart';
part 'pos_header.dart';
part 'pos_components.dart';

abstract final class PosStyle {
  static const blue = AppColors.brand;
  static const navy = AppColors.navy;
  static const midnight = Color(0xFF020B24);
  static const background = AppColors.background;
  static const white = AppColors.surface;
  static const ink = AppColors.text;
  static const secondary = Color(0xFF374151);
  static const hint = Color(0xFF6B7280);
  static const disabledInk = AppColors.secondary;
  static const chip = Color(0xFFE5E7EB);
  static const chipInk = secondary;
  static const filterInk = secondary;
  static const border = Color(0xFFD1D5DB);
  static const low = AppColors.warning;
  static const lowInk = low;
  static const lowTint = AppColors.warningSurface;
  static const success = AppColors.success;
  static const successTint = AppColors.successSurface;
  static const profit = AppColors.moneyProfitLight;
  static const heroProfit = AppColors.moneyProfitDark;
  static const heroLoss = AppColors.moneyExpenseDark;
  static const error = AppColors.danger;
  static const errorTint = AppColors.dangerSurface;
  static const headerText = white;
  static const glass = Color(0x29FFFFFF);
  static const blueTint = Color(0xFFE4EDFF);
  static const settingsIconTint = Color(0xFFEEF2FF);
  static const circles = Color(0x18FFFFFF);
  static const transparent = AppColors.transparent;
  static const scannerBackdrop = AppColors.scannerBackdrop;
  static const scannerOnBackdrop = AppColors.scannerOnBackdrop;
  static const scannerMutedOnBackdrop = AppColors.scannerMutedOnBackdrop;
  static const scannerCardBackdrop = AppColors.scannerCardBackdrop;
  static const scannerStrongBackdrop = AppColors.scannerStrongBackdrop;
  static const receiptPaperMuted = AppColors.receiptPaperMuted;
  static const auditOrange = AppColors.auditOrange;
  static const auditOrangeTint = AppColors.auditOrangeTint;
  static const auditPurple = AppColors.auditPurple;
  static const auditPurpleTint = AppColors.auditPurpleTint;
  static const auditBorder = AppColors.auditBorder;
  static const navShadow = AppColors.navShadow;
  static const small = AppSpace.sm;
  static const zero = 0.0;
  static const ring = AppSpace.xs;
  static const gap = AppSpace.md;
  static const inset = AppSpace.lg;
  static const roomy = AppSpace.xl;
  static const sectionGap = AppSpace.xxl;
  static const formGap = 20.0;
  static const target = AppSpace.target;
  static const rowHeight = 56.0;
  static const center = 64.0;
  static const navHeight = AppSpace.nav;
  static const smallIcon = 16.0;
  static const cardRadius = BorderRadius.all(Radius.circular(28));
  static const pill = BorderRadius.all(Radius.circular(32));
  static const headerRadius = BorderRadius.vertical(
    bottom: Radius.circular(32),
  );
  static const sheetRadius = BorderRadius.vertical(top: Radius.circular(28));
  static const page = AppSpace.page;
  static const shadow = [
    BoxShadow(color: Color(0x13020B24), blurRadius: 22, offset: Offset(0, 6)),
  ];
  static const gradient = LinearGradient(
    colors: [navy, midnight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const family = AppType.family;
  static const greeting = TextStyle(
    fontFamily: family,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: 0,
    height: 1.3,
  );
  static const section = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: 0,
    height: 1.3,
  );
  static const cardTitle = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: 0,
    height: 1.3,
    color: ink,
  );
  static const rowTitle = cardTitle;
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation.weight(500)],
    letterSpacing: 0,
    height: 1.35,
  );
  static const subtitle = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation.weight(500)],
    letterSpacing: 0,
    height: 1.35,
    color: secondary,
  );
  static const button = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: 0,
    height: 1.3,
  );
  static const input = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation.weight(500)],
    letterSpacing: 0,
    height: 1.35,
  );
  static const pinDigit = TextStyle(
    fontFamily: family,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: 0,
    height: 1.3,
  );
  static const money = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: 0,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static final grandTotal = money.copyWith(fontSize: 28);
  static final heroTotal = grandTotal.copyWith(color: white);
  static final inlineMoney = money.copyWith(fontSize: 15, color: ink);
  static final chipMoney = money.copyWith(fontSize: 14);
  static final productPrice = money.copyWith(fontSize: 20);
  static final hintText = body.copyWith(color: hint);
  static final fieldLabel = body.copyWith(color: secondary);
  static final errorText = body.copyWith(color: error);
  static final sectionLabel = chipText.copyWith(
    color: secondary,
    letterSpacing: 0,
  );
  static final chartLabel = subtitle.copyWith(
    fontSize: 14,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static final chartMoney = chipMoney.copyWith(color: secondary);
  static final navLabel = chipText.copyWith(
    letterSpacing: 0,
    fontVariations: const [FontVariation.weight(700), FontVariation.width(85)],
  );
  static const overlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: white,
    systemNavigationBarDividerColor: white,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );
  static const chipText = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: .15,
    height: 1.3,
  );
  static const transition = Duration(milliseconds: 150);
}

ThemeData buildAppTheme() {
  final colors = ColorScheme.fromSeed(seedColor: PosStyle.blue).copyWith(
    primary: PosStyle.blue,
    onPrimary: PosStyle.white,
    surface: PosStyle.white,
    onSurface: PosStyle.ink,
    onSurfaceVariant: PosStyle.secondary,
    error: PosStyle.error,
    errorContainer: PosStyle.errorTint,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: PosStyle.family,
  );
  const buttonSize = Size(PosStyle.target, PosStyle.target);
  return base.copyWith(
    scaffoldBackgroundColor: PosStyle.background,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _PosPageTransition(),
      },
    ),
    textTheme:
        const TextTheme(
              displayLarge: PosStyle.greeting,
              displayMedium: PosStyle.greeting,
              displaySmall: PosStyle.greeting,
              headlineLarge: PosStyle.greeting,
              headlineMedium: PosStyle.greeting,
              headlineSmall: PosStyle.greeting,
              titleLarge: PosStyle.section,
              titleMedium: PosStyle.rowTitle,
              titleSmall: PosStyle.rowTitle,
              bodyLarge: PosStyle.input,
              bodyMedium: PosStyle.body,
              bodySmall: PosStyle.subtitle,
              labelLarge: PosStyle.button,
              labelMedium: PosStyle.body,
              labelSmall: PosStyle.chipText,
            )
            .apply(bodyColor: PosStyle.ink, displayColor: PosStyle.ink)
            .copyWith(bodySmall: PosStyle.subtitle),
    appBarTheme: AppBarTheme(
      systemOverlayStyle: PosStyle.overlay,
      backgroundColor: PosStyle.blue,
      foregroundColor: PosStyle.white,
      titleTextStyle: PosStyle.rowTitle.copyWith(color: PosStyle.white),
      scrolledUnderElevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: PosStyle.headerRadius),
    ),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: PosStyle.rowTitle,
      subtitleTextStyle: PosStyle.subtitle,
      minTileHeight: PosStyle.rowHeight,
    ),
    popupMenuTheme: const PopupMenuThemeData(textStyle: PosStyle.rowTitle),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: PosStyle.navy,
      contentTextStyle: PosStyle.body.copyWith(color: PosStyle.white),
      actionTextColor: PosStyle.white,
    ),
    cardTheme: const CardThemeData(
      color: PosStyle.white,
      surfaceTintColor: PosStyle.white,
      elevation: 1,
      shadowColor: PosStyle.midnight,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: PosStyle.cardRadius),
    ),
    inputDecorationTheme: InputDecorationTheme(
      constraints: const BoxConstraints(minHeight: PosStyle.target),
      labelStyle: PosStyle.fieldLabel,
      floatingLabelStyle: PosStyle.fieldLabel,
      hintStyle: PosStyle.hintText,
      helperStyle: PosStyle.subtitle,
      errorStyle: PosStyle.errorText,
      counterStyle: PosStyle.subtitle,
      filled: true,
      fillColor: PosStyle.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: PosStyle.inset,
        vertical: PosStyle.gap,
      ),
      border: const OutlineInputBorder(
        borderRadius: PosStyle.cardRadius,
        borderSide: BorderSide(color: PosStyle.chip),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: PosStyle.cardRadius,
        borderSide: BorderSide(color: PosStyle.chip),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: PosStyle.cardRadius,
        borderSide: BorderSide(color: PosStyle.blue, width: 2),
      ),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: PosStyle.button,
        disabledForegroundColor: PosStyle.disabledInk,
        disabledBackgroundColor: PosStyle.chip,
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: PosStyle.button,
        disabledForegroundColor: PosStyle.disabledInk,
        disabledBackgroundColor: PosStyle.chip,
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: PosStyle.button,
        disabledForegroundColor: PosStyle.disabledInk,
        disabledBackgroundColor: PosStyle.chip,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? PosStyle.disabledInk
              : null,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: const WidgetStatePropertyAll(PosStyle.button),
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? PosStyle.disabledInk
              : states.contains(WidgetState.selected)
              ? PosStyle.blue
              : PosStyle.ink,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? PosStyle.chip
              : states.contains(WidgetState.selected)
              ? PosStyle.blueTint
              : PosStyle.white,
        ),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      dayForegroundColor: _calendarForeground,
      yearForegroundColor: _calendarForeground,
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? PosStyle.white
            : PosStyle.blue,
      ),
      weekdayStyle: PosStyle.subtitle,
    ),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: PosStyle.cardRadius),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: PosStyle.white,
      selectedColor: PosStyle.blue,
      labelStyle: PosStyle.chipText.copyWith(color: PosStyle.ink),
      shape: StadiumBorder(),
      side: BorderSide(color: Color(0xFF9CA3AF)),
      checkmarkColor: PosStyle.white,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: PosStyle.background,
      shape: RoundedRectangleBorder(borderRadius: PosStyle.sheetRadius),
    ),
  );
}

final WidgetStateProperty<Color?> _calendarForeground =
    WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return PosStyle.white;
      if (states.contains(WidgetState.disabled)) return PosStyle.disabledInk;
      return PosStyle.ink;
    });
