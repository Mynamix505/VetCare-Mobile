import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vetcare_mobile/app.dart';
import 'package:vetcare_mobile/core/l10n/uk_strings.dart';
import 'package:vetcare_mobile/data/models/pet_model.dart';
import 'package:vetcare_mobile/data/repositories/auth_repository.dart';
import 'package:vetcare_mobile/data/repositories/pet_repository.dart';
import 'package:vetcare_mobile/presentation/state/auth_notifier.dart';
import 'package:vetcare_mobile/presentation/state/theme_controller.dart';

DioException _status(int code) {
  final options = RequestOptions(path: '/');
  return DioException(
      requestOptions: options,
      response: Response<Object?>(requestOptions: options, statusCode: code));
}

/// Імітація сервера: owner – успіх, vet – роль без доступу до /pets, 3 невдалі спроби → 429.
class _FakeAuth implements AuthRepository {
  int failures = 0;

  @override
  Future<AuthSession> login(String email, String password) async {
    if (failures >= 3) throw _status(429);
    if (password != 'correct-pass') {
      failures++;
      throw _status(401);
    }
    return AuthSession(
        token: 'token-$email', role: email.startsWith('vet') ? 'vet' : 'owner');
  }
}

class _FakePets implements PetRepository {
  _FakePets(this.client);

  final Dio client;

  @override
  Future<List<PetModel>> fetchPets() async {
    final auth = client.options.headers['Authorization'] as String?;
    if (auth == null) throw _status(401);
    if (auth.contains('vet@')) throw _status(403);
    return const [PetModel(id: '1', name: 'Барсик', species: 'Кіт')];
  }

  @override
  Future<PetModel> createPet(PetDraft draft) => throw UnimplementedError();
}

Future<Dio> _pump(WidgetTester tester, _FakeAuth auth) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final client = Dio();
  await tester.pumpWidget(VetCareApp(
    repository: _FakePets(client),
    isDemo: false,
    newUi: true,
    themeController: ThemeController(ThemeMode.light),
    authNotifier: AuthNotifier(auth, client),
  ));
  await tester.pumpAndSettle();
  return client;
}

Future<void> _login(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('login-email')), email);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('validates the form before calling the server', (tester) async {
    final auth = _FakeAuth();
    await _pump(tester, auth);
    expect(find.text(UkStrings.loginTitle), findsOneWidget);
    await _login(tester, 'not-an-email', '123');
    expect(find.text(UkStrings.emailInvalid), findsOneWidget);
    expect(find.text(UkStrings.passwordShort), findsOneWidget);
    expect(auth.failures, 0);
  });

  testWidgets('owner logs in, sees pets with a bearer token and logs out',
      (tester) async {
    final client = await _pump(tester, _FakeAuth());
    await _login(tester, 'owner@vetcare.ua', 'wrong-pass');
    expect(find.text(UkStrings.loginWrong), findsOneWidget);
    await _login(tester, 'owner@vetcare.ua', 'correct-pass');
    expect(find.text('Барсик'), findsOneWidget);
    expect(client.options.headers['Authorization'],
        'Bearer token-owner@vetcare.ua');
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(find.text(UkStrings.loginTitle), findsOneWidget);
    expect(client.options.headers.containsKey('Authorization'), isFalse);
  });

  testWidgets('vet role gets a clear RBAC message instead of the list',
      (tester) async {
    await _pump(tester, _FakeAuth());
    await _login(tester, 'vet@vetcare.ua', 'correct-pass');
    expect(
        find.text(
            'Розділ «Мої улюбленці» доступний лише обліковому запису власника тварини.'),
        findsOneWidget);
  });

  testWidgets('too many attempts show the rate-limit message (429)',
      (tester) async {
    await _pump(tester, _FakeAuth());
    for (var i = 0; i < 4; i++) {
      await _login(tester, 'owner@vetcare.ua', 'wrong-pass-$i');
    }
    expect(find.text(UkStrings.loginTooMany), findsOneWidget);
  });

  test('server pet id may be numeric', () {
    final pet = PetModel.fromJson({'id': 7, 'name': 'Луна', 'species': 'Пес'});
    expect(pet.id, '7');
  });
}
