import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/authentication.dart';
import '../../features/auth/presentation/pin_screen.dart';
import '../../features/cashier/presentation/cashier_screen.dart';
import '../../features/inventory/presentation/inventory_import.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/inventory/presentation/product_editor.dart';
import '../../features/printer/presentation/printer_screen.dart';
import '../../features/sales/presentation/sale_detail_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../auth/route_access.dart';
import '../db/app_database.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (_, state) =>
        sessionRedirect(ref.read(sessionProvider), state.uri.path),
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const PinScreen()),
      GoRoute(
        path: '/change-pin',
        builder: (_, _) => const PinScreen(changePin: true),
      ),
      GoRoute(path: '/inventory/add', builder: (_, _) => const ProductEditor()),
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
        path: '/sales/:id',
        builder: (_, state) => SaleDetailScreen(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _PosShell(shell: shell),
        branches: [
          for (final tab in _Tab.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (_, _) => switch (tab) {
                    _Tab.cashier => const CashierScreen(),
                    _Tab.inventory => const InventoryScreen(),
                    _Tab.settings => const _SettingsPage(),
                    _Tab.sales => const SalesScreen(),
                  },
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
  cashier('/cashier', 'Cashier', Icons.point_of_sale_outlined),
  inventory('/inventory', 'Inventory', Icons.inventory_2_outlined),
  sales('/sales', 'Sales', Icons.receipt_long_outlined),
  settings('/settings', 'Settings', Icons.settings_outlined);

  const _Tab(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

class _PosShell extends ConsumerWidget {
  const _PosShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopName =
        ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      appBar: AppBar(title: Text(shopName)),
      body: SafeArea(child: shell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: shell.goBranch,
        destinations: [
          for (final tab in _Tab.values)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}

class _SettingsPage extends ConsumerWidget {
  const _SettingsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        if (session != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(session.user.name),
            subtitle: Text(session.isAdmin ? 'Administrator' : 'Cashier'),
          ),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.print_outlined),
          title: const Text('Printer'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/settings/printer'),
        ),
        FilledButton.icon(
          onPressed: () => ref.read(sessionProvider.notifier).logout(),
          icon: const Icon(Icons.logout_outlined),
          label: const Text('Log out'),
        ),
      ],
    );
  }
}
