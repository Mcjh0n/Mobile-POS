import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.entered,
    this.label = 'PIN',
    this.semanticsLabel,
    this.error = false,
  });

  final int entered;
  final String label;
  final String? semanticsLabel;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error
        ? AppColors.danger
        : Theme.of(context).colorScheme.primary;
    return Semantics(
      label: semanticsLabel ?? label,
      value: semanticsLabel == null
          ? '${entered.clamp(0, 4)} of 4 digits entered'
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpace.md,
        children: List.generate(
          4,
          (index) => SizedBox.square(
            dimension: AppSpace.pinDot,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: index < entered ? color : AppColors.surface,
                border: Border.all(color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
