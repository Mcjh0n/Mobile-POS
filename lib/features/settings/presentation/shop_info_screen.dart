import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button_column.dart';
import '../../auth/data/authentication.dart';
import '../data/settings_repository.dart';

class ShopInfoScreen extends ConsumerStatefulWidget {
  const ShopInfoScreen({super.key});

  @override
  ConsumerState<ShopInfoScreen> createState() => _ShopInfoScreenState();
}

class _ShopInfoScreenState extends ConsumerState<ShopInfoScreen> {
  ShopInfo? _original;
  TextEditingController? _name;
  TextEditingController? _address;
  TextEditingController? _phone;
  TextEditingController? _tin;
  bool _saving = false;
  bool _allowPop = false;
  bool _confirmingLeave = false;
  String? _error;

  bool get _hasChanges =>
      _original != null &&
      (_name!.text != _original!.name ||
          _address!.text != _original!.address ||
          _phone!.text != _original!.phone ||
          _tin!.text != _original!.tin);

  bool get _isValid => _name?.text.trim().isNotEmpty == true;

  void _initialize(ShopInfo shop) {
    if (_original != null) return;
    _original = shop;
    _name = TextEditingController(text: shop.name)..addListener(_changed);
    _address = TextEditingController(text: shop.address)..addListener(_changed);
    _phone = TextEditingController(text: shop.phone)..addListener(_changed);
    _tin = TextEditingController(text: shop.tin)..addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _name?.dispose();
    _address?.dispose();
    _phone?.dispose();
    _tin?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final original = _original;
    if (original == null || !_isValid || !_hasChanges || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(settingsRepositoryProvider).saveShop((
        name: _name!.text,
        address: _address!.text,
        phone: _phone!.text,
        tin: _tin!.text,
      ));
      if (!mounted) return;
      setState(() => _allowPop = true);
      context.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is SettingsException
            ? error.message
            : 'Could not save shop info.';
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

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(sessionProvider)?.isAdmin == true;
    final shop = ref.watch(shopInfoProvider);
    final currentShopName = ref.watch(shopNameProvider).asData?.value ?? '';
    return shop.when(
      loading: () => _loadingPage(currentShopName),
      error: (_, _) => _errorPage(currentShopName),
      data: (info) {
        _initialize(info);
        final shopName = currentShopName.isEmpty ? info.name : currentShopName;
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
              title: _PageTitle(title: 'Shop info', shopName: shopName),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(
                PosStyle.inset,
                PosStyle.formGap,
                PosStyle.inset,
                PosStyle.roomy,
              ),
              children: [
                _field(
                  label: 'Shop name',
                  controller: _name!,
                  enabled: admin,
                  maxLength: 100,
                  hint: 'Enter shop name',
                  helper: 'Shown in the app header and on receipts.',
                ),
                const SizedBox(height: 16),
                _field(
                  label: 'Address',
                  controller: _address!,
                  enabled: admin,
                  maxLength: 250,
                  maxLines: 2,
                  hint: 'Enter shop address',
                  helper: 'Printed beneath the shop name.',
                ),
                const SizedBox(height: 16),
                _field(
                  label: 'Phone',
                  controller: _phone!,
                  enabled: admin,
                  maxLength: 40,
                  hint: 'Enter phone number',
                  helper: 'Optional contact number shown on receipts.',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                _field(
                  label: 'TIN / permit text',
                  controller: _tin!,
                  enabled: admin,
                  maxLength: 120,
                  hint: 'Enter TIN or permit text',
                  helper: 'Optional text printed on receipts.',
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
                          onPressed: _hasChanges && _isValid && !_saving
                              ? _save
                              : null,
                          child: Text(_saving ? 'Saving…' : 'Save'),
                        ),
                      OutlinedButton(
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

  Widget _field({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    required int maxLength,
    required String hint,
    required String helper,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: PosStyle.cardTitle),
      const SizedBox(height: 8),
      TextField(
        controller: controller,
        enabled: enabled,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: hint),
      ),
      const SizedBox(height: 4),
      Text(helper, style: PosStyle.subtitle),
    ],
  );

  Widget _loadingPage(String shopName) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      title: _PageTitle(title: 'Shop info', shopName: shopName),
    ),
    body: const Center(child: CircularProgressIndicator()),
  );

  Widget _errorPage(String shopName) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      title: _PageTitle(title: 'Shop info', shopName: shopName),
    ),
    body: Center(
      child: PosState(
        'Could not load shop info.',
        Icons.error_outline,
        onRetry: () => ref.invalidate(shopInfoProvider),
      ),
    ),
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
