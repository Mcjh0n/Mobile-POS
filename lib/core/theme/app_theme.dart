import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class PosStyle {
  static const blue = Color(0xFF1452D4);
  static const navy = Color(0xFF0B2A78);
  static const midnight = Color(0xFF020B24);
  static const background = Color(0xFFF5F7FB);
  static const white = Colors.white;
  static const ink = Color(0xFF111827);
  static const secondary = Color(0xFF4B5563);
  static const chip = Color(0xFFEEF1F6);
  static const chipInk = Color(0xFF5B6470);
  static const filterInk = Color(0xFF374151);
  static const border = Color(0xFFD1D5DB);
  static const low = Color(0xFFC2410C);
  static const lowInk = Color(0xFFC03F0C);
  static const lowTint = Color(0xFFFFEBD6);
  static const success = Color(0xFF0F766E);
  static const successTint = Color(0xFFCCFBF1);
  static const error = Color(0xFFB91C1C);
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
  static const center = 64.0;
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
  static const greeting = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.12,
  );
  static const section = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.14,
  );
  static const cardTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: ink,
  );
  static const body = TextStyle(fontSize: 14, height: 1.3);
  // An explicit ListTile title style replaces Material's colored default.
  static const rowTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: ink,
  );
  static const subtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: secondary,
  );
  static const overlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );
  static const chipText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.55,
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
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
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
    textTheme: base.textTheme
        .copyWith(
          headlineMedium: PosStyle.greeting,
          headlineSmall: PosStyle.section,
          titleLarge: PosStyle.cardTitle,
          titleMedium: PosStyle.cardTitle,
          bodyMedium: PosStyle.body,
          labelLarge: PosStyle.body.copyWith(fontWeight: FontWeight.w700),
          labelSmall: PosStyle.chipText,
        )
        .apply(bodyColor: PosStyle.ink, displayColor: PosStyle.ink),
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: PosStyle.overlay,
      backgroundColor: PosStyle.blue,
      foregroundColor: PosStyle.white,
      scrolledUnderElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: PosStyle.headerRadius),
    ),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: PosStyle.rowTitle,
      subtitleTextStyle: PosStyle.subtitle,
    ),
    popupMenuTheme: const PopupMenuThemeData(textStyle: PosStyle.rowTitle),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: PosStyle.navy,
      contentTextStyle: TextStyle(color: PosStyle.white, fontSize: 14),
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
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: PosStyle.white,
      contentPadding: EdgeInsets.symmetric(
        horizontal: PosStyle.inset,
        vertical: PosStyle.gap,
      ),
      border: OutlineInputBorder(
        borderRadius: PosStyle.cardRadius,
        borderSide: BorderSide(color: PosStyle.chip),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: PosStyle.cardRadius,
        borderSide: BorderSide(color: PosStyle.chip),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: PosStyle.cardRadius,
        borderSide: BorderSide(color: PosStyle.blue, width: 2),
      ),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: buttonSize),
    ),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: PosStyle.cardRadius),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: PosStyle.chip,
      selectedColor: PosStyle.blueTint,
      labelStyle: PosStyle.chipText,
      shape: StadiumBorder(),
      side: BorderSide.none,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: PosStyle.background,
      shape: RoundedRectangleBorder(borderRadius: PosStyle.sheetRadius),
    ),
  );
}

String posCount(int count, String noun) =>
    '$count $noun${count == 1 ? '' : 's'}';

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
    this.full = true,
  });

  final String shop;
  final String? user;
  final VoidCallback? onAlerts;
  final Widget? action;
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
                : const EdgeInsets.symmetric(
                    horizontal: PosStyle.inset,
                    vertical: PosStyle.ring,
                  ),
            child: Row(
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
                      style: PosStyle.cardTitle.copyWith(color: PosStyle.white),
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
                        style: (full ? PosStyle.greeting : PosStyle.rowTitle)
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
          ),
        ),
      ),
    ),
  );
}

EdgeInsets posPagePadding(BuildContext context) => EdgeInsets.fromLTRB(
  PosStyle.inset,
  PosStyle.inset,
  PosStyle.inset,
  PosStyle.center + PosStyle.roomy + MediaQuery.viewPaddingOf(context).bottom,
);

class PosFilter extends StatelessWidget {
  const PosFilter(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PosStyle.white : PosStyle.filterInk;
    final style = OutlinedButton.styleFrom(
      backgroundColor: selected ? PosStyle.blue : PosStyle.white,
      foregroundColor: color,
      side: BorderSide(color: selected ? PosStyle.blue : PosStyle.border),
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(
        horizontal: PosStyle.gap,
        vertical: PosStyle.small,
      ),
    );
    final glyph = selected ? Icons.check : icon;
    return Semantics(
      selected: selected,
      child: glyph == null
          ? OutlinedButton(onPressed: onTap, style: style, child: Text(label))
          : OutlinedButton.icon(
              onPressed: onTap,
              style: style,
              icon: Icon(glyph),
              label: Text(label),
            ),
    );
  }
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
    this.uppercase = true,
  });

  final String label;
  final IconData? icon;
  final PosTone tone;
  final bool uppercase;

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
          style: PosStyle.chipText.copyWith(color: foreground),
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
