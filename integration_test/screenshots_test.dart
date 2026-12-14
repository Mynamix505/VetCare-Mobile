import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vetcare_mobile/core/config/feature_flags.dart';
import 'package:vetcare_mobile/core/l10n/uk_strings.dart';
import 'package:vetcare_mobile/main.dart' as app;

/// Скриншоти інтерфейсу на Android-пристрої (ПЗ № 19, «До / Після»).
/// Запуск: flutter drive --driver=test_driver/integration_test.dart
///   --target=integration_test/screenshots_test.dart --dart-define=ENABLE_NEW_UI=true|false
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final variant = FeatureFlags.newUi ? 'after' : 'before';

  // Пауза після дії: завершуються переходи й зникає налагоджувальний маркер дотику.
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    await binding.takeScreenshot('${variant}_$name');
  }

  testWidgets('captures $variant screens on device', (tester) async {
    app.main();
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    expect(find.text('Барсик'), findsOneWidget);
    await shot(tester, '1_list');

    if (FeatureFlags.newUi) {
      await tester.tap(find.text(UkStrings.addPet));
      await tester.pumpAndSettle();
      await tester.tap(find.text(UkStrings.save));
      await shot(tester, '2_add_sheet');
      // ПЗ № 22: стан збереження – кнопка заблокована, індикатор прогресу.
      await tester.enterText(
          find.widgetWithText(TextFormField, UkStrings.name), 'Рекс');
      await tester.enterText(
          find.widgetWithText(TextFormField, UkStrings.species), 'Собака');
      await tester.tap(find.text(UkStrings.save));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text(UkStrings.saving), findsOneWidget);
      await binding.takeScreenshot('${variant}_5_saving');
      await tester.pumpAndSettle();
      expect(find.text(UkStrings.petSaved), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await binding.takeScreenshot('${variant}_6_saved');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Барсик'));
    await settle(tester);
    expect(
        find.text(
            FeatureFlags.newUi ? UkStrings.medicalCard : 'Медицинская карта'),
        findsOneWidget);
    await shot(tester, '3_details');

    if (FeatureFlags.newUi) {
      await tester.tap(find.text(UkStrings.book));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(UkStrings.bookSoon), findsOneWidget);
      await binding.takeScreenshot('${variant}_4_book_feedback');
    } else {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Мои питомцы'), findsOneWidget);
    }
  });
}
