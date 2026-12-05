part of 'audit_log_screen.dart';

class _AuditFilters extends StatelessWidget {
  const _AuditFilters({
    required this.searchController,
    required this.dateLabel,
    required this.userLabel,
    required this.actionLabel,
    required this.dateActive,
    required this.userActive,
    required this.actionActive,
    required this.hasActiveFilters,
    required this.resultCount,
    required this.onSearchChanged,
    required this.onPickDate,
    required this.onPickUser,
    required this.onPickAction,
    required this.onClear,
  });

  final TextEditingController searchController;
  final String dateLabel;
  final String? userLabel;
  final String? actionLabel;
  final bool dateActive;
  final bool userActive;
  final bool actionActive;
  final bool hasActiveFilters;
  final int resultCount;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickUser;
  final VoidCallback onPickAction;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = appText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.auditSearchActivity,
            prefixIcon: Icon(Icons.search_outlined),
          ),
        ),
        const SizedBox(height: PosStyle.gap),
        Wrap(
          spacing: PosStyle.small,
          runSpacing: PosStyle.small,
          children: [
            _AuditFilterButton(
              label: dateLabel,
              icon: Icons.calendar_month_outlined,
              active: dateActive,
              onTap: onPickDate,
            ),
            _AuditFilterButton(
              label: userLabel ?? l10n.auditAllUsers,
              icon: Icons.person_outline,
              active: userActive,
              onTap: onPickUser,
            ),
            _AuditFilterButton(
              label: actionLabel ?? l10n.auditAllActions,
              icon: Icons.tune_outlined,
              active: actionActive,
              onTap: onPickAction,
            ),
          ],
        ),
        const SizedBox(height: PosStyle.small),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.auditEntryCount(resultCount),
                style: PosStyle.subtitle.copyWith(color: PosStyle.ink),
              ),
            ),
            if (hasActiveFilters)
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.clear_all),
                label: Text(l10n.auditClearFilters),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
          ],
        ),
        const SizedBox(height: PosStyle.gap),
      ],
    );
  }
}

class _AuditFilterButton extends StatelessWidget {
  const _AuditFilterButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? PosStyle.white : PosStyle.secondary;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: active ? PosStyle.blue : PosStyle.white,
          borderRadius: PosStyle.pill,
          child: InkWell(
            onTap: onTap,
            borderRadius: PosStyle.pill,
            child: Container(
              constraints: const BoxConstraints(minHeight: PosStyle.target),
              padding: const EdgeInsets.symmetric(horizontal: PosStyle.inset),
              decoration: BoxDecoration(
                borderRadius: PosStyle.pill,
                border: Border.all(
                  color: active ? PosStyle.blue : PosStyle.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: foreground),
                  const SizedBox(width: PosStyle.small),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * .47,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PosStyle.chipText.copyWith(color: foreground),
                    ),
                  ),
                  const SizedBox(width: PosStyle.small),
                  Icon(Icons.keyboard_arrow_down, size: 20, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
