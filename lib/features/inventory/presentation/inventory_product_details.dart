import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../data/inventory_repository.dart';
import '../domain/product.dart';
import 'inventory_action_page.dart';
import 'inventory_error.dart';
import 'quick_add_stock_sheet.dart';
import 'inventory_product_stock_history.dart';

class ProductDetails extends ConsumerWidget {
  const ProductDetails({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    return InventoryActionPage(
      title: 'Product details',
      child: ref
          .watch(inventoryProductsProvider)
          .when(
            loading: () => const Padding(
              padding: AppSpace.page,
              child: LoadingSkeleton(label: 'Loading product'),
            ),
            error: (_, _) => Padding(
              padding: AppSpace.page,
              child: ErrorState(
                message: 'Could not load product.',
                retry: () => ref.invalidate(inventoryProductsProvider),
              ),
            ),
            data: (items) {
              final product = items.where((item) => item.id == id).firstOrNull;
              if (product == null) {
                return const Padding(
                  padding: AppSpace.page,
                  child: _ProductUnavailable(),
                );
              }
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.xl + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  _ProductHeader(product: product),
                  const SizedBox(height: AppSpace.xl),
                  _ProductPricing(product: product, admin: admin),
                  const SizedBox(height: AppSpace.xl),
                  _ProductStock(product: product),
                  const SizedBox(height: AppSpace.xl),
                  _ProductDetailsSection(product: product),
                  const SizedBox(height: AppSpace.xl),
                  ProductStockHistory(productId: id),
                  if (admin) ...[
                    const SizedBox(height: AppSpace.xl),
                    _ProductActions(product: product),
                  ],
                ],
              );
            },
          ),
    );
  }
}

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          style: AppType.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpace.md),
        _stockStatus(product),
      ],
    ),
  );
}

class _ProductPricing extends StatelessWidget {
  const _ProductPricing({required this.product, required this.admin});
  final Product product;
  final bool admin;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionTitle('Pricing'),
      const SizedBox(height: AppSpace.sm),
      AppCard(
        child: Column(
          children: [
            _DetailLine(label: 'Selling price', value: pesos(product.price)),
            if (admin && product.cost != null) ...[
              const Divider(height: AppSpace.xl),
              _DetailLine(label: 'Cost price', value: pesos(product.cost!)),
            ],
          ],
        ),
      ),
    ],
  );
}

class _ProductStock extends StatelessWidget {
  const _ProductStock({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionTitle('Stock'),
      const SizedBox(height: AppSpace.sm),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DetailLine(
              label: 'On hand',
              value:
                  '${product.stock} ${product.stock == 1 ? 'unit' : 'units'}',
            ),
            const Divider(height: AppSpace.xl),
            _DetailLine(
              label: 'Low stock alert at',
              value:
                  '${product.lowStockLevel} ${product.lowStockLevel == 1 ? 'unit' : 'units'}',
            ),
          ],
        ),
      ),
    ],
  );
}

class _ProductDetailsSection extends StatelessWidget {
  const _ProductDetailsSection({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionTitle('Details'),
      const SizedBox(height: AppSpace.sm),
      AppCard(
        child: Column(
          children: [
            _DetailLine(label: 'Category', value: product.category),
            const Divider(height: AppSpace.xl),
            _DetailLine(
              label: 'Barcode',
              value: product.barcode.isEmpty ? 'No barcode' : product.barcode,
            ),
          ],
        ),
      ),
    ],
  );
}

class _ProductActions extends ConsumerWidget {
  const _ProductActions({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppButton(
        label: 'Edit product',
        onPressed: () => context.push('/inventory/edit/${product.id}'),
      ),
      const SizedBox(height: AppSpace.sm),
      AppButton(
        label: '+ Stock',
        icon: Icons.add_outlined,
        kind: AppButtonKind.secondary,
        onPressed: () => openQuickAddStock(context, ref, product),
      ),
      const SizedBox(height: AppSpace.sm),
      TextButton.icon(
        onPressed: () => _confirmRemoval(context, ref, product),
        style: TextButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpace.target),
          foregroundColor: AppColors.danger,
        ),
        icon: const Icon(Icons.archive_outlined),
        label: const Text('Delete or archive product'),
      ),
    ],
  );
}

Future<void> _confirmRemoval(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  try {
    final repository = ref.read(inventoryRepositoryProvider);
    final hasSales = await repository.hasSales(product.id!);
    if (!context.mounted) return;
    final action = hasSales ? 'Archive' : 'Delete';
    final confirmed = await showPosDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text('$action ${product.name}?'),
        content: Text(
          hasSales
              ? 'This product has past sales. Archiving keeps receipt history intact.'
              : 'This removes the product from inventory. Stock history is retained.',
        ),
        actions: [
          AppButtonColumn(
            children: [
              AppButton(
                label: '$action product',
                kind: AppButtonKind.danger,
                onPressed: () => Navigator.pop(dialogContext, true),
              ),
              AppButton(
                label: 'Cancel',
                kind: AppButtonKind.text,
                onPressed: () => Navigator.pop(dialogContext, false),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (hasSales) {
      await repository.archive(product.id!);
    } else {
      await repository.delete(product.id!);
    }
    if (context.mounted) context.go('/inventory');
  } catch (error) {
    if (context.mounted) showInventoryError(context, error);
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(label, style: AppType.secondary)),
      const SizedBox(width: AppSpace.md),
      Flexible(
        child: Text(
          value,
          style: AppType.row,
          textAlign: TextAlign.end,
          softWrap: true,
        ),
      ),
    ],
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(title, style: AppType.section));
}

class _ProductUnavailable extends StatelessWidget {
  const _ProductUnavailable();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: _InlineEmpty(
      icon: Icons.inventory_2_outlined,
      message: 'This product is not available.',
    ),
  );
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Icon(icon, size: AppSpace.icon * 2, color: AppColors.secondary),
      const SizedBox(height: AppSpace.md),
      Text(message, textAlign: TextAlign.center, style: AppType.body),
    ],
  );
}

Widget _stockStatus(Product product) {
  if (product.stock <= 0) {
    return const StatusChip(label: 'Out of stock', tone: StatusTone.danger);
  }
  if (product.isLow) {
    return StatusChip(
      label: '${product.stock} in stock · Low',
      tone: StatusTone.warning,
    );
  }
  return StatusChip(
    label: '${product.stock} in stock',
    tone: StatusTone.success,
  );
}
