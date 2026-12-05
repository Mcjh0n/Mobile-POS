import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/db/audit_log.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/settings/presentation/audit_log_screen.dart';
import 'package:pos_mobile/l10n/generated/app_localizations.dart';

const _admin = Session(
  user: LoginUser(1, 'Admin'),
  role: UserRole.admin,
  mustChangePin: false,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('audit action titles follow the selected language', (
    tester,
  ) async {
    Widget build(Locale locale) => MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Column(
          children: [
            Text(auditActionTitle(context, 'login_success')),
            Text(auditActionTitle(context, 'sale_refunded')),
            Text(auditActionTitle(context, 'future_new_event')),
          ],
        ),
      ),
    );

    await tester.pumpWidget(build(const Locale('en')));
    expect(find.text('Logged in'), findsOneWidget);
    expect(find.text('Sale refunded'), findsOneWidget);
    expect(find.text('Activity recorded'), findsOneWidget);
    await tester.pumpWidget(build(const Locale('fil')));
    expect(find.text('Naka-sign in'), findsOneWidget);
    expect(find.text('Ni-refund ang benta'), findsOneWidget);
    expect(find.text('Naitala ang aktibidad'), findsOneWidget);
  });

  test('sensitive values are hidden before displaying audit details', () {
    expect(
      redactAuditSensitiveText(
        'PIN: 2468; recovery code is K7QF-92XM-PD4T; password=secret',
      ),
      'PIN: [hidden]; recovery code: [hidden]; password: [hidden]',
    );
  });

  test(
    'repository combines filters in SQL and paginates matching rows',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final timestamp = _sqlTime(DateTime.now().toUtc());
      for (var index = 0; index < 56; index++) {
        await db.customStatement(
          'INSERT INTO audit_logs '
          '(created_at, actor_user_id, actor_name, action, target, details) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [
            timestamp,
            index == 0 || index > 2 ? 2 : 1,
            index == 0 || index > 2 ? 'Cashier Ana' : 'Admin',
            index == 0 || index > 2 ? 'login_failed' : 'login_success',
            'Login',
            '',
          ],
        );
      }
      final repository = AuditLogRepository(db, () => _admin);
      final now = DateTime.now();
      final result = await repository.list(
        start: DateTime(now.year, now.month, now.day),
        endExclusive: DateTime(now.year, now.month, now.day + 1),
        userId: 2,
        action: 'login_failed',
        limit: 50,
      );
      expect(result, hasLength(50));
      expect(result.every((entry) => entry.actorName == 'Cashier Ana'), isTrue);
      expect(result.every((entry) => entry.action == 'login_failed'), isTrue);
      expect(
        await repository.count(
          start: DateTime(now.year, now.month, now.day),
          endExclusive: DateTime(now.year, now.month, now.day + 1),
          userId: 2,
          action: 'login_failed',
        ),
        54,
      );
      final nextPage = await repository.list(
        start: DateTime(now.year, now.month, now.day),
        endExclusive: DateTime(now.year, now.month, now.day + 1),
        userId: 2,
        action: 'login_failed',
        limit: 50,
        offset: 50,
      );
      expect(nextPage, hasLength(4));
    },
  );

  testWidgets(
    'feed groups entries by day and avoids repeating the actor name',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.now();
      final repo = _FakeAuditLogRepository(
        db,
        entries: [
          _entry(1, now, actor: 'Admin', target: 'Admin'),
          _entry(
            2,
            now.subtract(const Duration(days: 1)),
            action: 'product_created',
            actor: 'Cashier Ana',
            target: 'Brake Pad',
          ),
        ],
      );
      await tester.pumpWidget(_testApp(repo));
      await tester.pumpAndSettle();

      expect(find.textContaining('Today ·'), findsOneWidget);
      expect(find.textContaining('Yesterday ·'), findsOneWidget);
      expect(find.text('Logged in'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Admin ·'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('date, user, and action filters combine when fetching results', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = _FakeAuditLogRepository(
      db,
      entries: [_entry(1, DateTime.now())],
    );
    await tester.pumpWidget(_testApp(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Any date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All users'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cashier Ana'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All actions'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Wrong PIN'));
    await tester.pumpAndSettle();

    final request = repo.listRequests.last;
    expect(request.start, isNotNull);
    expect(request.endExclusive, isNotNull);
    expect(request.userId, 2);
    expect(request.action, 'login_failed');
    expect(find.text('Clear filters'), findsNWidgets(2));
  });

  testWidgets('details redact secret values and provide selectable details', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = _FakeAuditLogRepository(
      db,
      entries: [
        _entry(
          1,
          DateTime.now(),
          actor: 'Admin',
          target: 'Admin',
          details:
              'PIN: 2468; recovery code: K7QF-92XM-PD4T; stock 46 -> 51 units',
        ),
      ],
    );
    await tester.pumpWidget(_testApp(repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('Admin'), findsOneWidget);
    await tester.tap(find.text('Logged in'));
    await tester.pumpAndSettle();

    expect(find.text('2468'), findsNothing);
    expect(find.text('K7QF-92XM-PD4T'), findsNothing);
    expect(find.text('Before → after'), findsOneWidget);
    expect(find.text('46 → 51'), findsOneWidget);
    expect(find.byType(SelectableText), findsWidgets);
  });

  testWidgets('feed meets contrast and labeled tap target guidelines', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = _FakeAuditLogRepository(
      db,
      entries: [_entry(1, DateTime.now())],
    );
    await tester.pumpWidget(_testApp(repo));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'feed fits ${size.width.toInt()}px at ${scale}x system text scaling',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final db = AppDatabase(NativeDatabase.memory());
          addTearDown(db.close);
          final repo = _FakeAuditLogRepository(
            db,
            entries: [
              _entry(
                1,
                DateTime.now(),
                actor: 'Admin with a long name',
                target: 'A long product name that should wrap instead of pushing time away',
              ),
            ],
          );
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: _testApp(repo),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        },
      );
    }
  }
}

