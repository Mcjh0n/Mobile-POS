import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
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
          SnackBar(content: Text('No active product uses barcode $barcode.')),
        );
        return;
      }
      await openQuickAddStock(context, ref, product);
    } catch (error) {
      if (mounted) showInventoryError(context, error);
    } finally {
      if (mounted) setState(() => _handlingBarcode = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: _onDetect,
            errorBuilder: (_, error) => Center(
              child: Padding(
                padding: PosStyle.page,
                child: PosState(
                  error.errorCode.message,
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
              child: Column(
                children: [
                  const Text('Receive stock', style: PosStyle.section),
                  const SizedBox(height: PosStyle.small),
                  Text(
                    _handlingBarcode
                        ? 'Product found. Enter the quantity.'
                        : 'Scan a product barcode to add stock.',
                    textAlign: TextAlign.center,
                    style: PosStyle.subtitle,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
