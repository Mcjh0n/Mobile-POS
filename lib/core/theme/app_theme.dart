import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class PosStyle {
  static const blue = Color(0xFF1452D4);
  static const navy = Color(0xFF0B2A78);
  static const midnight = Color(0xFF020B24);
  static const background = Color(0xFFF5F7FB);
  static const white = Colors.white;
  static const ink = Color(0xFF111827);
  static const secondary = Color(0xFF374151);
  static const hint = Color(0xFF6B7280);
  static const disabledInk = Color(0xFF4B5563);
  static const chip = Color(0xFFE5E7EB);
  static const chipInk = secondary;
  static const filterInk = secondary;
  static const border = Color(0xFFD1D5DB);
  static const low = Color(0xFF92400E);
  static const lowInk = low;
  static const lowTint = Color(0xFFFEF3C7);
  static const success = Color(0xFF065F46);
  static const successTint = Color(0xFFD1FAE5);
  static const profit = Color(0xFF0F766E);
  static const heroProfit = Color(0xFF5EEAD4);
  static const heroLoss = Color(0xFFFFB4AB);
  static const error = Color(0xFF991B1B);
  static const errorTint = Color(0xFFFEE2E2);
  static const headerText = white;
  static const glass = Color(0x29FFFFFF);
  static const blueTint = Color(0xFFE4EDFF);
  static const settingsIconTint = Color(0xFFEEF2FF);
  static const circles = Color(0x18FFFFFF);
  static const small = 8.0;
  static const ring = 4.0;
  static const gap = 12.0;
  static const inset = 16.0;
  static const roomy = 24.0;
  static const sectionGap = 32.0;
  static const formGap = 20.0;
  static const target = 48.0;
  static const rowHeight = 56.0;
  static const center = 64.0;
  static const navHeight = 64.0;
  static const smallIcon = 16.0;
  static const cardRadius = BorderRadius.all(Radius.circular(28));
  static const pill = BorderRadius.all(Radius.circular(32));
  static const headerRadius = BorderRadius.vertical(
    bottom: Radius.circular(32),
  );
  static const sheetRadius = BorderRadius.vertical(top: Radius.circular(28));
  static const page = EdgeInsets.all(inset);
  static const shadow = [
    BoxShadow(color: Color(0x13020B24), blurRadius: 22, offset: Offset(0, 6)),
  ];
  static const gradient = LinearGradient(
    colors: [navy, midnight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const family = 'PosRoboto';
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

Widget clampPosTextScaling(BuildContext context, Widget? child) =>
    MediaQuery.withClampedTextScaling(
      minScaleFactor: 1,
      maxScaleFactor: 1.3,
      child: child ?? const SizedBox.shrink(),
    );

String posCount(int count, String noun) =>
    '$count $noun${count == 1 ? '' : 's'}';

class PosLabeledMoney extends StatelessWidget {
  const PosLabeledMoney(this.label, this.amount, {super.key});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: label,
      children: [TextSpan(text: amount, style: PosStyle.inlineMoney)],
    ),
    style: PosStyle.subtitle,
  );
}

class PosMoneyRow extends StatelessWidget {
  const PosMoneyRow({
    super.key,
    required this.label,
    required this.amount,
    this.grand = false,
  });
  final String label;
  final String amount;
  final bool grand;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: PosStyle.rowHeight),
    child: Row(
      children: [
        Expanded(child: Text(label, style: PosStyle.subtitle)),
        const SizedBox(width: PosStyle.small),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              amount,
              textAlign: TextAlign.end,
              style: grand ? PosStyle.grandTotal : PosStyle.money,
            ),
          ),
        ),
      ],
    ),
  );
}

Future<T?> showPosSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .85,
    ),
    sheetAnimationStyle: const AnimationStyle(
      duration: PosStyle.transition,
      reverseDuration: PosStyle.transition,
    ),
    builder: (context) => SafeArea(top: false, child: builder(context)),
  );
}

