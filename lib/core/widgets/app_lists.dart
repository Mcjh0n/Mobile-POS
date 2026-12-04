import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: AppSpace.largeTarget,
    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
    leading: icon == null ? null : Icon(icon, size: AppSpace.icon),
    title: Text(title, style: AppType.row),
    subtitle: subtitle == null
        ? null
        : Text(subtitle!, style: AppType.secondary),
    trailing: trailing,
    onTap: onTap,
  );
}

class AppListSection {
  const AppListSection({
    required this.label,
    required this.count,
    required this.builder,
  });

  final String label;
  final int count;
  final IndexedWidgetBuilder builder;
}

class AppSectionedList extends StatelessWidget {
  const AppSectionedList({super.key, required this.sections});

  final List<AppListSection> sections;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    primary: false,
    slivers: [
      for (final section in sections) ...[
        PinnedHeaderSliver(
          child: ColoredBox(
            color: AppColors.background,
            child: Padding(
              padding: AppSpace.page,
              child: Semantics(
                header: true,
                child: Text(section.label, style: AppType.section),
              ),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: section.count,
          itemBuilder: section.builder,
        ),
      ],
    ],
  );
}
