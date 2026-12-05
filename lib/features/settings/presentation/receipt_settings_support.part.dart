part of 'receipt_settings_screen.dart';

extension _ReceiptSettingsPresentation on _ReceiptSettingsScreenState {
  Future<void> _changeReceiptLanguage(AppLanguage current) async {
    final l10n = appText(context);
    final selection = await showLanguagePreferenceSheet(
      context,
      selected: current,
      title: l10n.receiptLanguage,
      description: l10n.receiptLanguageDescription,
      defaultOption: l10n.receiptLanguageFollowApp,
    );
    if (selection == null || selection == current || !mounted) return;
    try {
      await ref
          .read(settingsRepositoryProvider)
          .saveReceiptLanguagePreference(selection);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.couldNotSavePreferences)));
    }
  }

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

  Receipt _sampleReceipt(ShopInfo shop) {
    final language = ref.read(receiptLanguageProvider).asData?.value;
    final locale = language?.locale ?? Localizations.localeOf(context);
    final l10n = lookupAppLocalizations(locale);
    return Receipt(
      id: 12345,
      createdAt: DateTime.now(),
      cashier: l10n.sampleCashier,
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
      customer: l10n.sampleCustomer,
      vehicle:
          ref.read(storeTemplateProvider).asData?.value.showCustomerNote == true
          ? l10n.sampleCustomerNote
          : null,
      languageCode: l10n.localeName,
      items: [
        (name: l10n.sampleProductOne, price: 8000, quantity: 2),
        (name: l10n.sampleProductTwo, price: 4500, quantity: 1),
      ],
      total: 17500,
      discount: 500,
      cash: 20000,
    );
  }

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
            Text(appText(context).receiptPreview, style: PosStyle.section),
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
              child: Text(appText(context).close),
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
        appText(context).receiptCouldNotLoadSettings,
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
      Text(appText(context).receiptPageTitle),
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
