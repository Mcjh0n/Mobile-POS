import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../inventory/domain/product.dart';
import '../../cashier/domain/receipt.dart';
import '../../cashier/presentation/receipt_screen.dart';
import '../../printer/data/printer_repository.dart';
import '../data/sales_repository.dart';
import '../domain/sales_report.dart';

class SaleDetailScreen extends ConsumerStatefulWidget {
  const SaleDetailScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends ConsumerState<SaleDetailScreen> {
  bool _busy = false;
  bool _sharing = false;
  bool _reprintFailed = false;

  Future<void> _share(Receipt receipt) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final box = context.findRenderObject() as RenderBox;
      final origin = box.localToGlobal(Offset.zero) & box.size;
      final bytes = await receiptPdf(receipt);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
          fileNameOverrides: ['receipt-${receipt.id}.pdf'],
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      if (mounted) _message('Could not share receipt: $error');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _reverse(SaleReversal kind, Receipt receipt) async {
    setState(() => _busy = true);
    try {
      final verb = kind == SaleReversal.voided ? 'Void' : 'Refund';
      final pin = await requestAdminPin(
        context,
        title: '$verb receipt #${widget.id}',
        description:
            'This will return ${pesos(receipt.total)} to the customer and restore ${posCount(receipt.quantity, 'item')} to stock.',
      );
      if (!mounted || pin == null) return;
      await ref.read(salesRepositoryProvider).reverse(widget.id, kind, pin);
      if (mounted) {
        _message('Sale ${kind.label.toLowerCase()} and stock restored.');
      }
    } on SalesException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Could not reverse the sale. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reprint() async {
    setState(() => _busy = true);
    try {
      final receipt = await ref
          .read(salesRepositoryProvider)
          .receiptForReprint(widget.id);
      if (!mounted) return;
      await ref.read(printerRepositoryProvider).printReceipt(receipt);
      if (!mounted) return;
      _reprintFailed = false;
      _message('Print job sent.');
    } on SalesException catch (error) {
      if (mounted) _message(error.message);
    } on PrinterException catch (error) {
      if (mounted) {
        _reprintFailed = true;
        _message(error.message);
      }
    } catch (_) {
      if (mounted) {
        _reprintFailed = true;
        _message('Could not reprint the receipt.');
      }
    } finally {
      if (mounted) {
        ref.invalidate(printerConnectedProvider);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _connect() async {
    await context.push('/settings/printer');
    if (mounted) ref.invalidate(printerConnectedProvider);
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final details = ref.watch(saleDetailProvider(widget.id));
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: details.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error is SalesException
                      ? error.message
                      : 'Could not load transaction.',
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(saleDetailProvider(widget.id)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (detail) {
            final sale = detail.sale;
            final receipt = detail.receipt;
            final adminProfit = admin ? detail.adminProfit : null;
            final active = sale.reversal == null;
            final supported =
                active && ref.watch(printerRepositoryProvider).supported;
            final connection = supported
                ? ref.watch(printerConnectedProvider)
                : null;
            final connected = connection?.asData?.value == true;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ReceiptPreview(receipt: receipt),
                if (adminProfit case final profit?) ...[
                  const SizedBox(height: PosStyle.gap),
                  PosSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Admin estimate', style: PosStyle.cardTitle),
                        const SizedBox(height: PosStyle.gap),
                        PosLabeledMoney('Cost ', pesos(profit.cost)),
                        PosLabeledMoney('Profit ', pesos(profit.profit)),
                        PosLabeledMoney(
                          'Margin ',
                          profit.marginPercent(sale.total) == null
                              ? 'â€”'
                              : '${profit.marginPercent(sale.total)!.toStringAsFixed(1)}%',
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: PosStyle.gap),
                AppButtonColumn(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _sharing ? null : () => _share(receipt),
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Share receipt'),
                    ),
                    if (active && supported)
                      OutlinedButton.icon(
                        onPressed: _busy || connection!.isLoading
                            ? null
                            : connected
                            ? _reprint
                            : _connect,
                        icon: Icon(
                          connected
                              ? Icons.print_outlined
                              : Icons.bluetooth_searching,
                        ),
                        label: Text(
                          connected
                              ? (_reprintFailed ? 'Retry reprint' : 'Reprint')
                              : 'Connect printer',
                        ),
                      ),
                    if (active) ...[
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _reverse(SaleReversal.voided, receipt),
                        child: const Text('Void sale'),
                      ),
                      if (admin)
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _reverse(SaleReversal.refunded, receipt),
                          child: const Text('Refund sale'),
                        ),
                    ],
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
