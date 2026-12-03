import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pdf;
import 'package:barcode/barcode.dart' as barcode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/app_button_column.dart';
import '../../inventory/domain/product.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/receipt.dart';
import '../../printer/data/printer_repository.dart';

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
      _printMessage = 'Print job sent.';
    } on PrinterException catch (error) {
      if (!mounted) return;
      _printFailed = true;
      _printMessage = error.message;
    } catch (error) {
      if (!mounted) return;
      _printFailed = true;
      _printMessage = 'Could not print receipt ($error). The sale is saved.';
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Receipt could not be shared. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final receipt = widget.receipt;
    final theme = Theme.of(context);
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
          'Payment complete',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const Center(
          child: PosChip(
            'PAID',
            icon: Icons.check_circle_outline,
            tone: PosTone.success,
          ),
        ),
        const SizedBox(height: 12),
        Text('Receipt #${receipt.receiptNumber}', textAlign: TextAlign.center),
        const SizedBox(height: PosStyle.roomy),
        PosSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Sale summary', style: PosStyle.cardTitle),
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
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
                      padding: const EdgeInsets.only(left: 16),
                      child: Text(text, style: PosStyle.body),
                    ),
                ],
              if (receipt.items.length > 3)
                TextButton(
                  onPressed: () =>
                      setState(() => _itemsExpanded = !_itemsExpanded),
                  child: Text(
                    _itemsExpanded
                        ? 'Show fewer items'
                        : 'Show all ${receipt.items.length} items',
                  ),
                ),
              const Divider(height: PosStyle.roomy),
              _paymentRow('Subtotal', receipt.total + receipt.discount),
              if (receipt.discount > 0)
                _paymentRow('Discount', receipt.discount),
              _paymentRow('Total', receipt.total, large: true),
              _paymentRow('Cash', receipt.cash),
              _paymentRow(
                'Change',
                receipt.change,
                large: true,
                color: PosStyle.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: PosStyle.gap),
        PosSurface(
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Receipt preview', style: PosStyle.cardTitle),
            children: [ReceiptPreview(receipt: receipt)],
          ),
        ),
        const SizedBox(height: PosStyle.gap),
        if (_printing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: PosStyle.small),
          const Text('Sending print job…'),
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
            SizedBox(
              height: 56,
              child: connected
                  ? FilledButton.icon(
                      onPressed: _printing || status.isLoading
                          ? null
                          : () => _print(),
                      icon: const Icon(Icons.print_outlined),
                      label: Text(
                        _printFailed
                            ? 'Retry print'
                            : _printSent
                            ? 'Print receipt again'
                            : 'Print receipt',
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: _printing || status.isLoading
                          ? null
                          : _connect,
                      icon: const Icon(Icons.bluetooth_searching),
                      label: const Text('Connect printer to print'),
                    ),
            ),
            SizedBox(
              height: 56,
              child: OutlinedButton.icon(
                onPressed: _sharing ? null : _share,
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share receipt'),
              ),
            ),
            SizedBox(
              height: 56,
              child: connected
                  ? FilledButton.tonal(
                      onPressed: widget.onDone,
                      child: const Text('New sale'),
                    )
                  : FilledButton(
                      onPressed: widget.onDone,
                      child: const Text('New sale'),
                    ),
            ),
            SizedBox(
              height: 56,
              child: TextButton(
                onPressed: widget.onDone,
                style: TextButton.styleFrom(shape: const StadiumBorder()),
                child: const Text('Skip'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _paymentRow(
    String label,
    int amount, {
    bool large = false,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: PosStyle.ring),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: large ? PosStyle.section : PosStyle.money),
        ),
        Text(
          pesos(amount),
          style: (large ? PosStyle.section : PosStyle.money).copyWith(
            color: color,
          ),
        ),
      ],
    ),
  );
}

