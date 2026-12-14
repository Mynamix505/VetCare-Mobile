import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vetcare_mobile/core/l10n/uk_strings.dart';
import 'package:vetcare_mobile/main.dart' as app;
import 'package:vetcare_mobile/presentation/state/theme_controller.dart';

/// Наскрізний сценарій релізу 2.0 на емуляторі Android проти справжнього сервера
/// (Docker: API + PostgreSQL + Redis, дані – scripts/seed.js). Це сценарій демонстрації
/// на захисті: вхід → помилка пароля → RBAC 403 → список із сервера → темна тема → 429.
/// Запуск: flutter drive ... --target=integration_test/api_login_test.dart
///   --dart-define=ENABLE_NEW_UI=true --dart-define=DEMO_MODE=false
///   --dart-define=API_BASE_URL=http://10.0.2.2:3000
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const ownerPassword = String.fromEnvironment('SEED_OWNER_PASSWORD',
      defaultValue: 'Owner-demo-2026');
  const vetPassword = String.fromEnvironment('SEED_VET_PASSWORD',
      defaultValue: 'Vet-demo-2026!');

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await binding.takeScreenshot(name);
  }

  Future<void> login(WidgetTester tester, String email, String password) async {
    await tester.enterText(find.byKey(const Key('login-email')), email);
    await tester.enterText(find.byKey(const Key('login-password')), password);
    await tester.tap(find.byKey(const Key('login-submit')));
    await settle(tester);
  }

  Future<void> logout(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('logout')));
    await settle(tester);
    expect(find.text(UkStrings.loginTitle), findsOneWidget);
  }

  testWidgets('login, RBAC and rate limit against the real API',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ThemeController.storageKey, 'light');
    await app.main();
    await binding.convertFlutterSurfaceToImage();
    await settle(tester);

    expect(find.text(UkStrings.loginTitle), findsOneWidget);
    await shot(tester, 'login_1_form');

    // Спроба 1: невірний пароль → 401.
    await login(tester, 'owner@vetcare.ua', 'wrong-password');
    expect(find.text(UkStrings.loginWrong), findsOneWidget);
    await shot(tester, 'login_2_wrong');

    // Спроба 2: роль vet → токен видано, але /pets заборонено (403, RBAC).
    await login(tester, 'vet@vetcare.ua', vetPassword);
    expect(find.textContaining('доступний лише обліковому запису власника'),
        findsOneWidget);
    await shot(tester, 'login_3_rbac_403');
    await logout(tester);

    // Спроба 3: власник → дані з PostgreSQL через API з JWT.
    await login(tester, 'owner@vetcare.ua', ownerPassword);
    expect(find.text('Барсик'), findsOneWidget);
    expect(find.text('Луна'), findsOneWidget);
    await shot(tester, 'login_4_owner_list');

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await settle(tester);
    await shot(tester, 'login_5_owner_list_dark');
    await logout(tester);
    await shot(tester, 'login_6_form_dark');

    // Спроби 4–5: невірний пароль; спроба 6 перевищує ліміт 5 / 15 хв → 429.
    for (var i = 0; i < 2; i++) {
      await login(tester, 'owner@vetcare.ua', 'wrong-password-$i');
      expect(find.text(UkStrings.loginWrong), findsOneWidget);
    }
    await login(tester, 'owner@vetcare.ua', ownerPassword);
    expect(find.text(UkStrings.loginTooMany), findsOneWidget);
    await shot(tester, 'login_7_rate_limited');
  });
}
