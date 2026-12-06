import 'package:flutter/material.dart';

import '../utils/app_text.dart';

import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

class DockedBottomNav extends StatelessWidget {
  const DockedBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const _destinations = [
    Icons.home_outlined,
    Icons.inventory_2_outlined,
    Icons.point_of_sale_outlined,
    Icons.receipt_long_outlined,
    Icons.settings_outlined,
  ];
  static const _cashierIndex = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final labels = [
      l10n.navHome,
      l10n.navInventory,
      l10n.navCashier,
      l10n.navSales,
      l10n.navSettings,
    ];
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPadding = safeBottom;
    return Container(
      key: const ValueKey('pos-docked-bottom-nav'),
      height: AppSpace.nav + bottomPadding,
      padding: EdgeInsets.only(bottom: bottomPadding),
      decoration: const BoxDecoration(
        color: PosStyle.white,
        border: Border(
          top: BorderSide(color: PosStyle.border, width: AppSpace.outline),
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpace.lg)),
      ),
      child: SizedBox(
        height: AppSpace.nav,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Row(
                children: [
                  for (final (index, tab) in _destinations.indexed)
                    Expanded(
                      child: index == _cashierIndex
                          ? const SizedBox.expand()
                          : _Destination(
                              tab: tab,
                              label: labels[index],
                              selected: currentIndex == index,
                              onTap: () => onSelected(index),
                            ),
                    ),
                ],
              ),
            ),
            Positioned(
              top: -AppSpace.xl,
              left: 0,
              right: 0,
              child: Center(
                child: _CashierDestination(
                  selected: currentIndex == _cashierIndex,
                  onTap: () => onSelected(_cashierIndex),
                  label: labels[_cashierIndex],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: AppSpace.sm,
              child: ExcludeSemantics(
                child: Text(
                  labels[_cashierIndex],
                  key: const ValueKey('pos-nav-cashier-label'),
                  textScaler: TextScaler.noScaling,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PosStyle.navLabel.copyWith(
                    height: 1,
                    color: currentIndex == _cashierIndex
                        ? PosStyle.blue
                        : PosStyle.chipInk,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashierDestination extends StatelessWidget {
  const _CashierDestination({
    required this.selected,
    required this.onTap,
    required this.label,
  });

  final bool selected;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Tooltip(
      message: label,
      child: Material(
        color: PosStyle.white,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: AppColors.navShadow,
        child: Padding(
          padding: const EdgeInsets.all(PosStyle.ring),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Ink(
              width: AppSpace.cashButton,
              height: AppSpace.cashButton,
              decoration: const BoxDecoration(
                color: PosStyle.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.point_of_sale_outlined,
                size: AppSpace.icon,
                color: PosStyle.white,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.tab,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData tab;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PosStyle.blue : PosStyle.chipInk;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: PosStyle.pill,
          onTap: onTap,
          child: SizedBox(
            width: double.infinity,
            height: AppSpace.nav,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                Icon(tab, size: AppSpace.icon, color: color),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: PosStyle.navLabel.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
