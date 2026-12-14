import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vetcare_mobile/core/config/feature_flags.dart';
import 'package:vetcare_mobile/core/l10n/uk_strings.dart';
import 'package:vetcare_mobile/main.dart' as app;
import 'package:vetcare_mobile/presentation/state/theme_controller.dart';

/// Скриншоти інтерфейсу на Android-пристрої: «До / Після» редизайну (ПЗ № 19)
/// і ті самі екрани релізу 2.0 у світлій та темній темах (ПЗ № 29–30).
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
    await binding.takeScreenshot(name);
  }

  /// Ключові екрани: список, форма з валідацією, картка тварини.
  Future<void> keyScreens(WidgetTester tester, String prefix) async {
    expect(find.text('Барсик'), findsOneWidget);
    await shot(tester, '${prefix}_1_list');
    await tester.tap(find.text(UkStrings.addPet));
    await tester.pumpAndSettle();
    await tester.tap(find.text(UkStrings.save));
    await shot(tester, '${prefix}_2_add_sheet');
    await tester.tap(find.text(UkStrings.cancel));
    await settle(tester);
    await tester.tap(find.text('Барсик'));
    await settle(tester);
    expect(find.text(UkStrings.medicalCard), findsOneWidget);
    await shot(tester, '${prefix}_3_details');
    await tester.tap(find.byType(BackButton));
    await settle(tester);
  }

  testWidgets('captures $variant screens on device', (tester) async {
    // Стартуємо зі світлої теми незалежно від системних налаштувань емулятора.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ThemeController.storageKey, 'light');
    await app.main();
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();

    if (!FeatureFlags.newUi) {
      expect(find.text('Барсик'), findsOneWidget);
      await shot(tester, 'before_1_list');
      await tester.tap(find.text('Барсик'));
      await settle(tester);
      expect(find.text('Медицинская карта'), findsOneWidget);
      await shot(tester, 'before_3_details');
      return;
    }

    await keyScreens(tester, 'light');

    // Перемикач у шапці: та сама послідовність екранів у темній темі.
    await tester.tap(find.byKey(const Key('theme-toggle')));
    await settle(tester);
    expect(prefs.getString(ThemeController.storageKey), 'dark');
    await keyScreens(tester, 'dark');

    // Зворотний зв’язок цільової дії та стан збереження (ПЗ № 22) – у темній темі.
    await tester.tap(find.text('Барсик'));
    await settle(tester);
    await tester.tap(find.text(UkStrings.book));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(UkStrings.bookSoon), findsOneWidget);
    await binding.takeScreenshot('dark_4_book_feedback');
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await settle(tester);
    await tester.tap(find.text(UkStrings.addPet));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, UkStrings.name), 'Рекс');
    await tester.enterText(
        find.widgetWithText(TextFormField, UkStrings.species), 'Собака');
    await tester.tap(find.text(UkStrings.save));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text(UkStrings.saving), findsOneWidget);
    await binding.takeScreenshot('light_5_saving');
    await tester.pumpAndSettle();
    expect(find.text(UkStrings.petSaved), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await binding.takeScreenshot('light_6_saved');
  });
}
