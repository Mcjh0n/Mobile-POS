import 'package:flutter/material.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/design_tokens.dart';
import '../domain/session.dart';

class LoginAccountPicker extends StatelessWidget {
  const LoginAccountPicker({
    super.key,
    required this.accounts,
    required this.selected,
    required this.onSelected,
  });

  final List<LoginUser> accounts;
  final int? selected;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Select user',
    container: true,
    child: SizedBox(
      height: AppSpace.accountChip,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: accounts.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
          itemBuilder: (context, index) {
            final user = accounts[index];
            return SizedBox(
              width: (constraints.maxWidth - AppSpace.sm) / 2,
              child: _AccountChip(
                user: user,
                selected: user.id == selected,
                onPressed: onSelected == null
                    ? null
                    : () => onSelected!(user.id),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _AccountChip extends StatelessWidget {
  const _AccountChip({
    required this.user,
    required this.selected,
    required this.onPressed,
  });

  final LoginUser user;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final brand = Theme.of(context).colorScheme.primary;
    final (label, icon) = switch (user.displayRole) {
      UserRole.admin => ('Owner', Icons.admin_panel_settings_outlined),
      UserRole.cashier => ('Cashier', Icons.point_of_sale_outlined),
      null => ('Account', Icons.person_outline),
    };
    return Semantics(
      key: selected ? ValueKey<int?>(user.id) : null,
      selected: selected,
      child: OutlinedButton(
        key: ValueKey('login-account-${user.id}'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
          side: BorderSide(
            color: selected ? brand : AppColors.border,
            width: selected ? AppSpace.outline * 2 : AppSpace.outline,
          ),
          shape: const StadiumBorder(),
          backgroundColor: selected ? AppColors.infoSurface : AppColors.surface,
          foregroundColor: AppColors.text,
          disabledForegroundColor: AppColors.secondary,
        ),
        child: Tooltip(
          message: user.name,
          excludeFromSemantics: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                user.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.row.copyWith(height: 1.1),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: AppSpace.icon, color: AppColors.info),
                    const SizedBox(width: AppSpace.xs),
                    Text(label, style: AppType.secondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
