import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vetcare_mobile/app.dart';
import 'package:vetcare_mobile/core/l10n/uk_strings.dart';
import 'package:vetcare_mobile/core/theme/palette.dart';
import 'package:vetcare_mobile/data/repositories/pet_repository.dart';
import 'package:vetcare_mobile/presentation/state/theme_controller.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

Future<void> _pump(WidgetTester tester, ThemeController controller) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(VetCareApp(
      repository: DemoPetRepository(ukrainian: true),
      isDemo: true,
      newUi: true,
      themeController: controller));
  await tester.pumpAndSettle();
}

Color _background(WidgetTester tester) =>
    Theme.of(tester.element(find.text(UkStrings.petsTitle)))
        .scaffoldBackgroundColor;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('palettes use the specified colours and meet WCAG AA contrast', () {
    const l = VetPalette.light, d = VetPalette.dark;
    expect(l.background, const Color(0xFFF8FAFC));
    expect(l.surface, const Color(0xFFFFFFFF));
    expect(l.ink, const Color(0xFF0F172A));
    expect(d.background, const Color(0xFF0B1120));
    expect(d.surface, const Color(0xFF1E293B));
    expect(d.ink, const Color(0xFFF1F5F9));
    for (final p in [l, d]) {
      expect(_contrast(p.ink, p.background), greaterThanOrEqualTo(7));
      expect(_contrast(p.ink, p.surface), greaterThanOrEqualTo(7));
      expect(_contrast(p.muted, p.background), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('header toggle switches light ⇄ dark and persists the choice',
      (tester) async {
    final controller = ThemeController(ThemeMode.light);
    await _pump(tester, controller);
    expect(_background(tester), VetPalette.light.background);
    expect(find.byTooltip(UkStrings.themeDark), findsOneWidget);

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();
    expect(controller.mode, ThemeMode.dark);
    expect(_background(tester), VetPalette.dark.background);
    expect(find.byTooltip(UkStrings.themeLight), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ThemeController.storageKey), 'dark');

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();
    expect(_background(tester), VetPalette.light.background);
    expect(prefs.getString(ThemeController.storageKey), 'light');
  });

  testWidgets('saved theme is restored on next launch', (tester) async {
    SharedPreferences.setMockInitialValues(
        {ThemeController.storageKey: 'dark'});
    final restored = await ThemeController.load();
    expect(restored.mode, ThemeMode.dark);
    await _pump(tester, restored);
    expect(_background(tester), VetPalette.dark.background);
  });

  testWidgets('old UI (ENABLE_NEW_UI=false) stays light', (tester) async {
    await tester.pumpWidget(VetCareApp(
        repository: DemoPetRepository(),
        isDemo: true,
        newUi: false,
        themeController: ThemeController(ThemeMode.dark)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('theme-toggle')), findsNothing);
  });
}
