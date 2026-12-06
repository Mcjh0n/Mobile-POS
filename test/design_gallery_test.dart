import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile/core/theme/app_theme.dart';
import 'package:pos_mobile/core/theme/design_tokens.dart';
import 'package:pos_mobile/core/widgets/app_buttons.dart';
import 'package:pos_mobile/core/widgets/app_fields.dart';
import 'package:pos_mobile/core/widgets/app_overlays.dart';
import 'package:pos_mobile/debug/design_gallery.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      AppType.family,
    )..addFont(rootBundle.load('assets/fonts/Roboto-Variable.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  test('design palette text pairs meet WCAG AA contrast', () {
    final pairs = [
      (AppColors.surface, AppColors.brand),
      (AppColors.surface, AppColors.navy),
      (AppColors.surface, AppColors.midnight),
      (AppColors.surface, AppColors.danger),
      (AppColors.text, AppColors.background),
      (AppColors.text, AppColors.surface),
      (AppColors.secondary, AppColors.background),
      (AppColors.secondary, AppColors.surface),
      (AppColors.secondary, AppColors.disabledOn(AppColors.surface)),
      (AppColors.success, AppColors.successSurface),
      (AppColors.warning, AppColors.warningSurface),
      (AppColors.danger, AppColors.dangerSurface),
      (AppColors.info, AppColors.infoSurface),
      for (final surface in [AppColors.surface, AppColors.background]) ...[
        (AppColors.moneyNetSalesLight, surface),
        (AppColors.moneyProfitLight, surface),
        (AppColors.moneyExpenseLight, surface),
        (AppColors.moneyNeutralLight, surface),
      ],
      for (final surface in [AppColors.navy, AppColors.midnight]) ...[
        (AppColors.moneyNetSalesDark, surface),
        (AppColors.moneyProfitDark, surface),
        (AppColors.moneyExpenseDark, surface),
        (AppColors.moneyNeutralDark, surface),
      ],
      (
        AppColors.surface,
        Color.alphaBlend(AppColors.pressed(AppColors.surface), AppColors.brand),
      ),
    ];
    for (final (foreground, background) in pairs) {
      final luminance = [
        foreground.computeLuminance(),
        background.computeLuminance(),
      ]..sort();
      expect(
        (luminance.last + .05) / (luminance.first + .05),
        greaterThanOrEqualTo(4.5),
        reason: '$foreground on $background',
      );
    }
  });

  for (final size in [const Size(360, 800), const Size(412, 915)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'gallery at ${size.width.toInt()} × ${size.height.toInt()}, $scale×',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(DesignGalleryApp(initialScale: scale));
          await tester.pump();
          expect(find.text('P1,234.50'), findsWidgets);
          expect(find.byTooltip('Cashier'), findsOneWidget);
          for (final (index, section) in [
            'Headers and cards',
            'Buttons and fields',
            'Selections and feedback',
            'Lists and PIN entry',
          ].indexed) {
            if (index > 0) {
              await tester.tap(find.byType(DropdownButton<int>));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 400));
              await tester.tap(find.text(section).last);
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 400));
            }
            expect(tester.takeException(), isNull);
            await expectLater(
              find.byType(DesignGallery),
              matchesGoldenFile(
                'goldens/gallery_${size.width.toInt()}_${scale}_$index.png',
              ),
            );
            await _checkSemantics(tester);
            if (index > 0) {
              final galleryScroll = tester.state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(ListView),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
              galleryScroll.position.jumpTo(
                galleryScroll.position.maxScrollExtent,
              );
              await tester.pump();
              expect(tester.takeException(), isNull);
              await expectLater(
                find.byType(DesignGallery),
                matchesGoldenFile(
                  'goldens/gallery_${size.width.toInt()}_${scale}_${index}_end.png',
                ),
              );
              await _checkSemantics(tester);
              galleryScroll.position.jumpTo(0);
              await tester.pump();
            }
          }
        },
      );
    }
  }

  testWidgets(
    'amount field allows two decimal places and rejects invalid edits',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: AppAmountField(label: 'Cash', controller: controller),
          ),
        ),
      );
      final input = find.byType(TextField);
      await tester.enterText(input, '1234.50');
      expect(controller.text, '1234.50');
      for (final invalid in ['-10', '1,000', '1a', '1.123']) {
        await tester.enterText(input, invalid);
        expect(controller.text, '1234.50');
      }
      expect(
        tester.getSize(input).height,
        greaterThanOrEqualTo(AppSpace.target),
      );
    },
  );

  testWidgets(
    'dropdown returns the selected value and confirm requires a reason',
    (tester) async {
      String? value;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Column(
              children: [
                AppDropdownField(
                  label: 'Category',
                  options: const {'brakes': 'Brakes'},
                  value: null,
                  onChanged: (selection) => value = selection,
                ),
                Builder(
                  builder: (context) => AppButton(
                    label: 'Open',
                    onPressed: () async {
                      value = await showDialog<String>(
                        context: context,
                        builder: (_) => const AppConfirmDialog(
                          title: 'Void expense?',
                          message: 'The expense will be marked void.',
                          confirmLabel: 'Void expense',
                          destructive: true,
                          reasonLabel: 'Reason',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brakes'));
      await tester.pumpAndSettle();
      expect(value, 'brakes');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Void expense'),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextField), 'Duplicate entry');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Void expense'));
      await tester.pumpAndSettle();
      expect(value, 'Duplicate entry');
    },
  );

  testWidgets('sheet stays above the dock and follows the keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              label: 'Open',
              onPressed: () => AppSheet.show<void>(
                context,
                title: 'Edit details',
                aboveDockedNavigation: true,
                builder: (_) => const AppTextField(label: 'Notes'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final sheet = find.byType(AppSheet);
    expect(tester.getRect(sheet).bottom, lessThanOrEqualTo(800 - 64 - 24));
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.getRect(sheet).bottom, lessThanOrEqualTo(520));
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
  });

  testWidgets('snackbar runs the undo action', (tester) async {
    var undone = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              label: 'Remove',
              onPressed: () => AppSnackbar.show(
                context,
                'Item removed.',
                onUndo: () => undone = true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Item removed.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    expect(undone, isTrue);
  });
}

Future<void> _checkSemantics(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  try {
    await tester.pump();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  } finally {
    semantics.dispose();
  }
}
