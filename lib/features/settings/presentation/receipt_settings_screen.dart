import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/settings_row.dart';
import '../../auth/data/authentication.dart';
import '../../cashier/domain/receipt.dart';
import '../../cashier/presentation/receipt_screen.dart';
import '../../printer/data/printer_repository.dart';
import '../data/settings_repository.dart';

class ReceiptSettingsScreen extends ConsumerStatefulWidget {
  const ReceiptSettingsScreen({super.key});

  @override
  ConsumerState<ReceiptSettingsScreen> createState() =>
      _ReceiptSettingsScreenState();
}

class _ReceiptSettingsScreenState extends ConsumerState<ReceiptSettingsScreen> {
  ReceiptOptions? _original;
  TextEditingController? _footer;
  TextEditingController? _returnPolicy;
  int? _paperWidth;
  int? _copies;
  bool? _showCashier;
  bool? _showCustomer;
  bool? _showBarcode;
  bool? _showDisclaimer;
  bool _saving = false;
  bool _printing = false;
  bool _allowPop = false;
  bool _confirmingLeave = false;
  String? _error;

  bool get _hasChanges {
    final original = _original;
    return original != null &&
        (_paperWidth != original.paperWidth ||
            _copies != original.copies ||
            _showCashier != original.showCashier ||
            _showCustomer != original.showCustomer ||
            _showBarcode != original.showBarcode ||
            _showDisclaimer != original.showDisclaimer ||
            _footer!.text != original.footer ||
            _returnPolicy!.text != original.returnPolicy);
  }

  bool get _isValid =>
      (_footer?.text.length ?? 0) <= 120 &&
      (_returnPolicy?.text.length ?? 0) <= 200;

