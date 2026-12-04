import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_mobile/core/auth/secure_screen.dart';
import 'package:pos_mobile/core/db/app_database.dart';
import 'package:pos_mobile/core/router/page_unavailable_screen.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/core/theme/design_tokens.dart';
import 'package:pos_mobile/features/auth/data/authentication.dart';
import 'package:pos_mobile/features/auth/data/recovery_repository.dart';
import 'package:pos_mobile/features/auth/domain/session.dart';
import 'package:pos_mobile/features/auth/presentation/forgot_pin_screen.dart';
import 'package:pos_mobile/features/auth/presentation/pin_screen.dart';
import 'package:pos_mobile/features/auth/presentation/recovery_code_screen.dart';

const _owner = LoginUser(1, 'Alex Rivera', displayRole: UserRole.admin);
const _cashier = LoginUser(2, 'Mika Santos', displayRole: UserRole.cashier);
const _shop = 'Riverside Parts';
const _code = 'ABCD-EFGH-JKLM';
const _security = MethodChannel('pos_mobile/security');

void main() {
  setUpAll(() async {
    await (FontLoader(
      AppType.family,
    )..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'))).load();
  });

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'R1 screens at ${size.width.toInt()} × ${size.height.toInt()} and $scale×',
        (tester) async {
          final controller = _TestSession();
          final secureFlags = _recordSecureFlags();
          final router = await _open(
            tester,
            '/login',
            size: size,
            scale: scale,
            controller: controller,
          );
          expect(find.text(_shop), findsOneWidget);
          expect(find.text('Owner'), findsOneWidget);
          expect(find.text('Cashier'), findsOneWidget);
          expect(find.text("Who's signing in?"), findsOneWidget);
          expect(tester.getSize(_key('1')).height, greaterThanOrEqualTo(62));
          await _guidelines(tester);
          await _enter(tester, '125');
          await tester.tap(_key('backspace'));
          await _enter(tester, '34');
          await _submit(tester, 'Log in');
          expect(controller.loginAttempts, [(1, '1234')]);
          await tester.tap(find.byKey(const ValueKey('login-account-2')));
          await tester.pump();
          await _enter(tester, '9');
          await tester.tap(_key('clear'));
          await _enter(tester, '9876');
          await _submit(tester, 'Log in');
          expect(controller.loginAttempts.last, (2, '9876'));
          expect(secureFlags, isEmpty);

          for (final account in [_owner, _cashier]) {
            controller.startPinChange(account);
            router.go('/change-pin');
            await tester.pumpAndSettle();
            expect(find.text('Change your PIN'), findsOneWidget);
            expect(find.text('New PIN'), findsOneWidget);
            expect(find.text('Confirm new PIN'), findsOneWidget);
            await _guidelines(tester);
            await _enter(tester, '2580');
            await _submit(tester, 'Continue');
            expect(
              find.widgetWithText(FilledButton, 'Save PIN'),
              findsOneWidget,
            );
            await _enter(tester, '2580');
            await _submit(tester, 'Save PIN');
            expect(controller.savedPin, '2580');
            router.go('/login');
            await tester.pumpAndSettle();
          }
          expect(secureFlags, isEmpty);

          router.go('/forgot-pin?userId=2');
          await tester.pumpAndSettle();
          expect(find.text('Ask the owner to reset your PIN'), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
          await _guidelines(tester);
          await tester.tap(find.text('Mika Santos'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Alex Rivera'));
          await tester.pumpAndSettle();
          expect(find.text('Use your recovery code'), findsOneWidget);
          expect(find.byType(TextField), findsNWidgets(3));
          expect(
            tester
                .widgetList<TextField>(find.byType(TextField))
                .skip(1)
                .every((field) => field.obscureText),
            isTrue,
          );
          await _guidelines(tester);
          expect(secureFlags, isEmpty);

          controller.showRecovery();
          router.go('/recovery-code');
          await tester.pumpAndSettle();
          expect(secureFlags, [true]);
          expect(find.byType(SecretScreen), findsOneWidget);
          expect(find.text(_code), findsOneWidget);
          final continueButton = find.widgetWithText(FilledButton, 'Continue');
          expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
          await _guidelines(tester);
          final savedCheckbox = find.text('I saved my recovery code');
          await tester.scrollUntilVisible(
            savedCheckbox,
            120,
            scrollable: find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.tap(savedCheckbox);
          await tester.pump();
          expect(
            tester.widget<FilledButton>(continueButton).onPressed,
            isNotNull,
          );
          await _submit(tester, 'Continue');
          expect(controller.confirmedRecovery, isTrue);
          expect(secureFlags, [true, false]);

          router.push('/missing');
          await tester.pumpAndSettle();
          expect(find.text("This page isn't available"), findsOneWidget);
          await _guidelines(tester);
          await tester.tap(find.text('Back'));
          await tester.pumpAndSettle();
          expect(find.text('Home destination'), findsOneWidget);

          router.go('/missing');
          await tester.pumpAndSettle();
          await _submit(tester, 'Go to Home');
          expect(find.text('Home destination'), findsOneWidget);
          expect(secureFlags, [true, false]);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final scale in [1.0, 1.3]) {
    testWidgets('sign-in fits 360 × 640 with two accounts at $scale×', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.resetPadding);
      await _open(tester, '/login', size: const Size(360, 640), scale: scale);
      expect(find.text('Forgot PIN?').hitTestable(), findsOneWidget);
      final verticalScroll = find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      );
      expect(
        tester.state<ScrollableState>(verticalScroll).position.maxScrollExtent,
        0,
      );
    });
  }

  testWidgets(
    'login shows the lockout icon and countdown, then restores key presses',
    (tester) async {
      final controller = _TestSession()
        ..loginResult = const LoginAttemptResult(
          lockout: Duration(seconds: 2),
          message: 'Try again in 0:02.',
        );
      await _open(tester, '/login', controller: controller);
      await _enter(tester, '2580');
      await _submit(tester, 'Log in');
      expect(find.byIcon(Icons.lock_clock_outlined), findsOneWidget);
      expect(find.text('Try again in 0:02.'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(_key('1')).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Try again in 0:01.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byIcon(Icons.lock_clock_outlined), findsNothing);
      expect(tester.widget<OutlinedButton>(_key('1')).onPressed, isNotNull);
    },
  );

  testWidgets(
    'forced PIN change shows mismatch below both rows and resets the form',
    (tester) async {
      final controller = _TestSession(
        initialSession: _pinChangeSession(_cashier),
      );
      await _open(tester, '/change-pin', controller: controller);
      await _enter(tester, '2580');
      await _submit(tester, 'Continue');
      await _enter(tester, '1357');
      await _submit(tester, 'Save PIN');
      expect(
        find.text('PINs do not match. Enter your new PIN again.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
            .onPressed,
        isNull,
      );
      expect(controller.savedPin, isNull);
    },
  );
}

Future<GoRouter> _open(
  WidgetTester tester,
  String path, {
  Size size = const Size(360, 800),
  double scale = 1.3,
  _TestSession? controller,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: path,
    errorBuilder: (_, _) => const PageUnavailableScreen(),
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const PinScreen()),
      GoRoute(
        path: '/change-pin',
        builder: (_, _) => const PinScreen(changePin: true),
      ),
      GoRoute(
        path: '/forgot-pin',
        builder: (_, state) => ForgotPinScreen(
          initialUserId: int.tryParse(
            state.uri.queryParameters['userId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/recovery-code',
        builder: (_, _) => const RecoveryCodeScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('Home destination')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        shopNameProvider.overrideWith((_) async => _shop),
        loginUsersProvider.overrideWith((_) async => const [_owner, _cashier]),
        sessionProvider.overrideWith(() => controller ?? _TestSession()),
        recoveryRepositoryProvider.overrideWithValue(_TestRecovery()),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Finder _key(String value) => find.byKey(ValueKey('pin-key-$value'));

Future<void> _enter(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final key = _key(digit);
    await tester.ensureVisible(key);
    await tester.tap(key);
    await tester.pump();
  }
}

Future<void> _submit(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _guidelines(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pump();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    expect(tester.takeException(), isNull);
  } finally {
    handle.dispose();
  }
}

List<bool> _recordSecureFlags() {
  final flags = <bool>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_security, (call) async {
    if (call.method == 'setSecretScreen') flags.add(call.arguments as bool);
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_security, null));
  return flags;
}

class _TestSession extends SessionController {
  _TestSession({this.initialSession});

  final Session? initialSession;
  String? _codeToSave;
  final loginAttempts = <(int, String)>[];
  LoginAttemptResult loginResult = const LoginAttemptResult(accepted: true);
  String? savedPin;
  bool confirmedRecovery = false;

  @override
  Session? build() => initialSession;

  @override
  String? get pendingRecoveryCode => _codeToSave;

  @override
  Future<LoginAttemptResult> login(int userId, String pin) async {
    loginAttempts.add((userId, pin));
    return loginResult;
  }

  @override
  Future<PinChangeResult> changeInitialPin(String pin) async {
    savedPin = pin;
    return const PinChangeResult(success: true);
  }

  void startPinChange(LoginUser account) {
    state = _pinChangeSession(account);
  }

  void showRecovery() {
    _codeToSave = _code;
    state = const Session(
      user: _owner,
      role: UserRole.admin,
      mustChangePin: false,
      mustSaveRecovery: true,
    );
  }

  @override
  Future<void> confirmRecoverySaved() async {
    confirmedRecovery = true;
  }
}

Session _pinChangeSession(LoginUser account) =>
    Session(user: account, role: account.displayRole!, mustChangePin: true);

class _TestRecovery implements RecoveryRepository {
  @override
  Future<bool> isAdminUser(int userId) async => userId == _owner.id;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
