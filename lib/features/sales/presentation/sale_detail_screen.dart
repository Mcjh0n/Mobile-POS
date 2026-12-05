import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_text.dart';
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
      if (mounted) _message(appText(context).saleCouldNotShare);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _reverse(SaleReversal kind, Receipt receipt) async {
    final l10n = appText(context);
    setState(() => _busy = true);
    try {
      final verb = kind == SaleReversal.voided
          ? l10n.saleVoidAction
          : l10n.saleRefundAction;
      final pin = await requestAdminPin(
        context,
        title: l10n.saleReverseTitle(verb, widget.id),
        description: l10n.saleReverseDescription(
          pesos(receipt.total),
          l10n.salesItemCount(receipt.quantity),
        ),
      );
      if (!mounted || pin == null) return;
      await ref.read(salesRepositoryProvider).reverse(widget.id, kind, pin);
      if (mounted) {
        _message(
          kind == SaleReversal.voided
              ? l10n.saleVoidComplete
              : l10n.saleRefundComplete,
        );
      }
    } on SalesException {
      if (mounted) _message(l10n.saleUnknownError);
    } catch (_) {
      if (mounted) _message(l10n.saleReverseFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reprint() async {
    final l10n = appText(context);
    setState(() => _busy = true);
    try {
      final receipt = await ref
          .read(salesRepositoryProvider)
          .receiptForReprint(widget.id);
      if (!mounted) return;
      await ref.read(printerRepositoryProvider).printReceipt(receipt);
      if (!mounted) return;
      _reprintFailed = false;
      _message(l10n.salePrintJobSent);
    } on SalesException {
      if (mounted) _message(l10n.saleUnknownError);
    } on PrinterException catch (error) {
      if (mounted) {
        _reprintFailed = true;
        _message(error.localizedMessage(l10n));
      }
    } catch (_) {
      if (mounted) {
        _reprintFailed = true;
        _message(l10n.saleCouldNotReprint);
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
    final l10n = appText(context);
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
                Text(l10n.saleCouldNotLoad),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(saleDetailProvider(widget.id)),
                  child: Text(l10n.saleRetry),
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
              padding: PosStyle.page,
              children: [
                ReceiptPreview(receipt: receipt),
                if (adminProfit case final profit?) ...[
                  const SizedBox(height: PosStyle.gap),
                  PosSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.saleAdminEstimate, style: PosStyle.cardTitle),
                        const SizedBox(height: PosStyle.gap),
                        PosLabeledMoney(
                          '${l10n.saleCost} ',
                          pesos(profit.cost),
                        ),
                        PosLabeledMoney(
                          '${l10n.saleProfit} ',
                          pesos(profit.profit),
                        ),
                        PosLabeledMoney(
                          '${l10n.saleMargin} ',
                          profit.marginPercent(sale.total) == null
                              ? '—'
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
                      label: Text(l10n.saleShareReceipt),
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
                              ? (_reprintFailed
                                    ? l10n.saleRetryReprint
                                    : l10n.saleReprint)
                              : l10n.saleConnectPrinter,
                        ),
                      ),
                    if (active) ...[
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _reverse(SaleReversal.voided, receipt),
                        child: Text(l10n.saleVoid),
                      ),
                      if (admin)
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _reverse(SaleReversal.refunded, receipt),
                          child: Text(l10n.saleRefund),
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
