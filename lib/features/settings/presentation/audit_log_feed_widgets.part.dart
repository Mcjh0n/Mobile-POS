part of 'audit_log_screen.dart';

class _AuditDayGroup {
  const _AuditDayGroup({required this.date, required this.entries});
  final DateTime date;
  final List<AuditLogEntry> entries;
}

class _AuditDayHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _AuditDayHeaderDelegate({required this.label});
  final String label;

  @override
  double get minExtent => 42;

  @override
  double get maxExtent => 42;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Container(
    color: PosStyle.background,
    padding: const EdgeInsets.symmetric(horizontal: PosStyle.inset),
    alignment: Alignment.centerLeft,
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: PosStyle.chipText.copyWith(color: PosStyle.secondary),
    ),
  );

  @override
  bool shouldRebuild(_AuditDayHeaderDelegate oldDelegate) =>
      label != oldDelegate.label;
}

class _AuditDayCard extends StatelessWidget {
  const _AuditDayCard({required this.entries, required this.onTap});
  final List<AuditLogEntry> entries;
  final ValueChanged<AuditLogEntry> onTap;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: PosStyle.white,
      borderRadius: PosStyle.cardRadius,
      border: Border.all(color: PosStyle.border),
    ),
    child: Column(
      children: [
        for (var index = 0; index < entries.length; index++) ...[
          if (index > 0)
            const Divider(
              height: 1,
              thickness: 1,
              indent: 68,
              endIndent: PosStyle.inset,
              color: PosStyle.chip,
            ),
          _AuditEventRow(
            entry: entries[index],
            onTap: () => onTap(entries[index]),
          ),
        ],
      ],
    ),
  );
}

class _AuditEventRow extends StatelessWidget {
  const _AuditEventRow({required this.entry, required this.onTap});
  final AuditLogEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final appearance = _auditAppearance(entry.action);
    final category = _auditCategory(entry.action, appText(context));
    final subtitle = _auditSubtitle(entry, appText(context));
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(entry.createdAt.toLocal()));
    final l10n = appText(context);
    return Semantics(
      button: true,
      label: l10n.auditSemanticEvent(
        category,
        auditActionTitle(context, entry.action),
        subtitle,
        time,
      ),
      child: Material(
        color: PosStyle.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: PosStyle.cardRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PosStyle.inset,
                vertical: PosStyle.gap,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: appearance.tint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      appearance.icon,
                      size: 22,
                      color: appearance.foreground,
                    ),
                  ),
                  const SizedBox(width: PosStyle.gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          auditActionTitle(context, entry.action),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: PosStyle.rowTitle.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              appearance.icon,
                              size: PosStyle.smallIcon,
                              color: appearance.foreground,
                            ),
                            const SizedBox(width: PosStyle.small),
                            Flexible(
                              child: Text(
                                category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PosStyle.chartLabel.copyWith(
                                  color: appearance.foreground,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: PosStyle.subtitle,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: PosStyle.small),
                  Text(
                    time,
                    maxLines: 1,
                    style: PosStyle.chartLabel.copyWith(
                      color: PosStyle.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _auditSubtitle(AuditLogEntry entry, AppLocalizations l10n) {
  final actor = entry.actorName.trim().isEmpty
      ? l10n.auditSystem
      : entry.actorName.trim();
  final target = redactAuditSensitiveText(entry.target).trim();
  final details = redactAuditSensitiveText(entry.details).trim();
  final parts = <String>[actor];
  if (target.isNotEmpty && target.toLowerCase() != actor.toLowerCase()) {
    parts.add(target);
  }
  if (details.isNotEmpty && details.toLowerCase() != target.toLowerCase()) {
    parts.add(details);
  }
  return parts.join(' · ');
}

({IconData icon, Color foreground, Color tint}) _auditAppearance(
  String action,
) {
  final key = action.toLowerCase();
  if (key.contains('failed') || key == 'lockout' || key.contains('locked')) {
    return (
      icon: Icons.warning_amber_rounded,
      foreground: PosStyle.error,
      tint: PosStyle.errorTint,
    );
  }
  if (key.contains('login') ||
      key.contains('pin') ||
      key.contains('recovery')) {
    return (
      icon: Icons.shield_outlined,
      foreground: PosStyle.blue,
      tint: PosStyle.blueTint,
    );
  }
  if (key.contains('product') ||
      key.contains('stock') ||
      key.contains('price')) {
    return (
      icon: Icons.inventory_2_outlined,
      foreground: PosStyle.success,
      tint: PosStyle.successTint,
    );
  }
  if (key.contains('sale') ||
      key.contains('discount') ||
      key.contains('receipt')) {
    return (
      icon: Icons.receipt_long_outlined,
      foreground: PosStyle.auditOrange,
      tint: PosStyle.auditOrangeTint,
    );
  }
  if (key.contains('excel') ||
      key.contains('backup') ||
      key.contains('restore')) {
    return (
      icon: Icons.cloud_outlined,
      foreground: PosStyle.secondary,
      tint: PosStyle.chip,
    );
  }
  if (key.contains('user') ||
      key.contains('shop') ||
      key.contains('setting') ||
      key.contains('printer')) {
    return (
      icon: Icons.settings_outlined,
      foreground: PosStyle.auditPurple,
      tint: PosStyle.auditPurpleTint,
    );
  }
  return (
    icon: Icons.history_outlined,
    foreground: PosStyle.secondary,
    tint: PosStyle.chip,
  );
}

class _AuditEmptyState extends StatelessWidget {
  const _AuditEmptyState({required this.message, this.onClear});
  final String message;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(PosStyle.roomy),
    decoration: BoxDecoration(
      color: PosStyle.white,
      borderRadius: PosStyle.cardRadius,
      border: Border.all(color: PosStyle.auditBorder),
    ),
    child: Column(
      children: [
        const Icon(Icons.history_outlined, size: 36, color: PosStyle.secondary),
        const SizedBox(height: PosStyle.gap),
        Text(message, textAlign: TextAlign.center, style: PosStyle.body),
        if (onClear != null) ...[
          const SizedBox(height: PosStyle.small),
          TextButton(
            onPressed: onClear,
            child: Text(appText(context).auditClearFilters),
          ),
        ],
      ],
    ),
  );
}
