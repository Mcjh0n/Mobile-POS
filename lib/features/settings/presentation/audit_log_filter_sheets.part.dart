part of 'audit_log_screen.dart';

class _AuditChoice<T> {
  const _AuditChoice({required this.value, required this.label, this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

class _AuditChoiceSheet<T> extends StatelessWidget {
  const _AuditChoiceSheet({
    required this.title,
    required this.selected,
    required this.choices,
    required this.onSelected,
  });
  final String title;
  final T selected;
  final List<_AuditChoice<T>> choices;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          PosStyle.inset,
          PosStyle.small,
          PosStyle.inset,
          PosStyle.gap,
        ),
        child: Text(title, style: PosStyle.section),
      ),
      Flexible(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: choices.length,
          itemBuilder: (context, index) {
            final choice = choices[index];
            final isSelected = choice.value == selected;
            return _AuditRadioRow(
              label: choice.label,
              icon: choice.icon,
              selected: isSelected,
              onTap: () => onSelected(choice.value),
            );
          },
        ),
      ),
      SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
    ],
  );
}

class _AuditActionSheet extends StatelessWidget {
  const _AuditActionSheet({
    required this.actions,
    required this.selected,
    required this.onSelected,
  });
  final List<String> actions;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<String>>{};
    for (final action in actions) {
      grouped.putIfAbsent(_auditCategory(action), () => []).add(action);
    }
    final categories = grouped.keys.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            PosStyle.inset,
            PosStyle.small,
            PosStyle.inset,
            PosStyle.gap,
          ),
          child: Text('Choose action', style: PosStyle.section),
        ),
        Flexible(
          child: ListView(
            children: [
              _AuditRadioRow(
                label: 'All actions',
                selected: selected.isEmpty,
                onTap: () => onSelected(''),
              ),
              for (final category in categories) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PosStyle.inset,
                    PosStyle.gap,
                    PosStyle.inset,
                    PosStyle.small,
                  ),
                  child: Text(category, style: PosStyle.sectionLabel),
                ),
                for (final action in grouped[category]!..sort())
                  _AuditRadioRow(
                    label: auditActionTitle(action),
                    selected: selected == action,
                    onTap: () => onSelected(action),
                  ),
              ],
            ],
          ),
        ),
        SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
      ],
    );
  }
}

class _AuditUsersPicker extends ConsumerWidget {
  const _AuditUsersPicker({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(auditLogUsersProvider)
      .when(
        loading: () => const _AuditSheetLoading(title: 'Choose user'),
        error: (_, _) => _AuditSheetError(
          title: 'Choose user',
          onRetry: () => ref.invalidate(auditLogUsersProvider),
        ),
        data: (items) => _AuditChoiceSheet<int>(
          title: 'Choose user',
          selected: selected,
          choices: [
            const _AuditChoice(value: -1, label: 'All users'),
            for (final (id, name) in items)
              _AuditChoice(value: id, label: name),
          ],
          onSelected: onSelected,
        ),
      );
}

class _AuditActionsPicker extends ConsumerWidget {
  const _AuditActionsPicker({required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(auditLogActionsProvider)
      .when(
        loading: () => const _AuditSheetLoading(title: 'Choose action'),
        error: (_, _) => _AuditSheetError(
          title: 'Choose action',
          onRetry: () => ref.invalidate(auditLogActionsProvider),
        ),
        data: (items) => _AuditActionSheet(
          actions: items,
          selected: selected,
          onSelected: onSelected,
        ),
      );
}
