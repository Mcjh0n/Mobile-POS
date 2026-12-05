part of 'pin_screen.dart';

class _PinEntryRow extends StatelessWidget {
  const _PinEntryRow({
    required this.label,
    required this.entered,
    required this.active,
  });

  final String label;
  final int entered;
  final bool active;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ExcludeSemantics(
          excluding: !active,
          child: Text(label, style: active ? AppType.row : AppType.secondary),
        ),
      ),
      PinDots(
        entered: entered,
        label: label,
        semanticsLabel: active ? '$entered of 4 PIN digits entered' : null,
      ),
    ],
  );
}
