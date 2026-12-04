import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/authentication.dart';
import '../../features/auth/presentation/pin_screen.dart';
import 'page_unavailable_screen.dart';
import '../../features/auth/presentation/forgot_pin_screen.dart';
import '../../features/auth/presentation/recovery_code_screen.dart';
import '../../features/backup/presentation/backup_screen.dart';
import '../../features/cashier/presentation/cashier_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/expenses/presentation/expenses_screen.dart';
import '../../features/inventory/presentation/inventory_import.dart';
import '../../features/inventory/presentation/categories_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/inventory/presentation/product_editor.dart';
import '../../features/inventory/presentation/receive_stock_screen.dart';
import '../../features/printer/presentation/printer_screen.dart';
import '../../features/sales/presentation/sale_detail_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/security_screen.dart';
import '../../features/settings/presentation/audit_log_screen.dart';
import '../../features/settings/presentation/shop_info_screen.dart';
import '../../features/settings/presentation/receipt_settings_screen.dart';
import '../../features/settings/presentation/users_screen.dart';
import '../../features/settings/presentation/change_pin_screen.dart';
import '../auth/route_access.dart';
import '../db/app_database.dart';
import '../theme/app_theme.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/docked_bottom_nav.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (_, state) =>
        sessionRedirect(ref.read(sessionProvider), state.uri.path),
    errorBuilder: (_, _) => const PageUnavailableScreen(),
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const PinScreen()),
      GoRoute(
        path: '/forgot-pin',
        builder: (_, state) => ForgotPinScreen(
          initialUserId: int.tryParse(
            state.uri.queryParameters['userId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/recovery-code',
        builder: (_, _) => const RecoveryCodeScreen(),
      ),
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
      GoRoute(path: '/expenses', builder: (_, _) => const ExpensesScreen()),
      GoRoute(
        path: '/sales/:id',
        builder: (_, state) => SaleDetailScreen(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
      GoRoute(path: '/settings/users', builder: (_, _) => const UsersScreen()),
      GoRoute(
        path: '/settings/audit-log',
        builder: (_, _) => const AuditLogScreen(),
      ),
      GoRoute(
        path: '/settings/security',
        builder: (_, _) => const SecurityScreen(),
      ),
      GoRoute(
        path: '/settings/change-pin',
        builder: (_, _) => const ChangePinScreen(),
      ),
      GoRoute(
        path: '/settings/categories',
        builder: (_, _) => const CategoriesScreen(),
      ),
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
  home('/home'),
  inventory('/inventory'),
  cashier('/cashier'),
  sales('/sales'),
  settings('/settings');

  const _Tab(this.path);

  final String path;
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
          AppHeader(
            shop: shopName,
            user: user,
            home: shell.currentIndex == _Tab.home.index,
            onAlerts: () => showLowStockAlerts(context),
            bottom:
                shell.currentIndex == _Tab.sales.index &&
                    ref.watch(sessionProvider)?.isAdmin == true
                ? const SalesViewSegmentedControl()
                : null,
          ),
          Expanded(child: SafeArea(top: false, bottom: false, child: shell)),
        ],
      ),
      bottomNavigationBar: AnnotatedRegion<SystemUiOverlayStyle>(
        value: PosStyle.overlay,
        child: DockedBottomNav(
          currentIndex: shell.currentIndex,
          onSelected: shell.goBranch,
        ),
      ),
    );
  }
}
