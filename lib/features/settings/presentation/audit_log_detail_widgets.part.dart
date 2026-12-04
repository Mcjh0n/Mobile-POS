part of 'audit_log_screen.dart';

class _AuditEntryDetails extends StatelessWidget {
  const _AuditEntryDetails({required this.entry});
  final AuditLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final target = redactAuditSensitiveText(entry.target).trim();
    final details = redactAuditSensitiveText(entry.details).trim();
    final time = entry.createdAt.toLocal();
    final dateLabel = MaterialLocalizations.of(context).formatMediumDate(time);
    final beforeAfter = RegExp(r'(-?\d+)\s*->\s*(-?\d+)').firstMatch(details);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        PosStyle.inset,
        PosStyle.small,
        PosStyle.inset,
        PosStyle.roomy,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(auditActionTitle(entry.action), style: PosStyle.section),
          const SizedBox(height: PosStyle.roomy),
          _AuditDetailField(label: 'User', value: entry.actorName),
          _AuditDetailField(
            label: 'Date and time',
            value: '$dateLabel · ${_exactTime(context, time)}',
          ),
          if (target.isNotEmpty)
            _AuditDetailField(label: 'Target', value: target),
          if (details.isNotEmpty)
            _AuditDetailField(
              label: 'Details',
              value: details,
              selectable: true,
            ),
          if (beforeAfter != null)
            _AuditDetailField(
              label: 'Before → after',
              value: '${beforeAfter.group(1)} → ${beforeAfter.group(2)}',
              selectable: true,
            ),
          const _AuditDetailField(
            label: 'Device / app version',
            value: 'Not recorded in this audit entry.',
          ),
          const SizedBox(height: PosStyle.gap),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            label: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _exactTime(BuildContext context, DateTime time) {
    final formatted = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: true,
    );
    return '$formatted:${time.second.toString().padLeft(2, '0')}';
  }
}

class _AuditDetailField extends StatelessWidget {
  const _AuditDetailField({
    required this.label,
    required this.value,
    this.selectable = false,
  });
  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: PosStyle.gap),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: PosStyle.subtitle),
        const SizedBox(height: PosStyle.small),
        if (selectable)
          SelectableText(value, style: PosStyle.body)
        else
          Text(value, style: PosStyle.body),
      ],
    ),
  );
}
