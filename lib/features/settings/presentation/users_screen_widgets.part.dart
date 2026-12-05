part of 'users_screen.dart';

class _CashierStatus extends StatelessWidget {
  const _CashierStatus({required this.account});

  final UserAccount account;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: PosStyle.small,
    runSpacing: PosStyle.ring,
    children: [
      PosChip(appText(context).loginCashier, icon: Icons.person_outline),
      PosChip(
        !account.active
            ? appText(context).usersDeactivated
            : account.mustChangePin
            ? appText(context).usersMustChangePin
            : appText(context).usersActive,
        icon: !account.active
            ? Icons.block_outlined
            : account.mustChangePin
            ? Icons.password_outlined
            : Icons.check_circle_outline,
        tone: !account.active
            ? PosTone.error
            : account.mustChangePin
            ? PosTone.low
            : PosTone.success,
      ),
    ],
  );
}
