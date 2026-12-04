import 'package:flutter/material.dart';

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
    ('Home', Icons.home_outlined),
    ('Inventory', Icons.inventory_2_outlined),
    ('Cashier', Icons.point_of_sale_outlined),
    ('Sales', Icons.receipt_long_outlined),
    ('Settings', Icons.settings_outlined),
  ];
  static const _cashierIndex = 2;

  @override
  Widget build(BuildContext context) {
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
                              selected: currentIndex == index,
                              onTap: () => onSelected(index),
                            ),
                    ),
                ],
              ),
            ),
            Positioned(
              top: -AppSpace.lg,
              left: 0,
              right: 0,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CashierDestination(
                      selected: currentIndex == _cashierIndex,
                      onTap: () => onSelected(_cashierIndex),
                    ),
                    ExcludeSemantics(
                      child: Text(
                        'Cashier',
                        key: const ValueKey('pos-nav-cashier-label'),
                        textScaler: TextScaler.noScaling,
                        style: PosStyle.navLabel.copyWith(
                          height: 1,
                          color: currentIndex == _cashierIndex
                              ? PosStyle.blue
                              : PosStyle.chipInk,
                        ),
                      ),
                    ),
                  ],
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
  const _CashierDestination({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Cashier',
    child: Tooltip(
      message: 'Cashier',
      child: Material(
        color: PosStyle.white,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: const Color(0x24020B24),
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
    required this.selected,
    required this.onTap,
  });
  final (String, IconData) tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PosStyle.blue : PosStyle.chipInk;
    return Semantics(
      selected: selected,
      button: true,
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
                Icon(tab.$2, size: AppSpace.icon, color: color),
                Text(
                  tab.$1,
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