Widget _testApp(_FakeAuditLogRepository repository) => ProviderScope(
  overrides: [
    auditLogRepositoryProvider.overrideWithValue(repository),
    auditLogUsersProvider.overrideWith(
      (ref) async => [(1, 'Admin'), (2, 'Cashier Ana')],
    ),
    auditLogActionsProvider.overrideWith(
      (ref) async => ['login_failed', 'login_success', 'product_created'],
    ),
    shopNameProvider.overrideWith((ref) async => 'JRT Sales Demo'),
  ],
  child: MaterialApp(theme: buildAppTheme(), home: const AuditLogScreen()),
);

AuditLogEntry _entry(
  int id,
  DateTime time, {
  String action = 'login_success',
  String actor = 'Admin',
  String target = '',
  String details = '',
}) => AuditLogEntry(
  id: id,
  createdAt: time,
  actorName: actor,
  action: action,
  target: target,
  details: details,
);

String _sqlTime(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)} '
      '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
}

class _FakeAuditLogRepository extends AuditLogRepository {
  _FakeAuditLogRepository(AppDatabase db, {required this.entries})
    : super(db, () => _admin);

  final List<AuditLogEntry> entries;
  final listRequests =
      <
        ({
          DateTime? start,
          DateTime? endExclusive,
          int? userId,
          String? action,
          int limit,
          int offset,
        })
      >[];

  @override
  Future<List<AuditLogEntry>> list({
    DateTime? start,
    DateTime? endExclusive,
    int? userId,
    String? action,
    String? search,
    int limit = 50,
    int offset = 0,
  }) async {
    listRequests.add((
      start: start,
      endExclusive: endExclusive,
      userId: userId,
      action: action,
      limit: limit,
      offset: offset,
    ));
    final filtered = entries
        .where((entry) => action == null || entry.action == action)
        .skip(offset)
        .take(limit)
        .toList();
    return filtered;
  }

  @override
  Future<int> count({
    DateTime? start,
    DateTime? endExclusive,
    int? userId,
    String? action,
    String? search,
  }) async =>
      entries.where((entry) => action == null || entry.action == action).length;

  @override
  Future<List<(int, String)>> users() async => [
    (1, 'Admin'),
    (2, 'Cashier Ana'),
  ];

  @override
  Future<List<String>> actions() async => [
    'login_failed',
    'login_success',
    'product_created',
  ];
}
