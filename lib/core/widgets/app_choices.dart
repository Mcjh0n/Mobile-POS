import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class AppSegmentedControl<T extends Object> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.selectedColor,
  });

  final String label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).colorScheme.primary;
    final activeColor = selectedColor ?? brand;
    return Semantics(
      container: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border, width: AppSpace.outline),
          borderRadius: AppSpace.pill,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.segmentInset),
          child: Row(
            children: [
              for (final entry in options.entries)
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    selected: entry.key == value,
                    enabled: onChanged != null,
                    label: entry.value,
                    excludeSemantics: true,
                    child: Material(
                      color: AppColors.transparent,
                      child: InkWell(
                        onTap: onChanged == null
                            ? null
                            : () => onChanged!(entry.key),
                        borderRadius: AppSpace.pill,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: entry.key == value
                                ? activeColor
                                : AppColors.transparent,
                            borderRadius: AppSpace.pill,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppSpace.target,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.xs,
                              ),
                              child: Center(
                                child: Text(
                                  entry.value,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.chip.copyWith(
                                    color: onChanged == null
                                        ? AppColors.secondary
                                        : entry.key == value
                                        ? AppColors.surface
                                        : AppColors.text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.solidSelected = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final bool solidSelected;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSpace.target),
    child: FilterChip(
      label: Text(
        label,
        style: AppType.chip.copyWith(
          color: onSelected == null
              ? AppColors.secondary
              : solidSelected && selected
              ? AppColors.surface
              : AppColors.text,
        ),
      ),
      disabledColor: AppColors.disabledOn(AppColors.surface),
      selectedColor: solidSelected
          ? Theme.of(context).colorScheme.primary
          : null,
      checkmarkColor: solidSelected ? AppColors.surface : null,
      selected: selected,
      onSelected: onSelected,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.all(AppSpace.sm),
      shape: const RoundedRectangleBorder(borderRadius: AppSpace.pill),
    ),
  );
}

enum StatusTone { success, warning, danger, info }

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (icon, ink, surface) = switch (tone) {
      StatusTone.success => (
        Icons.check_circle_outline,
        AppColors.success,
        AppColors.successSurface,
      ),
      StatusTone.warning => (
        Icons.warning_amber_outlined,
        AppColors.warning,
        AppColors.warningSurface,
      ),
      StatusTone.danger => (
        Icons.error_outline,
        AppColors.danger,
        AppColors.dangerSurface,
      ),
      StatusTone.info => (
        Icons.info_outline,
        AppColors.info,
        AppColors.infoSurface,
      ),
    };
    return AppBadge(
      label: label,
      foreground: ink,
      background: surface,
      icon: icon,
    );
  }
}

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.foreground = AppColors.info,
    this.background = AppColors.infoSurface,
    this.icon,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: background, borderRadius: AppSpace.pill),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final graphic?) ...[
            Icon(graphic, size: AppSpace.icon, color: foreground),
            const SizedBox(width: AppSpace.xs),
          ],
          Flexible(
            child: Text(label, style: AppType.chip.copyWith(color: foreground)),
          ),
        ],
      ),
    ),
  );
}
