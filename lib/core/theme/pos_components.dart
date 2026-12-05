part of 'app_theme.dart';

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
          TextButton(
            onPressed: onRetry,
            child: Text(appText(context).saleRetry),
          ),
      ],
    ),
  );
}

class PosSkeleton extends StatelessWidget {
  const PosSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: appText(context).commonLoading,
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
