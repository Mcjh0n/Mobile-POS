part of 'receipt_settings_screen.dart';

extension _ReceiptSettingsPresentation on _ReceiptSettingsScreenState {
  ReceiptOptions get _draftOptions => (
    paperWidth: _paperWidth!,
    copies: _copies!,
    showCashier: _showCashier!,
    showCustomer: _showCustomer!,
    showBarcode: _showBarcode!,
    showDisclaimer: _showDisclaimer!,
    footer: _footer!.text,
    returnPolicy: _returnPolicy!.text,
  );

  Receipt _sampleReceipt(ShopInfo shop) => Receipt(
    id: 12345,
    createdAt: DateTime.now(),
    cashier: 'Sample Cashier',
    shopName: shop.name,
    address: shop.address,
    phone: shop.phone,
    tin: shop.tin,
    footer: _draftOptions.footer,
    returnPolicy: _draftOptions.returnPolicy,
    paperWidth: _draftOptions.paperWidth,
    copies: _draftOptions.copies,
    showCashier: _draftOptions.showCashier,
    showCustomer: _draftOptions.showCustomer,
    showBarcode: _draftOptions.showBarcode,
    showDisclaimer: _draftOptions.showDisclaimer,
    customer: 'Sample Customer',
    vehicle: 'Motorcycle · ABC 1234',
    items: const [
      (name: 'Oil Filter', price: 8000, quantity: 2),
      (name: 'Spark Plug', price: 4500, quantity: 1),
    ],
    total: 17500,
    discount: 500,
    cash: 20000,
  );

  Future<void> _previewReceipt(ShopInfo shop) {
    final receipt = _sampleReceipt(shop);
    return showPosSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          PosStyle.inset,
          PosStyle.zero,
          PosStyle.inset,
          PosStyle.inset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Receipt preview', style: PosStyle.section),
            const SizedBox(height: PosStyle.gap),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: PosStyle.receiptPaperMuted,
                  borderRadius: PosStyle.cardRadius,
                ),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(PosStyle.gap),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: receipt.paperWidth == 58 ? 240 : 320,
                      ),
                      child: ReceiptPreview(receipt: receipt),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: PosStyle.gap),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) =>
      Text(title, style: PosStyle.sectionLabel);

  Widget _fieldLabel(String label) => Text(label, style: PosStyle.cardTitle);

  Widget _textField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    required int maxLength,
    required String placeholder,
    String? helper,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _fieldLabel(label),
      const SizedBox(height: 8),
      TextField(
        controller: controller,
        enabled: enabled,
        maxLength: maxLength,
        minLines: 2,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: placeholder),
      ),
      if (helper != null) ...[
        const SizedBox(height: 4),
        Text(helper, style: PosStyle.subtitle),
      ],
    ],
  );

  Widget _switchRow({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) => SettingsRow(
    icon: icon,
    title: title,
    subtitle: subtitle,
    trailingWidth: 56,
    trailing: MergeSemantics(
      child: Semantics(
        label: title,
        child: Switch(
          activeThumbColor: PosStyle.blue,
          value: value,
          onChanged: enabled ? onChanged : null,
        ),
      ),
    ),
  );

  Widget _loadingPage(String shopName) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      title: _ReceiptPageTitle(shopName: shopName),
    ),
    body: const Center(child: CircularProgressIndicator()),
  );

  Widget _errorPage(String shopName) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      title: _ReceiptPageTitle(shopName: shopName),
    ),
    body: Center(
      child: PosState(
        'Could not load receipt settings.',
        Icons.error_outline,
        onRetry: () => ref.invalidate(receiptOptionsProvider),
      ),
    ),
  );
}

class _ReceiptPageTitle extends StatelessWidget {
  const _ReceiptPageTitle({required this.shopName});

  final String shopName;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Receipt'),
      if (shopName.isNotEmpty)
        Text(
          shopName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PosStyle.subtitle.copyWith(
            color: PosStyle.white,
            fontSize: 14,
          ),
        ),
    ],
  );
}
