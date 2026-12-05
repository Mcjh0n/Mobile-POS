import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/config/app_language.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/settings_row.dart';
import '../../auth/data/authentication.dart';
import '../../cashier/domain/receipt.dart';
import '../../cashier/presentation/receipt_screen.dart';
import '../../printer/data/printer_repository.dart';
import '../data/settings_repository.dart';
import 'settings_preferences_sheet.dart';
import '../../../l10n/generated/app_localizations.dart';

part 'receipt_settings_support.part.dart';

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
        _error = appText(context).receiptCouldNotSaveSettings;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appText(context).receiptTestSent)),
        );
      }
    } on PrinterException {
      if (mounted) {
        setState(() => _error = appText(context).receiptTestFailed);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = appText(context).receiptTestFailed);
      }
    } finally {
      if (mounted) {
        ref.invalidate(printerConnectedProvider);
        setState(() => _printing = false);
      }
    }
  }

  Future<void> _requestClose() async {
    if (_allowPop || _confirmingLeave) return;
    if (!_hasChanges) {
      context.pop();
      return;
    }
    _confirmingLeave = true;
    final l10n = appText(context);
    final discard = await showPosDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shopInfoDiscardTitle),
        content: Text(l10n.shopInfoDiscardMessage),
        actions: [
          AppButtonColumn(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.shopInfoKeepEditing),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.shopInfoDiscard),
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

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final language = ref.watch(receiptLanguageProvider).asData?.value;
    final options = ref.watch(receiptOptionsProvider);
    final shop = ref.watch(shopInfoProvider);
    final currentShopName = ref.watch(shopNameProvider).asData?.value ?? '';
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final connected = ref.watch(printerConnectedProvider).asData?.value == true;

    return options.when(
      loading: () => _loadingPage(localizedShopName(context, currentShopName)),
      error: (_, _) => _errorPage(localizedShopName(context, currentShopName)),
      data: (value) {
        _initialize(value);
        final shopInfo = shop.asData?.value;
        final shopName = localizedShopName(
          context,
          currentShopName.isEmpty ? shopInfo?.name ?? '' : currentShopName,
        );
        return PopScope(
          canPop: !_hasChanges || _allowPop,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _requestClose();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            appBar: AppBar(
              leading: IconButton(
                tooltip: l10n.shopInfoBack,
                onPressed: _requestClose,
                icon: const Icon(Icons.arrow_back),
              ),
              title: _ReceiptPageTitle(shopName: shopName),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(
                PosStyle.inset,
                PosStyle.formGap,
                PosStyle.inset,
                PosStyle.roomy,
              ),
              children: [
                _sectionHeader(l10n.receiptPaperPrinting),
                const SizedBox(height: 16),
                _fieldLabel(l10n.receiptPaperWidth),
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
                _fieldLabel(l10n.receiptCopies),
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
                _sectionHeader(l10n.receiptTextSection),
                if (language != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.language_outlined),
                    title: Text(l10n.receiptLanguage),
                    subtitle: Text(
                      language == AppLanguage.system
                          ? l10n.receiptLanguageFollowApp
                          : languageName(l10n, language),
                    ),
                    trailing: admin ? const Icon(Icons.chevron_right) : null,
                    onTap: admin
                        ? () => _changeReceiptLanguage(language)
                        : null,
                  ),
                const SizedBox(height: 16),
                _textField(
                  label: l10n.receiptFooterText,
                  controller: _footer!,
                  enabled: admin,
                  maxLength: 120,
                  placeholder: l10n.receiptFooterExample,
                  helper: l10n.receiptFooterTip,
                ),
                const SizedBox(height: 16),
                _textField(
                  label: l10n.receiptReturnPolicy,
                  controller: _returnPolicy!,
                  enabled: admin,
                  maxLength: 200,
                  placeholder: l10n.receiptReturnExample,
                ),
                const SizedBox(height: 24),
                _sectionHeader(l10n.receiptShowSection),
                const SizedBox(height: 8),
                _switchRow(
                  title: l10n.receiptCashierTitle,
                  subtitle: l10n.receiptCashierName,
                  icon: Icons.person_outline,
                  value: _showCashier!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showCashier = value),
                ),
                _switchRow(
                  title: l10n.receiptCustomerTitle,
                  subtitle: l10n.receiptCustomerName,
                  icon: Icons.person_add_alt_1_outlined,
                  value: _showCustomer!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showCustomer = value),
                ),
                _switchRow(
                  title: l10n.receiptBarcodeTitle,
                  subtitle: l10n.receiptNumberBarcode,
                  icon: Icons.barcode_reader,
                  value: _showBarcode!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showBarcode = value),
                ),
                _switchRow(
                  title: l10n.receiptOfficialDisclaimerTitle,
                  subtitle: l10n.receiptShowDisclaimer,
                  icon: Icons.info_outline,
                  value: _showDisclaimer!,
                  enabled: admin,
                  onChanged: (value) => setState(() => _showDisclaimer = value),
                ),
                const SizedBox(height: 24),
                _sectionHeader(l10n.receiptTryIt),
                const SizedBox(height: 16),
                AppButtonColumn(
                  children: [
                    OutlinedButton.icon(
                      style: _tryButtonStyle,
                      onPressed: shopInfo == null
                          ? null
                          : () => _previewReceipt(shopInfo),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text(l10n.receiptPreviewButton),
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
                            _printing
                                ? l10n.receiptPrinting
                                : l10n.receiptPrintTest,
                          ),
                        ),
                        if (!connected)
                          Padding(
                            padding: EdgeInsets.only(top: PosStyle.small),
                            child: Text(
                              l10n.printerConnectFirst,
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
                  padding: const EdgeInsets.fromLTRB(
                    PosStyle.inset,
                    PosStyle.small,
                    PosStyle.inset,
                    PosStyle.gap,
                  ),
                  child: AppButtonColumn(
                    children: [
                      if (admin)
                        FilledButton(
                          style: _saveButtonStyle,
                          onPressed: _hasChanges && _isValid && !_saving
                              ? _save
                              : null,
                          child: Text(_saving ? l10n.saving : l10n.save),
                        ),
                      OutlinedButton(
                        style: _saveButtonStyle,
                        onPressed: _saving ? null : _requestClose,
                        child: Text(admin ? l10n.cancel : l10n.shopInfoBack),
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

  static final _tryButtonStyle = OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(56),
  );
  static final _saveButtonStyle = OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(56),
  );
}
