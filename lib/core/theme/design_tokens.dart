import 'package:flutter/material.dart';

abstract final class AppColors {
  static const brand = Color(0xFF1452D4);
  static const navy = Color(0xFF0B2A78);
  static const midnight = Color(0xFF030B24);
  static const background = Color(0xFFF5F7FB);
  static const surface = Colors.white;
  static const border = Color(0xFFD5DAE3);
  static const text = Color(0xFF111827);
  static const secondary = Color(0xFF4B5563);
  static const success = Color(0xFF065F46);
  static const successSurface = Color(0xFFD1FAE5);
  static const warning = Color(0xFF92400E);
  static const warningSurface = Color(0xFFFEF3C7);
  static const danger = Color(0xFF991B1B);
  static const dangerSurface = Color(0xFFFEE2E2);
  static const info = Color(0xFF1E3A8A);
  static const infoSurface = Color(0xFFDBEAFE);
  static const moneyNetSalesDark = Color(0xFF93C5FD);
  static const moneyNetSalesLight = Color(0xFF1E3A8A);
  static const moneyProfitDark = Color(0xFF6EE7B7);
  static const moneyProfitLight = Color(0xFF065F46);
  static const moneyExpenseDark = Color(0xFFFCA5A5);
  static const moneyExpenseLight = Color(0xFF991B1B);
  static const moneyNeutralDark = Colors.white;
  static const moneyNeutralLight = Color(0xFF111827);
  static const transparent = Colors.transparent;
  static const scannerBackdrop = Color(0xFF000000);
  static const scannerOnBackdrop = Color(0xFFFFFFFF);
  static const scannerMutedOnBackdrop = Color(0xB3FFFFFF);
  static const scannerCardBackdrop = Color(0x8A000000);
  static const scannerStrongBackdrop = Color(0xDE000000);
  static const receiptPaperMuted = Color(0xFFF3F4F6);
  static const auditOrange = Color(0xFF9A3412);
  static const auditOrangeTint = Color(0xFFFFEDD5);
  static const auditPurple = Color(0xFF6B21A8);
  static const auditPurpleTint = Color(0xFFF3E8FF);
  static const auditBorder = Color(0xFFDCE3EF);
  static const navShadow = Color(0x24020B24);

  static const hero = LinearGradient(
    colors: [navy, midnight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const heroShadow = [
    BoxShadow(color: Color(0x13030B24), blurRadius: 22, offset: Offset(0, 6)),
  ];

  static Color disabledOn(Color surface) =>
      Color.alphaBlend(secondary.withValues(alpha: .08), surface);
  static Color pressed(Color foreground) => foreground.withValues(alpha: .12);
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const icon = 24.0;
  static const target = 48.0;
  static const segmentInset = 2.0;
  static const largeTarget = 56.0;
  static const keypadKey = 72.0;
  static const compactKeypadKey = 62.0;
  static const accountChip = 72.0;
  static const authMaxWidth = 412.0;
  static const cashButton = 60.0;
  static const nav = 64.0;
  static const pinDot = 18.0;
  static const outline = 1.0;
  static const sheetLimit = .85;
  static const registerCompactHeight = 320.0;
  static const card = BorderRadius.all(Radius.circular(20));
  static const productCardPadding = 14.0;
  static const sheet = BorderRadius.vertical(top: Radius.circular(28));
  static const pill = BorderRadius.all(Radius.circular(999));
  static const page = EdgeInsets.all(lg);
}

abstract final class AppType {
  static const family = 'PosRoboto';
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation.weight(500)],
    letterSpacing: 0,
    height: 1.3,
  );
  static const row = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation.weight(700)],
    letterSpacing: 0,
    height: 1.3,
  );
  static final secondary = body.copyWith(
    fontSize: 14,
    color: AppColors.secondary,
  );
  static final section = row.copyWith(fontSize: 18);
  static final title = row.copyWith(fontSize: 22);
  static const display = TextStyle(
    fontFamily: family,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: 0,
    height: 1.2,
  );
  static const button = row;
  static final chip = row.copyWith(fontSize: 14);
  static final money = display.copyWith(
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static final recoveryCode = row.copyWith(
    fontFamily: 'monospace',
    fontVariations: const [],
    fontSize: 22,
  );
}
