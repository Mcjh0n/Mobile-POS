part of 'app_theme.dart';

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
