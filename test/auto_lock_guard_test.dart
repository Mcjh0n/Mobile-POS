import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/auth/auto_lock_activity.dart';
import 'package:pos_mobile/core/auth/auto_lock_guard.dart';
import 'package:pos_mobile/core/auth/lockout.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/settings/data/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a background switch shorter than two minutes keeps the screen', (
    tester,
  ) async {
    final clock = _TestClock();
    final container = await _pumpGuard(tester, clock);
    addTearDown(container.dispose);
    await tester.pump(const Duration(minutes: 4, seconds: 59));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    clock.elapsedMillis += const Duration(
      minutes: 1,
      seconds: 59,
    ).inMilliseconds;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();

    expect(find.text('Cashier screen'), findsOneWidget);
    expect(container.read(sessionProvider), isNotNull);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Cashier screen'), findsOneWidget);
    expect(container.read(sessionProvider), isNotNull);
  });

  testWidgets(
    'a long background period counts toward the configured idle time',
    (tester) async {
      final clock = _TestClock();
      final container = await _pumpGuard(tester, clock);
      addTearDown(container.dispose);
      await tester.pump(const Duration(minutes: 4, seconds: 59));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      clock.elapsedMillis += const Duration(minutes: 6).inMilliseconds;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();

      expect(clock.readValues, [1000, 361000]);
      expect(find.text('Cashier screen'), findsOneWidget);
      expect(container.read(sessionProvider), isNull);
    },
  );

  testWidgets('payment and scanner activity pause the idle timer', (
    tester,
  ) async {
    final clock = _TestClock();
    final container = await _pumpGuard(
      tester,
      clock,
      child: const AutoLockPause(child: Text('Protected activity')),
    );
    addTearDown(container.dispose);
    await tester.pump(const Duration(minutes: 6));

    expect(find.text('Protected activity'), findsOneWidget);
    expect(container.read(sessionProvider), isNotNull);
    expect(container.read(autoLockActivityProvider).count, 1);
  });
}

Future<ProviderContainer> _pumpGuard(
  WidgetTester tester,
  _TestClock clock, {
  Widget child = const Text('Cashier screen'),
}) async {
  final scope = ProviderScope(
    overrides: [
      sessionProvider.overrideWith(_SignedInSession.new),
      autoLockMinutesProvider.overrideWith((ref) async => 5),
      trustedClockProvider.overrideWithValue(clock),
    ],
    child: MaterialApp(
      home: Scaffold(body: AutoLockGuard(child: child)),
    ),
  );
  await tester.pumpWidget(scope);
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(AutoLockGuard)));
}

class _SignedInSession extends SessionController {
  @override
  Session? build() => const Session(
    user: LoginUser(1, 'Cashier'),
    role: UserRole.cashier,
    mustChangePin: false,
  );
}

class _TestClock implements TrustedClock {
  int elapsedMillis = 1000;
  final List<int> readValues = [];

  @override
  Future<TrustedInstant> read() async {
    readValues.add(elapsedMillis);
    return TrustedInstant(
      wallMillis: 0,
      elapsedMillis: elapsedMillis,
      bootId: 'test-boot',
    );
  }
}
