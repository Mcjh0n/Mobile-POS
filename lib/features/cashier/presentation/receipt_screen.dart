import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pdf;
import 'package:barcode/barcode.dart' as barcode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../inventory/domain/product.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_choices.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../domain/receipt.dart';
import '../../printer/data/printer_repository.dart';

part 'receipt_preview.dart';

class ReceiptScreen extends ConsumerStatefulWidget {
  const ReceiptScreen({super.key, required this.receipt, required this.onDone});

  final Receipt receipt;
  final VoidCallback onDone;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  bool _printing = false;
  bool _sharing = false;
  bool _printFailed = false;
  bool _printSent = false;
  bool _itemsExpanded = false;
  String? _printMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _print(automatic: true));
  }

  Future<void> _print({bool automatic = false}) async {
    if (!mounted || _printing) return;
    final l10n = appText(context);
    final printer = ref.read(printerRepositoryProvider);
    if (!printer.supported) return;
    final receipt = widget.receipt;
    setState(() => _printing = true);
    try {
      if (automatic) {
        final connection = ref.read(printerConnectedProvider.future);
        if (!await connection || !await printer.autoPrintEnabled()) return;
      }
      await printer.printReceipt(receipt);
      if (!mounted) return;
      _printFailed = false;
      _printSent = true;
      _printMessage = l10n.printJobSent;
    } on PrinterException catch (error) {
      if (!mounted) return;
      _printFailed = true;
      _printMessage = error.localizedMessage(l10n);
    } catch (_) {
      if (!mounted) return;
      _printFailed = true;
      _printMessage = l10n.couldNotPrintReceipt;
    } finally {
      if (mounted) {
        ref.invalidate(printerConnectedProvider);
        setState(() => _printing = false);
      }
    }
  }

  Future<void> _connect() async {
    await context.push('/settings/printer');
    if (mounted) ref.invalidate(printerConnectedProvider);
  }

  Future<void> _share() async {
    if (_sharing) return;
    final l10n = appText(context);
    setState(() => _sharing = true);
    final receipt = widget.receipt;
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.receiptCouldNotBeShared)));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final receipt = widget.receipt;
    final status = ref.watch(printerConnectedProvider);
    final connected = status.asData?.value == true;
    return ListView(
      padding: posPagePadding(context),
      children: [
        const Icon(
          Icons.check_circle_outline,
          size: 56,
          color: PosStyle.success,
        ),
        const SizedBox(height: PosStyle.gap),
        Text(
          l10n.paymentComplete,
          textAlign: TextAlign.center,
          style: AppType.title,
        ),
        Center(
          child: StatusChip(label: l10n.paid, tone: StatusTone.success),
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          '${l10n.receiptNumberLabel} ${receipt.receiptNumber}',
          textAlign: TextAlign.center,
          style: AppType.row,
        ),
        const SizedBox(height: PosStyle.roomy),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.saleSummary, style: PosStyle.cardTitle),
              const SizedBox(height: PosStyle.small),
              for (final (index, item) in receipt.items.indexed)
                if (_itemsExpanded || index < 3) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: PosStyle.ring,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.quantity} x ${item.name}',
                            style: PosStyle.body,
                          ),
                        ),
                        Text(
                          pesos(item.price * item.quantity),
                          style: PosStyle.money,
                        ),
                      ],
                    ),
                  ),
                  if (receipt.discountText(index) case final text?)
                    Padding(
                      padding: const EdgeInsets.only(left: PosStyle.inset),
                      child: Text(text, style: PosStyle.body),
                    ),
                ],
              if (receipt.items.length > 3)
                TextButton(
                  onPressed: () =>
                      setState(() => _itemsExpanded = !_itemsExpanded),
                  child: Text(
                    _itemsExpanded
                        ? l10n.showFewerItems
                        : l10n.showAllItems(receipt.items.length),
                  ),
                ),
              const Divider(height: PosStyle.roomy),
              _paymentRow(
                l10n.receiptSubtotal,
                receipt.total + receipt.discount,
              ),
              if (receipt.discount > 0)
                _paymentRow(l10n.receiptDiscount, receipt.discount),
              _paymentRow(l10n.receiptTotal, receipt.total),
              _paymentRow(l10n.receiptCash, receipt.cash),
              _paymentRow(
                l10n.receiptChange,
                receipt.change,
                color: AppColors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: PosStyle.gap),
        AppCard(
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.receiptPreview, style: PosStyle.cardTitle),
            children: [ReceiptPreview(receipt: receipt)],
          ),
        ),
        const SizedBox(height: PosStyle.gap),
        if (_printing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: PosStyle.small),
          Text(l10n.sendingPrintJob),
        ],
        if (_printMessage case final message?) ...[
          Text(
            message,
            style: _printFailed ? PosStyle.errorText : PosStyle.subtitle,
          ),
          const SizedBox(height: PosStyle.small),
        ],
        const SizedBox(height: PosStyle.roomy),
        AppButtonColumn(
          children: [
            AppButton(
              label: connected
                  ? (_printFailed
                        ? l10n.retryPrint
                        : _printSent
                        ? l10n.printReceiptAgain
                        : l10n.printReceipt)
                  : l10n.connectPrinterToPrint,
              large: true,
              icon: connected
                  ? Icons.print_outlined
                  : Icons.bluetooth_searching,
              onPressed: _printing || status.isLoading
                  ? null
                  : connected
                  ? () => _print()
                  : _connect,
            ),
            AppButton(
              label: l10n.shareReceipt,
              kind: AppButtonKind.secondary,
              icon: Icons.share_outlined,
              onPressed: _sharing ? null : _share,
            ),
            AppButton(
              label: l10n.newSale,
              kind: AppButtonKind.secondary,
              onPressed: widget.onDone,
            ),
            AppButton(
              label: l10n.skip,
              kind: AppButtonKind.text,
              onPressed: widget.onDone,
            ),
          ],
        ),
      ],
    );
  }

  Widget _paymentRow(String label, int amount, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: PosStyle.ring),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppType.body)),
        Text(pesos(amount), style: PosStyle.money.copyWith(color: color)),
      ],
    ),
  );
}
