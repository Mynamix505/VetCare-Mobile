import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/feature_flags.dart';
import 'core/network/api_client.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/pet_repository.dart';
import 'presentation/state/auth_notifier.dart';
import 'presentation/state/theme_controller.dart';

Future<void> main() async {
  // CR-02: у release-збірці демо-режим вимкнено, якщо явно не передано --dart-define=DEMO_MODE=true.
  const isDemo = bool.fromEnvironment('DEMO_MODE', defaultValue: !kReleaseMode);
  const baseUrl = String.fromEnvironment('API_BASE_URL');
  WidgetsFlutterBinding.ensureInitialized();
  final client = isDemo ? null : createApiClient(baseUrl);
  final PetRepository repository = isDemo
      ? DemoPetRepository(ukrainian: FeatureFlags.newUi)
      : ApiPetRepository(client!);
  // Реліз 2.0: у режимі сервера – вхід (JWT) перед доступом до даних.
  final auth = isDemo || !FeatureFlags.newUi
      ? null
      : AuthNotifier(ApiAuthRepository(client!), client);
  final themeController = await ThemeController.load();
  runApp(VetCareApp(
      repository: repository,
      isDemo: isDemo,
      themeController: themeController,
      authNotifier: auth));
}
