import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';

class InventoryActionPage extends ConsumerWidget {
  const InventoryActionPage({
    super.key,
    required this.child,
    this.title = 'Inventory',
    this.bottom,
  });

  final Widget child;
  final String title;
  final Widget? bottom;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppPageBar(
      title: title,
      shop: ref.watch(shopNameProvider).asData?.value ?? defaultShopName,
    ),
    body: SafeArea(child: child),
    bottomNavigationBar: bottom,
  );
}
