import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/authentication.dart';
import '../../features/auth/presentation/pin_screen.dart';
import '../../features/backup/presentation/backup_screen.dart';
import '../../features/cashier/presentation/cashier_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/inventory/presentation/inventory_import.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/inventory/presentation/product_editor.dart';
import '../../features/inventory/presentation/receive_stock_screen.dart';
import '../../features/printer/presentation/printer_screen.dart';
import '../../features/sales/presentation/sale_detail_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/shop_info_screen.dart';
import '../../features/settings/presentation/receipt_settings_screen.dart';
import '../../features/settings/presentation/users_screen.dart';
import '../auth/route_access.dart';
import '../db/app_database.dart';
import '../theme/app_theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (_, state) =>
        sessionRedirect(ref.read(sessionProvider), state.uri.path),
    errorBuilder: (_, _) => const _PageNotFound(),
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const PinScreen()),
      GoRoute(
        path: '/change-pin',
        builder: (_, _) => const PinScreen(changePin: true),
      ),
      GoRoute(path: '/inventory/add', builder: (_, _) => const ProductEditor()),
      GoRoute(
        path: '/inventory/receive',
        builder: (_, _) => const ReceiveStockScreen(),
      ),
      GoRoute(
        path: '/inventory/product/:id',
        builder: (_, state) =>
            ProductDetails(id: int.tryParse(state.pathParameters['id']!) ?? -1),
      ),
      GoRoute(
        path: '/inventory/edit/:id',
        builder: (_, state) =>
            ProductEditor(id: int.tryParse(state.pathParameters['id']!) ?? -1),
      ),
      GoRoute(
        path: '/inventory/import',
        builder: (_, _) => const InventoryImport(),
      ),
      GoRoute(
        path: '/settings/printer',
        builder: (_, _) => const PrinterScreen(),
      ),
      GoRoute(
        path: '/settings/shop-info',
        builder: (_, _) => const ShopInfoScreen(),
      ),
      GoRoute(
        path: '/settings/receipt',
        builder: (_, _) => const ReceiptSettingsScreen(),
      ),
      GoRoute(
        path: '/sales/:id',
        builder: (_, state) => SaleDetailScreen(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
      GoRoute(path: '/settings/users', builder: (_, _) => const UsersScreen()),
      GoRoute(
        path: '/settings/backup',
        builder: (_, _) => const BackupScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _PosShell(shell: shell),
        branches: [
          for (final tab in _Tab.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  pageBuilder: (_, state) => NoTransitionPage(
                    key: state.pageKey,
                    child: switch (tab) {
                      _Tab.home => const HomeScreen(),
                      _Tab.cashier => const CashierScreen(),
                      _Tab.inventory => const InventoryScreen(),
                      _Tab.settings => const SettingsScreen(),
                      _Tab.sales => const SalesScreen(),
                    },
                  ),
                ),
              ],
            ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

enum _Tab {
  home('/home', 'Home', Icons.home_outlined),
  inventory('/inventory', 'Inventory', Icons.inventory_2_outlined),
  cashier('/cashier', 'Cashier', Icons.point_of_sale_outlined),
  sales('/sales', 'Sales', Icons.receipt_long_outlined),
  settings('/settings', 'Settings', Icons.settings_outlined);

  const _Tab(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

class _PageNotFound extends ConsumerWidget {
  const _PageNotFound();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Page unavailable.'),
            TextButton(
              onPressed: () => context.go('/cashier'),
              child: const Text('Go to register'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosShell extends ConsumerWidget {
  const _PosShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final user = ref.watch(sessionProvider)?.user.name;
    return Scaffold(
      body: Column(
        children: [
          RepaintBoundary(
            child: PosHeader(
              shop: shopName,
              user: user,
              full: shell.currentIndex == _Tab.home.index,
              onAlerts: () => showLowStockAlerts(context),
            ),
          ),
          Expanded(child: SafeArea(top: false, bottom: false, child: shell)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            PosStyle.inset,
            0,
            PosStyle.inset,
            PosStyle.small,
          ),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              const Positioned.fill(
                top: PosStyle.gap,
                child: RepaintBoundary(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: PosStyle.white,
                      borderRadius: PosStyle.pill,
                      boxShadow: PosStyle.shadow,
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (index, tab) in _Tab.values.indexed)
                    Expanded(
                      child: _Destination(
                        tab: tab,
                        selected: shell.currentIndex == index,
                        onTap: () => shell.goBranch(index),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.tab,
    required this.selected,
    required this.onTap,
  });
  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (tab == _Tab.cashier) {
      return Semantics(
        selected: selected,
        child: Center(
          heightFactor: 1,
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: PosStyle.white,
              ),
              child: Padding(
                padding: const EdgeInsets.all(PosStyle.ring),
                child: IconButton.filled(
                  tooltip: 'Cashier',
                  onPressed: onTap,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(
                      PosStyle.center - 2 * PosStyle.ring,
                    ),
                  ),
                  icon: Icon(tab.icon),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final color = selected ? PosStyle.blue : PosStyle.chipInk;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: PosStyle.pill,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: PosStyle.target),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PosStyle.small),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(tab.icon, color: color),
                  Text(
                    tab.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: PosStyle.navLabel.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
