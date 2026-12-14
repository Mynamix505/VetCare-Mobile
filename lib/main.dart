import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/feature_flags.dart';
import 'core/network/api_client.dart';
import 'data/repositories/pet_repository.dart';

void main() {
  // CR-02: у release-збірці демо-режим вимкнено, якщо явно не передано --dart-define=DEMO_MODE=true.
  const isDemo = bool.fromEnvironment('DEMO_MODE', defaultValue: !kReleaseMode);
  const baseUrl = String.fromEnvironment('API_BASE_URL');
  WidgetsFlutterBinding.ensureInitialized();
  final PetRepository repository = isDemo
      ? DemoPetRepository(ukrainian: FeatureFlags.newUi)
      : ApiPetRepository(createApiClient(baseUrl));
  runApp(VetCareApp(repository: repository, isDemo: isDemo));
}
