import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';

class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  DateTime? _start;
  DateTime? _endExclusive;
  int? _userId;
  String? _action;
  String _search = '';
  late Future<List<AuditLogEntry>> _logs;

  @override
  void initState() {
    super.initState();
    _logs = Future.value(const []);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _logs = ref
          .read(auditLogRepositoryProvider)
          .list(
            start: _start,
            endExclusive: _endExclusive,
            userId: _userId,
            action: _action,
            search: _search,
          );
    });
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _start == null || _endExclusive == null
          ? null
          : DateTimeRange(
              start: _start!,
              end: _endExclusive!.subtract(const Duration(days: 1)),
            ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = DateTime(
        picked.start.year,
        picked.start.month,
        picked.start.day,
      );
      _endExclusive = DateTime(
        picked.end.year,
        picked.end.month,
        picked.end.day + 1,
      );
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = ref.watch(auditLogUsersProvider);
    final actions = ref.watch(auditLogActionsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(shop)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(PosStyle.inset),
          children: [
            const Text('Audit log', style: PosStyle.greeting),
            const SizedBox(height: PosStyle.gap),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search audit log',
                prefixIcon: Icon(Icons.search_outlined),
              ),
              onChanged: (value) {
                _search = value;
                _reload();
              },
            ),
            const SizedBox(height: PosStyle.small),
            Wrap(
              spacing: PosStyle.small,
              runSpacing: PosStyle.small,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDates,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    _start == null || _endExclusive == null
                        ? 'Any date'
                        : '${_date(_start!)} – ${_date(_endExclusive!.subtract(const Duration(days: 1)))}',
                  ),
                ),
                users.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (items) => DropdownButton<int?>(
                    value: _userId,
                    hint: const Text('All users'),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('All users'),
                      ),
                      for (final (id, name) in items)
                        DropdownMenuItem<int?>(value: id, child: Text(name)),
                    ],
                    onChanged: (id) {
                      setState(() => _userId = id);
                      _reload();
                    },
                  ),
                ),
                actions.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (items) => DropdownButton<String?>(
                    value: _action,
                    hint: const Text('All actions'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All actions'),
                      ),
                      for (final action in items)
                        DropdownMenuItem<String?>(
                          value: action,
                          child: Text(action),
                        ),
                    ],
                    onChanged: (action) {
                      setState(() => _action = action);
                      _reload();
                    },
                  ),
                ),
                if (_start != null ||
                    _userId != null ||
                    _action != null ||
                    _search.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _start = null;
                        _endExclusive = null;
                        _userId = null;
                        _action = null;
                        _search = '';
                      });
                      _reload();
                    },
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Clear filters'),
                  ),
              ],
            ),
            const SizedBox(height: PosStyle.gap),
            FutureBuilder<List<AuditLogEntry>>(
              future: _logs,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const PosSkeleton();
                }
                if (snapshot.hasError) {
                  return const PosState(
                    'Could not load audit history.',
                    Icons.error_outline,
                  );
                }
                final entries = snapshot.data ?? const <AuditLogEntry>[];
                if (entries.isEmpty) {
                  return const PosState(
                    'No audit events match these filters.',
                    Icons.history_outlined,
                  );
                }
                return Column(
                  children: [
                    for (final entry in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: PosStyle.gap),
                        child: PosSurface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(entry.action, style: PosStyle.cardTitle),
                              Text(
                                '${entry.actorName} · ${_timestamp(entry.createdAt)}',
                                style: PosStyle.subtitle,
                              ),
                              if (entry.target.isNotEmpty)
                                Text(entry.target, style: PosStyle.body),
                              if (entry.details.isNotEmpty)
                                Text(entry.details, style: PosStyle.subtitle),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  String _timestamp(DateTime date) =>
      '${_date(date)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
}
