part of 'audit_log_screen.dart';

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
  Widget build(BuildContext context) => _buildPage(context);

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
      return 'Today · $weekday, ${_monthShort(day.month)} ${day.day}';
    }
    if (_sameDate(day, today.subtract(const Duration(days: 1)))) {
      return 'Yesterday · $weekday, ${_monthShort(day.month)} ${day.day}';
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
