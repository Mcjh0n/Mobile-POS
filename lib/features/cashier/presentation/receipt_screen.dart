import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pdf;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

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
    } catch (_) {
      if (!mounted) return;
      _printFailed = true;
      _printMessage = 'Could not print the receipt. The sale is saved.';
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
      final bytes = await _receiptPdf(receipt, PdfPageFormat.a4);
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
    final supported = ref.watch(printerRepositoryProvider).supported;
    final status = ref.watch(printerConnectedProvider);
    final connected = status.asData?.value == true;
    return ListView(
      padding: posPagePadding(context),
      children: [
        Icon(Icons.check_circle_outline, size: 56, color: PosStyle.success),
        const SizedBox(height: PosStyle.gap),
        Text(
          'Payment complete',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const Center(
          child: PosChip(
            'Paid',
            icon: Icons.check_circle_outline,
            tone: PosTone.success,
          ),
        ),
        Text('Receipt #${receipt.id}', textAlign: TextAlign.center),
        const SizedBox(height: PosStyle.roomy),
        for (final (label, amount) in _totals(receipt))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: Text(pesos(amount)),
          ),
        const SizedBox(height: PosStyle.inset),
        if (_printMessage case final message?) ...[
          Text(message),
          const SizedBox(height: PosStyle.small),
        ],
        if (supported && !connected)
          FilledButton.icon(
            onPressed: _printing || status.isLoading ? null : _connect,
            icon: const Icon(Icons.bluetooth_searching),
            label: Text(
              status.isLoading ? 'Checking printer...' : 'Connect printer',
            ),
          ),
        if (connected || _printFailed)
          FilledButton.icon(
            onPressed: _printing || !connected ? null : () => _print(),
            icon: const Icon(Icons.print_outlined),
            label: Text(
              _printFailed
                  ? 'Retry print'
                  : _printSent
                  ? 'Print again'
                  : 'Print',
            ),
          ),
        OutlinedButton.icon(
          onPressed: _sharing ? null : _share,
          icon: const Icon(Icons.share_outlined),
          label: const Text('Share receipt'),
        ),
        TextButton(onPressed: widget.onDone, child: const Text('Skip')),
      ],
    );
  }
}

List<(String, int)> _totals(Receipt receipt) => [
  if (receipt.discount > 0) ('Discount', receipt.discount),
  ('Total', receipt.total),
  ('Cash received', receipt.cash),
  ('Change / Sukli', receipt.change),
];

Future<Uint8List> _receiptPdf(Receipt receipt, PdfPageFormat format) {
  final document = pdf.Document(title: 'Receipt #${receipt.id}');
  document.addPage(
    pdf.MultiPage(
      pageFormat: format,
      header: (_) => pdf.Column(
        crossAxisAlignment: pdf.CrossAxisAlignment.start,
        children: [
          pdf.Text(
            receipt.shopName,
            style: pdf.TextStyle(fontSize: 18, fontWeight: pdf.FontWeight.bold),
          ),
          if (receipt.address.isNotEmpty) pdf.Text(receipt.address),
          pdf.SizedBox(height: PosStyle.small),
          pdf.Text('Receipt #${receipt.id}'),
          pdf.Text(receipt.createdAt.toString().substring(0, 19)),
          pdf.Text('Cashier: ${receipt.cashier}'),
          pdf.SizedBox(height: PosStyle.gap),
        ],
      ),
      build: (_) => [
        pdf.Table(
          columnWidths: const {1: pdf.FixedColumnWidth(70)},
          children: [
            for (final item in receipt.items)
              pdf.TableRow(
                children: [
                  pdf.Padding(
                    padding: const pdf.EdgeInsets.only(bottom: 6),
                    child: pdf.Text(
                      '${item.name}\n${item.quantity} x ${pesos(item.price)}',
                    ),
                  ),
                  pdf.Text(
                    pesos(item.price * item.quantity),
                    textAlign: pdf.TextAlign.right,
                  ),
                ],
              ),
          ],
        ),
        pdf.Divider(),
        for (final (label, amount) in _totals(receipt))
          pdf.Row(
            mainAxisAlignment: pdf.MainAxisAlignment.spaceBetween,
            children: [pdf.Text(label), pdf.Text(pesos(amount))],
          ),
        if (receipt.footer.isNotEmpty) ...[
          pdf.SizedBox(height: PosStyle.gap),
          pdf.Text(receipt.footer),
        ],
      ],
    ),
  );
  return document.save();
}