  void _initialize(ReceiptOptions options) {
    if (_original != null) return;
    _original = options;
    _paperWidth = options.paperWidth;
    _copies = options.copies;
    _showCashier = options.showCashier;
    _showCustomer = options.showCustomer;
    _showBarcode = options.showBarcode;
    _showDisclaimer = options.showDisclaimer;
    _footer = TextEditingController(text: options.footer)
      ..addListener(_changed);
    _returnPolicy = TextEditingController(text: options.returnPolicy)
      ..addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _footer?.dispose();
    _returnPolicy?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_original == null || !_hasChanges || !_isValid || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(settingsRepositoryProvider).saveReceiptOptions((
        paperWidth: _paperWidth!,
        copies: _copies!,
        showCashier: _showCashier!,
        showCustomer: _showCustomer!,
        showBarcode: _showBarcode!,
        showDisclaimer: _showDisclaimer!,
        footer: _footer!.text,
        returnPolicy: _returnPolicy!.text,
      ));
      if (!mounted) return;
      setState(() => _allowPop = true);
      context.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is SettingsException
            ? error.message
            : 'Could not save receipt settings.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _requestClose() async {
    if (_allowPop || _confirmingLeave) return;
    if (!_hasChanges) {
      context.pop();
      return;
    }
    _confirmingLeave = true;
    final discard = await showPosDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your unsaved changes will be lost.'),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep editing'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Discard changes'),
              ),
            ],
          ),
        ],
      ),
    );
    _confirmingLeave = false;
    if (!mounted || discard != true) return;
    setState(() => _allowPop = true);
    context.pop();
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

  Future<void> _previewReceipt(ShopInfo shop) => showPosDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Receipt preview'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: ReceiptPreview(receipt: _sampleReceipt(shop)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _testReceipt(ShopInfo shop) async {
    if (_printing) return;
    setState(() {
      _printing = true;
      _error = null;
    });
    try {
      await ref
          .read(printerRepositoryProvider)
          .printReceipt(_sampleReceipt(shop));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Test receipt sent.')));
      }
    } on PrinterException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Test receipt failed: $error');
    } finally {
      if (mounted) {
        ref.invalidate(printerConnectedProvider);
        setState(() => _printing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(receiptOptionsProvider);
    final shop = ref.watch(shopInfoProvider);
    final currentShopName = ref.watch(shopNameProvider).asData?.value ?? '';
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final connected = ref.watch(printerConnectedProvider).asData?.value == true;

    return options.when(
      loading: () => _loadingPage(currentShopName),
      error: (_, _) => _errorPage(currentShopName),
      data: (value) {
        _initialize(value);
        final shopInfo = shop.asData?.value;
        final shopName = currentShopName.isEmpty
            ? shopInfo?.name ?? ''
            : currentShopName;
        return PopScope(
          canPop: !_hasChanges || _allowPop,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _requestClose();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Back',
                onPressed: _requestClose,
                icon: const Icon(Icons.arrow_back),
              ),
              title: _PageTitle(title: 'Receipt', shopName: shopName),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                _sectionHeader('PAPER AND PRINTING'),
                const SizedBox(height: 16),
                _fieldLabel('Paper width'),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 58, label: Text('58 mm')),
                    ButtonSegment(value: 80, label: Text('80 mm')),
                  ],
                  selected: {_paperWidth!},
                  showSelectedIcon: false,
                  onSelectionChanged: admin
                      ? (selection) =>
                            setState(() => _paperWidth = selection.first)
                      : null,
                ),
                const SizedBox(height: 16),
                _fieldLabel('Copies'),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1')),
                    ButtonSegment(value: 2, label: Text('2')),
                  ],
                  selected: {_copies!},
                  showSelectedIcon: false,
                  onSelectionChanged: admin
                      ? (selection) => setState(() => _copies = selection.first)
                      : null,
                ),
                const SizedBox(height: 24),
                _sectionHeader('TEXT ON RECEIPT'),
                const SizedBox(height: 16),
                _textField(
                  label: 'Footer text',
                  controller: _footer!,
                  enabled: admin,
                  maxLength: 120,
                  placeholder: 'Salamat po! Balik po kayo!',
                  helper: 'Tip: add a thank-you message',
                ),
                const SizedBox(height: 16),
                _textField(
                  label: 'Return / exchange policy',
                  controller: _returnPolicy!,
                  enabled: admin,
                  maxLength: 200,
                  placeholder:
                      'Example: No return without receipt within 7 days',
                ),
                const SizedBox(height: 24),
                _sectionHeader('SHOW ON RECEIPT'),
                const SizedBox(height: 8),
                _switchRow(
                  title: 'Cashier',
                  subtitle: 'Cashier name',
                  icon: Icons.person_outline,
                  value: _showCashier!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showCashier = value),
                ),
                _switchRow(
                  title: 'Customer',
                  subtitle: 'Customer name',
                  icon: Icons.person_add_alt_1_outlined,
                  value: _showCustomer!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showCustomer = value),
                ),
                _switchRow(
                  title: 'Barcode',
                  subtitle: 'Receipt number barcode',
                  icon: Icons.barcode_reader,
                  value: _showBarcode!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showBarcode = value),
                ),
                _switchRow(
                  title: 'Not an official receipt',
                  subtitle: 'Show disclaimer',
                  icon: Icons.info_outline,
                  value: _showDisclaimer!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showDisclaimer = value),
                ),
                const SizedBox(height: 24),
                _sectionHeader('TRY IT'),
                const SizedBox(height: 16),
                AppButtonColumn(
                  children: [
                    OutlinedButton.icon(
                      style: _tryButtonStyle,
                      onPressed: shopInfo == null
                          ? null
                          : () => _previewReceipt(shopInfo),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Preview receipt'),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          style: _tryButtonStyle,
                          onPressed: shopInfo != null && connected && !_printing
                              ? () => _testReceipt(shopInfo)
                              : null,
                          icon: _printing
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.print_outlined),
                          label: Text(
                            _printing ? 'Printing…' : 'Print test receipt',
                          ),
                        ),
                        if (!connected)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Connect a printer first',
                              style: PosStyle.subtitle,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                if (_error case final message?) ...[
                  const SizedBox(height: 16),
                  Text(message, style: PosStyle.errorText),
                ],
              ],
            ),
            bottomNavigationBar: AnimatedPadding(
              duration: PosStyle.transition,
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: AppButtonColumn(
                    children: [
                      if (admin)
                        FilledButton(
                          style: _saveButtonStyle,
                          onPressed: _hasChanges && _isValid && !_saving
                              ? _save
                              : null,
                          child: Text(_saving ? 'Saving…' : 'Save'),
                        ),
                      OutlinedButton(
                        style: _saveButtonStyle,
                        onPressed: _saving ? null : _requestClose,
                        child: Text(admin ? 'Cancel' : 'Back'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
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
      title: _PageTitle(title: 'Receipt', shopName: shopName),
    ),
    body: const Center(child: CircularProgressIndicator()),
  );

  Widget _errorPage(String shopName) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      title: _PageTitle(title: 'Receipt', shopName: shopName),
    ),
    body: Center(
      child: PosState(
        'Could not load receipt settings.',
        Icons.error_outline,
        onRetry: () => ref.invalidate(receiptOptionsProvider),
      ),
    ),
  );

  static final _tryButtonStyle = OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(56),
  );
  static final _saveButtonStyle = OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(56),
  );
}

class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, required this.shopName});

  final String title;
  final String shopName;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(title),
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
