import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_pin_dialog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';
import '../../inventory/domain/product.dart';
import '../../printer/data/printer_repository.dart';
import '../data/sales_repository.dart';
import '../domain/sales_report.dart';
import 'sales_screen.dart';

class SaleDetailScreen extends ConsumerStatefulWidget {
  const SaleDetailScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends ConsumerState<SaleDetailScreen> {
  bool _busy = false;
  bool _reprintFailed = false;

  Future<void> _reverse(SaleReversal kind) async {
    setState(() => _busy = true);
    try {
      final verb = kind == SaleReversal.voided ? 'Void' : 'Refund';
      final pin = await requestAdminPin(
        context,
        title: '$verb receipt #${widget.id}',
        description:
            'This will reverse the full sale and return all items to stock.',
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
            final active = sale.reversal == null;
            final supported =
                admin &&
                active &&
                ref.watch(printerRepositoryProvider).supported;
            final connection = supported
                ? ref.watch(printerConnectedProvider)
                : null;
            final connected = connection?.asData?.value == true;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Receipt #${sale.id}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  saleDateTime(context, sale.createdAt),
                  style: PosStyle.subtitle,
                ),
                Text('Cashier: ${sale.cashier}'),
                Text(sale.reversal?.label ?? 'Completed'),
                const Divider(height: 32),
                for (final item in receipt.items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: PosLabeledMoney(
                      '${item.quantity} x ',
                      pesos(item.price),
                    ),
                    trailing: Text(
                      pesos(item.quantity * item.price),
                      style: PosStyle.money,
                    ),
                  ),
                const Divider(height: 32),
                _amount('Discount', receipt.discount),
                _amount('Total', receipt.total),
                _amount('Cash received', receipt.cash),
                _amount('Change / Sukli', receipt.change),
                if (admin && active) ...[
                  const SizedBox(height: 16),
                  if (supported)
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
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _reverse(SaleReversal.voided),
                        child: const Text('Void sale'),
                      ),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _reverse(SaleReversal.refunded),
                        child: const Text('Refund sale'),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _amount(String label, int amount) =>
      PosMoneyRow(label: label, amount: pesos(amount), grand: label == 'Total');
}
