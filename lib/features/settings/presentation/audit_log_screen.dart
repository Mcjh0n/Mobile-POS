import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/authentication.dart';

const auditKnownActionTitles = <String, String>{
  'login_success': 'Logged in',
  'login_failed': 'Wrong PIN',
  'lockout': 'Account locked',
  'recovery_code_generated': 'New recovery code created',
  'recovery_code_saved': 'Recovery code saved',
  'recovery_code_used': 'Recovery code used',
  'recovery_failed': 'Recovery attempt failed',
  'recovery_reminded_later': 'Recovery reminder postponed',
  'pin_changed': 'PIN changed',
  'pin_reset': 'PIN reset',
  'admin_pin_approved': 'Admin approval completed',
  'admin_pin_failed': 'Admin approval failed',
  'pin_confirmation_failed': 'PIN confirmation failed',
  'product_created': 'Product added',
  'product_edited': 'Product edited',
  'product_updated': 'Product edited',
  'product_deleted': 'Product deleted',
  'product_archived': 'Product archived',
  'product_price_or_cost_changed': 'Price or cost changed',
  'price_changed': 'Price changed',
  'stock_restock': 'Stock added',
  'stock_restock_undone': 'Stock addition undone',
  'stock_adjustment': 'Stock adjusted',
  'stock_added': 'Stock added',
  'stock_adjusted': 'Stock adjusted',
  'sale_completed': 'Sale completed',
  'sale_voided': 'Sale voided',
  'sale_refunded': 'Sale refunded',
  'discount_applied': 'Discount applied',
  'item_discount_applied': 'Item discount applied',
  'item_discount_limit_changed': 'Cashier item discount limit changed',
  'receipt_reprinted': 'Receipt reprinted',
  'excel_import': 'Excel file imported',
  'excel_export': 'Excel file exported',
  'backup_export': 'Backup created',
  'backup_restore': 'Backup restored',
  'shop_settings_changed': 'Shop information changed',
  'receipt_settings_changed': 'Receipt settings changed',
  'security_settings_changed': 'Security settings changed',
  'user_created': 'User added',
  'user_renamed': 'User edited',
  'user_deactivated': 'User deactivated',
  'printer_connected': 'Printer connected',
};

/// Turns stored audit keys into readable feed titles. Unknown keys are
/// formatted as sentence case so raw underscore keys are never shown.
String auditActionTitle(String action) {
  final known = auditKnownActionTitles[action];
  if (known != null) return known;
  final words = action.replaceAll('_', ' ').trim().toLowerCase();
  if (words.isEmpty) return 'Activity recorded';
  return '${words[0].toUpperCase()}${words.substring(1)}';
}

/// Keeps accidental PINs and credentials out of the readable audit UI.
String redactAuditSensitiveText(String value) => value.replaceAllMapped(
  RegExp(
    r'\b(pin|password|passcode|recovery\s+code|security\s+code)\b\s*(?:is|was|[:=])\s*([^\s,;]+)',
    caseSensitive: false,
  ),
  (match) => '${match[1]}: [hidden]',
);

