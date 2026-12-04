import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

enum AppButtonKind { primary, secondary, text, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.icon,
    this.large = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final IconData? icon;
  final bool large;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).colorScheme.primary;
    final filled =
        kind == AppButtonKind.primary || kind == AppButtonKind.danger;
    final foreground = filled ? AppColors.surface : brand;
    final callback = loading ? null : onPressed;
    final style = ButtonStyle(
      textStyle: const WidgetStatePropertyAll(AppType.button),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppSpace.pill),
      ),
      minimumSize: WidgetStatePropertyAll(
        Size(AppSpace.target, large ? AppSpace.largeTarget : AppSpace.target),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.sm),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? AppColors.secondary
            : foreground,
      ),
      backgroundColor: filled
          ? WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? AppColors.disabledOn(AppColors.surface)
                  : kind == AppButtonKind.danger
                  ? AppColors.danger
                  : brand,
            )
          : null,
      side: kind == AppButtonKind.secondary
          ? const WidgetStatePropertyAll(BorderSide(color: AppColors.border))
          : null,
      overlayColor: WidgetStatePropertyAll(AppColors.pressed(foreground)),
    );
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (loading) ...[
          const SizedBox.square(
            dimension: AppSpace.lg,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
        ] else if (icon case final graphic?) ...[
          Icon(graphic, size: AppSpace.icon),
          const SizedBox(width: AppSpace.sm),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return Semantics(
      label: loading ? 'Loading' : null,
      child: switch (kind) {
        AppButtonKind.primary || AppButtonKind.danger => FilledButton(
          onPressed: callback,
          style: style,
          child: child,
        ),
        AppButtonKind.secondary => OutlinedButton(
          onPressed: callback,
          style: style,
          child: child,
        ),
        AppButtonKind.text => TextButton(
          onPressed: callback,
          style: style,
          child: child,
        ),
      },
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tooltip,
    button: true,
    child: SizedBox.square(
      dimension: AppSpace.target,
      child: filled
          ? IconButton.filled(
              tooltip: tooltip,
              onPressed: onPressed,
              iconSize: AppSpace.icon,
              icon: Icon(icon),
            )
          : IconButton.outlined(
              tooltip: tooltip,
              onPressed: onPressed,
              iconSize: AppSpace.icon,
              icon: Icon(icon),
            ),
    ),
  );
}
