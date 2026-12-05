import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/utils/app_text.dart';

class SalesFilterHeader extends StatelessWidget {
  const SalesFilterHeader({
    super.key,
    required this.period,
    required this.label,
    required this.onPeriod,
    required this.onExport,
    required this.canExport,
  });

  final String period;
  final String label;
  final VoidCallback onPeriod;
  final VoidCallback onExport;
  final bool canExport;

  @override
  Widget build(BuildContext context) => ColoredBox(
    key: const ValueKey('sales-filter-header'),
    color: AppColors.background,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.xs,
        AppSpace.lg,
        AppSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('sales-period-button'),
                  onPressed: onPeriod,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSpace.largeTarget),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          label,
                          key: const ValueKey('sales-period-button-label'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpace.xs),
                      const Icon(Icons.keyboard_arrow_down_outlined),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              AppIconButton(
                key: const ValueKey('sales-export-button'),
                tooltip: appText(context).salesExportExcel,
                icon: Icons.file_download_outlined,
                onPressed: canExport ? onExport : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Semantics(
            header: true,
            child: Text(
              period,
              key: const ValueKey('sales-selected-period'),
              style: AppType.secondary.copyWith(color: AppColors.text),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );
}

class SalesFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  const SalesFilterHeaderDelegate({required this.child, this.extent = 116});

  final Widget child;
  final double extent;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(covariant SalesFilterHeaderDelegate oldDelegate) =>
      child != oldDelegate.child || extent != oldDelegate.extent;
}
