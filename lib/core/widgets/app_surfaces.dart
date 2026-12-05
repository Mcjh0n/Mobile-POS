import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/money_format.dart';
import '../utils/app_text.dart';
import 'app_buttons.dart';
import '../db/app_database.dart';

String localizedShopName(BuildContext context, String shop) =>
    shop == defaultShopName ? appText(context).shopFallback : shop;

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.shop,
    this.user,
    this.onAlerts,
    this.home = false,
    this.action,
    this.showMark = false,
    this.bottom,
  });

  final String shop;
  final String? user;
  final VoidCallback? onAlerts;
  final bool home;
  final Widget? action;
  final bool showMark;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => PosHeader(
    shop: localizedShopName(context, shop),
    user: user,
    full: home,
    onAlerts: onAlerts,
    avatarName: user,
    action: action,
    showMark: showMark,
    bottom: bottom,
  );
}

class AppPageBar extends StatelessWidget implements PreferredSizeWidget {
  const AppPageBar({
    super.key,
    required this.title,
    required this.shop,
    this.onBack,
  });

  final String title;
  final String shop;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(AppSpace.nav + AppSpace.sm);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: preferredSize.height,
    leading: BackButton(onPressed: onBack),
    title: Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.title),
          Text(
            localizedShopName(context, shop),
            style: AppType.secondary.copyWith(color: AppColors.surface),
          ),
        ],
      ),
    ),
  );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.label,
    this.padding = AppSpace.page,
  });

  final Widget child;
  final String? label;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Semantics(
    container: label != null,
    label: label,
    child: Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: AppSpace.card,
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class AppHeroCard extends StatelessWidget {
  const AppHeroCard({
    super.key,
    required this.label,
    required this.centavos,
    this.details = const [],
  });

  final String label;
  final int centavos;
  final List<(String, int)> details;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppColors.hero,
        borderRadius: AppSpace.card,
        boxShadow: AppColors.heroShadow,
      ),
      child: Padding(
        padding: AppSpace.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: AppType.body.copyWith(color: AppColors.surface)),
            const SizedBox(height: AppSpace.xs),
            MoneyText(centavos, color: AppColors.surface),
            for (final (label, amount) in details)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.sm),
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppType.body.copyWith(color: AppColors.surface),
                      ),
                    ),
                    Text(
                      pesos(amount),
                      style: AppType.money.copyWith(
                        fontSize: AppType.row.fontSize,
                        color: AppColors.surface,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpace.sm,
    children: [
      Semantics(header: true, child: Text(title, style: AppType.section)),
      ?action,
    ],
  );
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppType.secondary),
        const SizedBox(height: AppSpace.xs),
        Text(value, style: AppType.title),
      ],
    ),
  );
}

class MoneyText extends StatelessWidget {
  const MoneyText(this.centavos, {super.key, this.color = AppColors.text});

  final int centavos;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(pesos(centavos), style: AppType.money.copyWith(color: color));
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    required this.icon,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final IconData icon;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Icon(icon, size: AppSpace.icon, color: AppColors.secondary),
      const SizedBox(height: AppSpace.sm),
      Text(message, textAlign: TextAlign.center, style: AppType.body),
      const SizedBox(height: AppSpace.md),
      AppButton(label: actionLabel, onPressed: onAction),
    ],
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.retry});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => EmptyState(
    message: message,
    icon: Icons.error_outline,
    actionLabel: appText(context).saleRetry,
    onAction: retry,
  );
}

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label ?? appText(context).commonLoading,
    liveRegion: true,
    child: const ExcludeSemantics(child: PosSkeleton()),
  );
}