class ReceiptPreview extends StatelessWidget {
  const ReceiptPreview({super.key, required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) => PosSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          receipt.shopName,
          textAlign: TextAlign.center,
          style: PosStyle.section,
        ),
        if (receipt.address.isNotEmpty)
          Text(receipt.address, textAlign: TextAlign.center),
        if (receipt.phone.isNotEmpty)
          Text(receipt.phone, textAlign: TextAlign.center),
        if (receipt.tin.isNotEmpty)
          Text(receipt.tin, textAlign: TextAlign.center),
        const Divider(height: PosStyle.roomy),
        if (receipt.duplicate)
          const Text(
            'DUPLICATE COPY',
            textAlign: TextAlign.center,
            style: PosStyle.cardTitle,
          ),
        if (receipt.voided)
          Text('VOID', textAlign: TextAlign.center, style: PosStyle.errorText),
        Text('Receipt #${receipt.receiptNumber}'),
        Text(receipt.createdAt.toLocal().toString().substring(0, 19)),
        if (receipt.showCashier) Text('Cashier: ${receipt.cashier}'),
        if (receipt.showCustomer && receipt.customer != null)
          Text('Customer: ${receipt.customer}'),
        if (receipt.vehicle?.isNotEmpty == true)
          Text('Vehicle: ${receipt.vehicle}'),
        const Divider(height: PosStyle.roomy),
        for (final (index, item) in receipt.items.indexed) ...[
          Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.quantity} x ${pesos(item.price)}',
                  style: PosStyle.subtitle,
                ),
              ),
              Text(pesos(item.quantity * item.price), style: PosStyle.money),
            ],
          ),
          if (receipt.discountText(index) case final text?)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(text, style: PosStyle.body),
            ),
        ],
        const Divider(height: PosStyle.roomy),
        for (final line in receiptPrintLines(
          receipt,
          columns: receiptColumns(receipt.paperWidth),
        ).skipWhile((line) => !line.text.startsWith('Subtotal')))
          Text(
            line.text.trim(),
            textAlign: TextAlign.left,
            style: line.bold ? PosStyle.cardTitle : PosStyle.body,
          ),
        if (receipt.showBarcode)
          RepaintBoundary(
            child: SizedBox(
              height: 64,
              child: CustomPaint(
                painter: _ReceiptBarcodePainter(receipt.receiptNumber),
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    ),
  );
}

class _ReceiptBarcodePainter extends CustomPainter {
  const _ReceiptBarcodePainter(this.value);

  final String value;

  @override
  void paint(Canvas canvas, Size size) {
    final bars = barcode.Barcode.code128()
        .make(value, width: size.width, height: size.height, drawText: false)
        .whereType<barcode.BarcodeBar>();
    final paint = Paint()..color = Colors.black;
    for (final bar in bars) {
      if (bar.black) {
        canvas.drawRect(
          Rect.fromLTWH(bar.left, bar.top, bar.width, bar.height),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ReceiptBarcodePainter oldDelegate) =>
      oldDelegate.value != value;
}

Future<Uint8List> receiptPdf(
  Receipt receipt, {
  PdfPageFormat format = PdfPageFormat.a4,
}) {
  final document = pdf.Document(title: 'Receipt #${receipt.id}');
  document.addPage(
    pdf.MultiPage(
      pageFormat: format,
      build: (_) => [
        for (final line in receiptPrintLines(
          receipt,
          columns: receiptColumns(receipt.paperWidth),
        ))
          pdf.Text(
            line.text,
            textAlign: line.center ? pdf.TextAlign.center : pdf.TextAlign.left,
            style: pdf.TextStyle(
              fontSize: line.doubleHeight ? 16 : 9,
              fontWeight: line.bold
                  ? pdf.FontWeight.bold
                  : pdf.FontWeight.normal,
            ),
          ),
        if (receipt.showBarcode) ...[
          pdf.SizedBox(height: 8),
          pdf.BarcodeWidget(
            data: receipt.receiptNumber,
            barcode: pdf.Barcode.code128(),
            width: 180,
            height: 48,
            drawText: true,
          ),
        ],
      ],
    ),
  );
  return document.save();
}