Future<T?> showPosDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showDialog<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    builder: (context) => LayoutBuilder(
      builder: (_, constraints) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: constraints.maxHeight * .85),
          child: builder(context),
        ),
      ),
    ),
  );
}

class _PosPageTransition extends PageTransitionsBuilder {
  const _PosPageTransition();

  @override
  Duration get transitionDuration => PosStyle.transition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(opacity: animation, child: child);
  }
}

class PosHeader extends StatelessWidget {
  const PosHeader({
    super.key,
    required this.shop,
    this.user,
    this.onAlerts,
    this.action,
    this.bottom,
    this.full = true,
  });

  final String shop;
  final String? user;
  final VoidCallback? onAlerts;
  final Widget? action;
  final Widget? bottom;
  final bool full;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: PosStyle.overlay,
    child: ClipRRect(
      borderRadius: PosStyle.headerRadius,
      child: CustomPaint(
        painter: const _HeaderCircles(),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: full
                ? PosStyle.page
                : EdgeInsets.symmetric(
                    horizontal: PosStyle.inset,
                    vertical: bottom == null ? PosStyle.ring : PosStyle.inset,
                  ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (full)
                      Container(
                        width: PosStyle.target,
                        height: PosStyle.target,
                        decoration: const BoxDecoration(
                          color: PosStyle.glass,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          shop.trim().isEmpty
                              ? 'P'
                              : shop.trim().characters.first.toUpperCase(),
                          maxLines: 1,
                          style: PosStyle.cardTitle.copyWith(
                            color: PosStyle.white,
                          ),
                        ),
                      ),
                    if (full) const SizedBox(width: PosStyle.gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user == null
                                ? shop
                                : full
                                ? 'Hi, $user!'
                                : 'Hi, $user! · $shop',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (full ? PosStyle.greeting : PosStyle.rowTitle)
                                    .copyWith(color: PosStyle.white),
                          ),
                          if (user != null && full)
                            Text(
                              shop,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: PosStyle.body.copyWith(
                                color: PosStyle.headerText,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (onAlerts != null)
                      IconButton(
                        tooltip: 'Low stock alerts',
                        onPressed: onAlerts,
                        style: IconButton.styleFrom(
                          backgroundColor: PosStyle.glass,
                          foregroundColor: PosStyle.white,
                          minimumSize: const Size.square(PosStyle.target),
                        ),
                        icon: const Icon(Icons.notifications_none_outlined),
                      ),
                    ?action,
                  ],
                ),
                if (bottom != null) ...[
                  const SizedBox(height: PosStyle.gap),
                  bottom!,
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

EdgeInsets posPagePadding(
  BuildContext context, {
  bool includeBottomNav = true,
}) => EdgeInsets.fromLTRB(
  PosStyle.inset,
  PosStyle.inset,
  PosStyle.inset,
  (includeBottomNav ? PosStyle.navHeight + PosStyle.inset : PosStyle.inset) +
      MediaQuery.viewPaddingOf(context).bottom,
);

class PosFilter extends StatelessWidget {
  const PosFilter(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
    this.icon,
    this.compact = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PosStyle.white : PosStyle.filterInk;
    final glyph = selected ? Icons.check : icon;
    final background = selected ? PosStyle.blue : PosStyle.white;
    return Semantics(
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: PosStyle.pill,
          child: Container(
            constraints: BoxConstraints(
              minWidth: compact ? PosStyle.target : 44,
              minHeight: compact ? PosStyle.target : 44,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? PosStyle.ring : PosStyle.gap,
              vertical: compact ? PosStyle.ring : PosStyle.small,
            ),
            decoration: BoxDecoration(
              color: background,
              border: Border.all(
                color: selected ? PosStyle.blue : PosStyle.border,
              ),
              borderRadius: PosStyle.pill,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (glyph != null) ...[
                  Icon(glyph, size: compact ? 16 : 24, color: color),
                  SizedBox(width: compact ? PosStyle.ring : PosStyle.small),
                ],
                Text(label, style: PosStyle.chipText.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PosIconAction extends StatelessWidget {
  const PosIconAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.size = PosStyle.target,
    this.shape = const CircleBorder(),
    this.outlineColor,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool filled;
  final double size;
  final OutlinedBorder shape;
  final Color? outlineColor;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    button: true,
    enabled: onPressed != null,
    child: ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: IconButton(
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            minimumSize: Size.square(size),
            fixedSize: Size.square(size),
            padding: EdgeInsets.zero,
            shape: shape,
            foregroundColor: filled ? PosStyle.white : PosStyle.blue,
            backgroundColor: filled ? PosStyle.blue : PosStyle.white,
            side: BorderSide(color: outlineColor ?? PosStyle.blue, width: 1),
          ),
          icon: Icon(icon, size: 24),
        ),
      ),
    ),
  );
}

class _HeaderCircles extends CustomPainter {
  const _HeaderCircles();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(PosStyle.blue, BlendMode.src);
    final paint = Paint()
      ..color = PosStyle.circles
      ..style = PaintingStyle.stroke;
    for (var x = -12.0; x < size.width + 40; x += 46) {
      for (var y = 0.0; y < size.height + 40; y += 46) {
        canvas.drawCircle(Offset(x, y), 31, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HeaderCircles oldDelegate) => false;
}

class PosSurface extends StatelessWidget {
  const PosSurface({
    super.key,
    required this.child,
    this.hero = false,
    this.padding = PosStyle.page,
  });

  final Widget child;
  final bool hero;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: hero ? null : PosStyle.white,
      gradient: hero ? PosStyle.gradient : null,
      borderRadius: PosStyle.cardRadius,
      boxShadow: PosStyle.shadow,
    ),
    child: Material(
      type: MaterialType.transparency,
      borderRadius: PosStyle.cardRadius,
      child: Padding(
        padding: padding,
        child: hero
            ? DefaultTextStyle.merge(
                style: const TextStyle(color: PosStyle.white),
                child: child,
              )
            : child,
      ),
    ),
  );
}

enum PosTone { neutral, low, success, error }

class PosChip extends StatelessWidget {
  const PosChip(
    this.label, {
    super.key,
    this.icon,
    this.tone = PosTone.neutral,
    this.uppercase = false,
    this.isMoney = false,
  });

  final String label;
  final IconData? icon;
  final PosTone tone;
  final bool uppercase;
  final bool isMoney;

  @override
  Widget build(BuildContext context) {
    final text = uppercase ? label.toUpperCase() : label;
    final (background, foreground) = switch (tone) {
      PosTone.neutral => (PosStyle.chip, PosStyle.chipInk),
      PosTone.low => (PosStyle.lowTint, PosStyle.lowInk),
      PosTone.success => (PosStyle.successTint, PosStyle.success),
      PosTone.error => (PosStyle.errorTint, PosStyle.error),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: PosStyle.pill),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PosStyle.gap,
          vertical: PosStyle.small,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              if (icon case final glyph?)
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    glyph,
                    size: PosStyle.smallIcon,
                    color: tone == PosTone.low ? PosStyle.low : foreground,
                  ),
                ),
              TextSpan(text: icon == null ? text : ' $text'),
            ],
          ),
          style: (isMoney ? PosStyle.chipMoney : PosStyle.chipText).copyWith(
            color: foreground,
          ),
        ),
      ),
    );
  }
}

class PosState extends StatelessWidget {
  const PosState(this.message, this.icon, {super.key, this.onRetry});
  final String message;
  final IconData icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: PosStyle.page,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: onRetry == null ? PosStyle.secondary : PosStyle.error,
        ),
        const SizedBox(height: PosStyle.small),
        Text(message, textAlign: TextAlign.center),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

class PosSkeleton extends StatelessWidget {
  const PosSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: ExcludeSemantics(
      child: PosSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final width in [0.7, 0.45, 0.85])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: PosStyle.small),
                child: FractionallySizedBox(
                  widthFactor: width,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: PosStyle.chip,
                      borderRadius: PosStyle.pill,
                    ),
                    child: SizedBox(height: PosStyle.gap),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
