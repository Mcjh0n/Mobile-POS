part of 'audit_log_screen.dart';

String _auditCategory(String action, AppLocalizations l10n) {
  final key = action.toLowerCase();
  if (key.contains('failed') || key == 'lockout' || key.contains('locked')) {
    return l10n.auditCategoryFailedAttempts;
  }
  if (key.contains('login') ||
      key.contains('pin') ||
      key.contains('recovery')) {
    return l10n.auditCategoryAccount;
  }
  if (key.contains('product') ||
      key.contains('stock') ||
      key.contains('price')) {
    return l10n.auditCategoryInventory;
  }
  if (key.contains('sale') ||
      key.contains('discount') ||
      key.contains('receipt_reprinted')) {
    return l10n.auditCategorySales;
  }
  if (key.contains('excel') ||
      key.contains('backup') ||
      key.contains('restore')) {
    return l10n.auditCategoryData;
  }
  if (key.contains('user') ||
      key.contains('shop') ||
      key.contains('setting') ||
      key.contains('printer')) {
    return l10n.auditCategorySettings;
  }
  return l10n.auditCategoryOther;
}

class _AuditRadioRow extends StatelessWidget {
  const _AuditRadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PosStyle.rowHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PosStyle.inset),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: PosStyle.secondary),
                const SizedBox(width: PosStyle.gap),
              ],
              Expanded(child: Text(label, style: PosStyle.body)),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? PosStyle.blue : PosStyle.secondary,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AuditSheetLoading extends StatelessWidget {
  const _AuditSheetLoading({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(PosStyle.inset),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: PosStyle.section),
        const PosSkeleton(),
      ],
    ),
  );
}

class _AuditSheetError extends StatelessWidget {
  const _AuditSheetError({required this.title, required this.onRetry});
  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(PosStyle.inset),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: PosStyle.section),
        const SizedBox(height: PosStyle.gap),
        Text(appText(context).auditCouldNotLoadFilter),
        TextButton(
          onPressed: onRetry,
          child: Text(appText(context).inventoryRetry),
        ),
      ],
    ),
  );
}