class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  static const _pageSize = 50;

  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  DateTime? _start;
  DateTime? _endExclusive;
  String? _datePreset;
  int? _userId;
  String? _action;
  String _search = '';
  List<AuditLogEntry> _entries = const [];
  int _resultCount = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _loadError = null;
    });
    try {
      final repository = ref.read(auditLogRepositoryProvider);
      final (entries, count) = await (
        repository.list(
          start: _start,
          endExclusive: _endExclusive,
          userId: _userId,
          action: _action,
          search: _search,
          limit: _pageSize,
        ),
        repository.count(
          start: _start,
          endExclusive: _endExclusive,
          userId: _userId,
          action: _action,
          search: _search,
        ),
      ).wait;
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _resultCount = count;
        _hasMore = entries.length < count;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final more = await ref
          .read(auditLogRepositoryProvider)
          .list(
            start: _start,
            endExclusive: _endExclusive,
            userId: _userId,
            action: _action,
            search: _search,
            limit: _pageSize,
            offset: _entries.length,
          );
      if (!mounted) return;
      setState(() {
        _entries = [..._entries, ...more];
        _hasMore = _entries.length < _resultCount;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loadingMore = false;
      });
    }
  }

  void _searchChanged(String value) {
    _search = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), _reload);
    setState(() {});
  }

  bool get _hasActiveFilters =>
      _start != null ||
      _userId != null ||
      _action != null ||
      _search.trim().isNotEmpty;

  Future<void> _openDateFilter() async {
    final value = await showPosSheet<String>(
      context: context,
      builder: (sheetContext) => _AuditChoiceSheet<String>(
        title: 'Choose date range',
        selected: _datePreset ?? 'any',
        choices: const [
          _AuditChoice(value: 'any', label: 'Any date'),
          _AuditChoice(value: 'today', label: 'Today'),
          _AuditChoice(value: 'yesterday', label: 'Yesterday'),
          _AuditChoice(value: 'last7', label: 'Last 7 days'),
          _AuditChoice(value: 'month', label: 'This month'),
          _AuditChoice(
            value: 'custom',
            label: 'Pick date or range',
            icon: Icons.date_range_outlined,
          ),
        ],
        onSelected: (choice) => Navigator.of(sheetContext).pop(choice),
      ),
    );
    if (value == null || !mounted) return;
    if (value == 'custom') {
      await _pickCustomRange();
      return;
    }
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    setState(() {
      _datePreset = value == 'any' ? null : value;
      switch (value) {
        case 'today':
          _start = today;
          _endExclusive = today.add(const Duration(days: 1));
        case 'yesterday':
          _start = today.subtract(const Duration(days: 1));
          _endExclusive = today;
        case 'last7':
          _start = today.subtract(const Duration(days: 6));
          _endExclusive = today.add(const Duration(days: 1));
        case 'month':
          _start = DateTime(today.year, today.month);
          _endExclusive = today.add(const Duration(days: 1));
        default:
          _start = null;
          _endExclusive = null;
      }
    });
    _reload();
  }

  Future<void> _pickCustomRange() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: _start == null || _endExclusive == null
          ? null
          : DateTimeRange(
              start: _start!,
              end: _endExclusive!.subtract(const Duration(days: 1)),
            ),
      builder: (context, child) => Theme(
        data: Theme.of(context),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = DateUtils.dateOnly(picked.start);
      _endExclusive = DateUtils.dateOnly(picked.end)
          .add(const Duration(days: 1));
      _datePreset = 'custom';
    });
    _reload();
  }

  Future<void> _openUserFilter() async {
    final value = await showPosSheet<int>(
      context: context,
      builder: (sheetContext) => _AuditUsersPicker(
        selected: _userId ?? -1,
        onSelected: (choice) => Navigator.of(sheetContext).pop(choice),
      ),
    );
    if (value == null || !mounted) return;
    setState(() => _userId = value == -1 ? null : value);
    _reload();
  }

  Future<void> _openActionFilter() async {
    final value = await showPosSheet<String>(
      context: context,
      builder: (sheetContext) => _AuditActionsPicker(
        selected: _action ?? '',
        onSelected: (choice) => Navigator.of(sheetContext).pop(choice),
      ),
    );
    if (value == null || !mounted) return;
    setState(() => _action = value.isEmpty ? null : value);
    _reload();
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _search = '';
      _start = null;
      _endExclusive = null;
      _datePreset = null;
      _userId = null;
      _action = null;
    });
    _reload();
  }

  String get _dateChipLabel {
    if (_start == null || _endExclusive == null) return 'Any date';
    return switch (_datePreset) {
      'today' => 'Today',
      'yesterday' => 'Yesterday',
      'last7' => 'Last 7 days',
      'month' => 'This month',
      _ =>
        _sameDate(_start!, _endExclusive!.subtract(const Duration(days: 1)))
            ? _shortDate(_start!)
            : 'Custom range',
    };
  }

  String? _userChipLabel(AsyncValue<List<(int, String)>> users) {
    if (_userId == null) return null;
    return users.asData?.value
        .where((user) => user.$1 == _userId)
        .map((user) => user.$2)
        .firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopNameProvider).asData?.value ?? defaultShopName;
    final users = ref.watch(auditLogUsersProvider);
    final groups = _groupEntries(_entries);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 72,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_outlined),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Audit log',
              style: PosStyle.rowTitle.copyWith(color: PosStyle.white),
            ),
            Text(
              shop,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PosStyle.subtitle.copyWith(color: PosStyle.white),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            key: const ValueKey('audit-log-scroll'),
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  PosStyle.inset,
                  PosStyle.inset,
                  PosStyle.inset,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _AuditFilters(
                    searchController: _searchController,
                    dateLabel: _dateChipLabel,
                    userLabel: _userChipLabel(users),
                    actionLabel: _action == null
                        ? null
                        : auditActionTitle(_action!),
                    dateActive: _start != null,
                    userActive: _userId != null,
                    actionActive: _action != null,
                    hasActiveFilters: _hasActiveFilters,
                    resultCount: _resultCount,
                    onSearchChanged: _searchChanged,
                    onPickDate: _openDateFilter,
                    onPickUser: _openUserFilter,
                    onPickAction: _openActionFilter,
                    onClear: _clearFilters,
                  ),
                ),
              ),
              if (_loading)
                const SliverPadding(
                  padding: EdgeInsets.all(PosStyle.inset),
                  sliver: SliverToBoxAdapter(child: PosSkeleton()),
                )
              else if (_loadError != null)
                SliverPadding(
                  padding: const EdgeInsets.all(PosStyle.inset),
                  sliver: SliverToBoxAdapter(
                    child: PosState(
                      'Could not load activity. Please try again.',
                      Icons.error_outline,
                      onRetry: _reload,
                    ),
                  ),
                )
              else if (_entries.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(PosStyle.inset),
                  sliver: SliverToBoxAdapter(
                    child: _AuditEmptyState(
                      message: _hasActiveFilters
                          ? 'No results for these filters.'
                          : 'No activity yet.',
                      onClear: _hasActiveFilters ? _clearFilters : null,
                    ),
                  ),
                )
              else ...[
                for (final group in groups) ...[
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _AuditDayHeaderDelegate(
                      label: _dayLabel(group.date),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      PosStyle.inset,
                      0,
                      PosStyle.inset,
                      PosStyle.gap,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _AuditDayCard(
                        entries: group.entries,
                        onTap: _showEntryDetails,
                      ),
                    ),
                  ),
                ],
                if (_hasMore)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        PosStyle.inset,
                        0,
                        PosStyle.inset,
                        PosStyle.gap,
                      ),
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: _loadingMore ? null : _loadMore,
                          icon: _loadingMore
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more),
                          label: Text(
                            _loadingMore ? 'Loading entries' : 'Load more',
                          ),
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height:
                        PosStyle.roomy +
                        MediaQuery.viewPaddingOf(context).bottom,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEntryDetails(AuditLogEntry entry) => showPosSheet<void>(
    context: context,
    builder: (context) => _AuditEntryDetails(entry: entry),
  );

  List<_AuditDayGroup> _groupEntries(List<AuditLogEntry> entries) {
    final grouped = <DateTime, List<AuditLogEntry>>{};
    for (final entry in entries) {
      final day = DateUtils.dateOnly(entry.createdAt.toLocal());
      grouped.putIfAbsent(day, () => []).add(entry);
    }
    return [
      for (final day in grouped.keys)
        _AuditDayGroup(date: day, entries: grouped[day]!),
    ];
  }

  String _dayLabel(DateTime date) {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = DateUtils.dateOnly(date);
    final weekday = _weekdayShort(day.weekday);
    if (_sameDate(day, today)) {
      return 'TODAY · $weekday, ${_monthShort(day.month)} ${day.day}';
    }
    if (_sameDate(day, today.subtract(const Duration(days: 1)))) {
      return 'YESTERDAY · $weekday, ${_monthShort(day.month)} ${day.day}';
    }
    return '$weekday, ${_monthShort(day.month)} ${day.day}';
  }

  String _weekdayShort(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

  String _monthShort(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];

  String _shortDate(DateTime date) => '${_monthShort(date.month)} ${date.day}';

  bool _sameDate(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(
          hintText: 'Search activity',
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
            label: userLabel ?? 'All users',
            icon: Icons.person_outline,
            active: userActive,
            onTap: onPickUser,
          ),
          _AuditFilterButton(
            label: actionLabel ?? 'All actions',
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
              '$resultCount ${resultCount == 1 ? 'entry' : 'entries'}',
              style: PosStyle.subtitle.copyWith(color: PosStyle.ink),
            ),
          ),
          if (hasActiveFilters)
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear_all),
              label: const Text('Clear filters'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
        ],
      ),
      const SizedBox(height: PosStyle.gap),
    ],
  );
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
      border: Border.all(color: const Color(0xFFDCE3EF)),
      boxShadow: PosStyle.shadow,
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
    final subtitle = _auditSubtitle(entry);
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(entry.createdAt.toLocal()));
    return Semantics(
      button: true,
      label:
          '${auditActionTitle(entry.action)}${subtitle.isEmpty ? '' : ', $subtitle'}, $time',
      child: Material(
        color: Colors.transparent,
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
                          auditActionTitle(entry.action),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: PosStyle.rowTitle.copyWith(fontSize: 16),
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

String _auditSubtitle(AuditLogEntry entry) {
  final actor = entry.actorName.trim().isEmpty
      ? 'System'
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
      foreground: const Color(0xFF9A3412),
      tint: const Color(0xFFFFEDD5),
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
      foreground: const Color(0xFF6B21A8),
      tint: const Color(0xFFF3E8FF),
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
      border: Border.all(color: const Color(0xFFDCE3EF)),
    ),
    child: Column(
      children: [
        const Icon(Icons.history_outlined, size: 36, color: PosStyle.secondary),
        const SizedBox(height: PosStyle.gap),
        Text(message, textAlign: TextAlign.center, style: PosStyle.body),
        if (onClear != null) ...[
          const SizedBox(height: PosStyle.small),
          TextButton(onPressed: onClear, child: const Text('Clear filters')),
        ],
      ],
    ),
  );
}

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

String _auditCategory(String action) {
  final key = action.toLowerCase();
  if (key.contains('failed') || key == 'lockout' || key.contains('locked')) {
    return 'Failed or locked attempts';
  }
  if (key.contains('login') ||
      key.contains('pin') ||
      key.contains('recovery')) {
    return 'Account and security';
  }
  if (key.contains('product') ||
      key.contains('stock') ||
      key.contains('price')) {
    return 'Inventory';
  }
  if (key.contains('sale') ||
      key.contains('discount') ||
      key.contains('receipt_reprinted')) {
    return 'Sales';
  }
  if (key.contains('excel') ||
      key.contains('backup') ||
      key.contains('restore')) {
    return 'Data';
  }
  if (key.contains('user') ||
      key.contains('shop') ||
      key.contains('setting') ||
      key.contains('printer')) {
    return 'Settings and users';
  }
  return 'Other activity';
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
        const Text('Could not load this filter.'),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
