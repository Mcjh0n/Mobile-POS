import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_text.dart';
import '../../../core/db/app_database.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_fields.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../data/authentication.dart';
import '../data/recovery_repository.dart';
import '../domain/session.dart';
import 'auth_notice.dart';

final _recoveryRoleProvider = FutureProvider.autoDispose.family<bool, int>(
  (ref, userId) => ref.watch(recoveryRepositoryProvider).isAdminUser(userId),
);

class ForgotPinScreen extends ConsumerStatefulWidget {
  const ForgotPinScreen({super.key, this.initialUserId});
  final int? initialUserId;

  @override
  ConsumerState<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends ConsumerState<ForgotPinScreen> {
  final _code = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  int? _selectedUserId;

  @override
  void dispose() {
    _code.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _recover(int userId, String name) async {
    if (_pin.text != _confirm.text) {
      setState(() => _error = appText(context).forgotPinMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(recoveryRepositoryProvider)
          .recoverAdmin(userId: userId, code: _code.text, newPin: _pin.text);
      if (!mounted) return;
      if (!result.success) {
        setState(() => _error = appText(context).forgotCouldNotRecover);
        return;
      }
      ref
          .read(sessionProvider.notifier)
          .completeRecovery(
            userId: userId,
            name: result.name ?? name,
            recoveryCode: result.recoveryCode!,
          );
    } catch (_) {
      if (mounted) {
        setState(() => _error = appText(context).forgotCouldNotRecover);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = ref.watch(loginUsersProvider);
    return Scaffold(
      appBar: AppPageBar(
        title: l10n.forgotTitle,
        shop: shop,
        onBack: _busy ? null : _back,
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpace.page,
          children: [
            users.when(
              loading: LoadingSkeleton.new,
              error: (_, _) => ErrorState(
                message: l10n.forgotCouldNotLoadUsers,
                retry: () => ref.invalidate(loginUsersProvider),
              ),
              data: _accounts,
            ),
          ],
        ),
      ),
    );
  }

  Widget _accounts(List<LoginUser> accounts) {
    final currentId = _selectedUserId ?? widget.initialUserId;
    final user =
        accounts.where((item) => item.id == currentId).firstOrNull ??
        accounts.where((item) => item.id == widget.initialUserId).firstOrNull ??
        accounts.firstOrNull;
    if (user == null) {
      return EmptyState(
        message: appText(context).forgotNoUsers,
        icon: Icons.person_off_outlined,
        actionLabel: appText(context).forgotBackToSignIn,
        onAction: _back,
      );
    }
    final role = ref.watch(_recoveryRoleProvider(user.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppDropdownField<int>(
          label: appText(context).loginAccount,
          options: {for (final account in accounts) account.id: account.name},
          value: user.id,
          onChanged: _busy
              ? null
              : (id) => setState(() {
                  _selectedUserId = id;
                  _error = null;
                }),
        ),
        const SizedBox(height: AppSpace.xl),
        role.when(
          loading: LoadingSkeleton.new,
          error: (_, _) => ErrorState(
            message: appText(context).forgotCouldNotCheckAccount,
            retry: () => ref.invalidate(_recoveryRoleProvider(user.id)),
          ),
          data: (isAdmin) => isAdmin ? _ownerForm(user) : _cashierHelp(),
        ),
      ],
    );
  }

  Widget _cashierHelp() => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.person_outline,
          size: AppSpace.icon,
          color: AppColors.info,
        ),
        const SizedBox(height: AppSpace.md),
        Text(appText(context).forgotAskOwner, style: AppType.section),
        const SizedBox(height: AppSpace.sm),
        Text(appText(context).forgotTemporaryPin, style: AppType.body),
        const SizedBox(height: AppSpace.md),
        AppButton(label: appText(context).forgotBackToSignIn, onPressed: _back),
      ],
    ),
  );

  Widget _ownerForm(LoginUser user) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(appText(context).forgotUseRecoveryCode, style: AppType.section),
      const SizedBox(height: AppSpace.md),
      AppTextField(
        label: appText(context).forgotRecoveryCode,
        controller: _code,
        enabled: !_busy,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: AppSpace.md),
      _pinField(
        appText(context).pinNew,
        _pin,
        helper: appText(context).pinStrengthHint,
      ),
      const SizedBox(height: AppSpace.md),
      _pinField(appText(context).pinConfirmNew, _confirm),
      if (_error case final error?) ...[
        const SizedBox(height: AppSpace.md),
        AuthNotice(message: error),
      ],
      const SizedBox(height: AppSpace.xl),
      AppButton(
        label: _busy
            ? appText(context).pleaseWait
            : appText(context).forgotResetPin,
        loading: _busy,
        onPressed:
            _busy ||
                _code.text.isEmpty ||
                _pin.text.length != 4 ||
                _confirm.text.length != 4
            ? null
            : () => _recover(user.id, user.name),
      ),
    ],
  );

  Widget _pinField(
    String label,
    TextEditingController controller, {
    String? helper,
  }) => AppTextField(
    label: label,
    controller: controller,
    helper: helper,
    enabled: !_busy,
    obscureText: true,
    keyboardType: TextInputType.number,
    formatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    onChanged: (_) => setState(() {}),
  );
}
