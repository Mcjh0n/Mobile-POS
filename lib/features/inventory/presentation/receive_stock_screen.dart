import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/stock_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../auth/data/authentication.dart';
import '../data/inventory_repository.dart';
import 'inventory_error.dart';
import 'quick_add_stock_sheet.dart';

class ReceiveStockScreen extends ConsumerStatefulWidget {
  const ReceiveStockScreen({super.key});

  @override
  ConsumerState<ReceiveStockScreen> createState() => _ReceiveStockScreenState();
}

class _ReceiveStockScreenState extends ConsumerState<ReceiveStockScreen> {
  bool _handlingBarcode = false;
  final List<StockChange> _received = [];

  void _onDetect(BarcodeCapture capture) {
    if (_handlingBarcode) return;
    final barcode = capture.barcodes
        .map((value) => value.rawValue?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .firstOrNull;
    if (barcode == null) return;
    _handlingBarcode = true;
    unawaited(_receive(barcode));
  }

  Future<void> _receive(String barcode) async {
    try {
      final product = await ref
          .read(inventoryRepositoryProvider)
          .findForRestock(barcode);
      if (!mounted) return;
      if (product == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appText(context).inventoryNoBarcodeProduct(barcode)),
          ),
        );
        return;
      }
      final change = await openQuickAddStock(context, ref, product);
      if (!mounted || change == null) return;
      setState(() {
        _received.insert(0, change);
        if (_received.length > 8) _received.removeLast();
      });
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _handlingBarcode = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      appBar: AppPageBar(title: l10n.inventoryReceiveStock, shop: shop),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: _onDetect,
            errorBuilder: (_, error) => Center(
              child: Padding(
                padding: PosStyle.page,
                child: PosState(
                  l10n.inventoryCameraError,
                  Icons.no_photography_outlined,
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: MediaQuery.sizeOf(context).width * .76,
                height: MediaQuery.sizeOf(context).width * .5,
                decoration: BoxDecoration(
                  border: Border.all(color: PosStyle.white, width: 3),
                  borderRadius: PosStyle.cardRadius,
                ),
              ),
            ),
          ),
          Positioned(
            left: PosStyle.inset,
            right: PosStyle.inset,
            bottom: PosStyle.inset + MediaQuery.viewPaddingOf(context).bottom,
            child: PosSurface(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _handlingBarcode
                        ? l10n.inventoryProductFoundEnterQuantity
                        : l10n.inventoryScanToReceive,
                    textAlign: TextAlign.center,
                    style: AppType.body,
                  ),
                  if (_received.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.md),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.inventoryStockAddedInSession,
                        style: AppType.row,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _received.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: AppSpace.md),
                        itemBuilder: (context, index) {
                          final change = _received[index];
                          return Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline,
                                color: AppColors.success,
                                size: AppSpace.icon,
                              ),
                              const SizedBox(width: AppSpace.sm),
                              Expanded(
                                child: Text(
                                  change.productName,
                                  style: AppType.row,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppSpace.sm),
                              AppBadge(
                                label: l10n.inventoryReceivedCount(
                                  change.quantity,
                                  change.stock,
                                ),
                                icon: Icons.arrow_upward_outlined,
                                foreground: AppColors.success,
                                background: AppColors.successSurface,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
