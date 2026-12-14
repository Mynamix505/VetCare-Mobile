import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'core/config/feature_flags.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/palette.dart';
import 'data/repositories/pet_repository.dart';
import 'presentation/screens/pets/pets_screen.dart';
import 'presentation/screens/pets_v2/pets_screen_v2.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/state/auth_notifier.dart';
import 'presentation/state/pets_notifier.dart';
import 'presentation/state/theme_controller.dart';

class VetCareApp extends StatelessWidget {
  const VetCareApp({
    super.key,
    required this.repository,
    required this.isDemo,
    this.newUi = FeatureFlags.newUi,
    this.themeController,
    this.authNotifier,
  });

  final PetRepository repository;
  final bool isDemo;
  final bool newUi;

  /// Перемикач тем (реліз 2.0). Старий інтерфейс (ENABLE_NEW_UI=false) лишається світлим.
  final ThemeController? themeController;

  /// Вхід через API (реліз 2.0). null – демо-режим без сервера.
  final AuthNotifier? authNotifier;

  Locale get _locale => newUi ? const Locale('uk') : const Locale('ru');

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) {
            final pets = PetsNotifier(repository);
            // У режимі сервера список завантажується лише після входу.
            if (authNotifier == null) pets.load();
            return pets;
          }),
          if (authNotifier != null)
            ChangeNotifierProvider<AuthNotifier>.value(value: authNotifier!),
          ChangeNotifierProvider(
              create: (_) => themeController ?? ThemeController()),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) => MaterialApp(
            title: 'VetCare Mobile',
            debugShowCheckedModeBanner: false,
            theme: newUi ? buildVetTheme(Brightness.light) : buildAppTheme(),
            darkTheme: newUi ? buildVetTheme(Brightness.dark) : null,
            themeMode:
                newUi ? context.watch<ThemeController>().mode : ThemeMode.light,
            themeAnimationDuration: const Duration(milliseconds: 250),
            locale: _locale,
            supportedLocales: [_locale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: child,
          ),
          child: !newUi
              ? PetsScreen(isDemo: isDemo)
              : authNotifier == null
                  ? PetsScreenV2(isDemo: isDemo)
                  : const _AuthGate(),
        ),
      );
}

/// Без сесії – екран входу; після входу – «Мої улюбленці» з даними з сервера.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    if (auth.session == null) return const LoginScreen();
    return _PetsLoader(
      key: ValueKey(auth.session!.token),
      onLogout: () {
        context.read<PetsNotifier>().clear();
        auth.logout();
      },
    );
  }
}

class _PetsLoader extends StatefulWidget {
  const _PetsLoader({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  State<_PetsLoader> createState() => _PetsLoaderState();
}

class _PetsLoaderState extends State<_PetsLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<PetsNotifier>().load());
  }

  @override
  Widget build(BuildContext context) =>
      PetsScreenV2(isDemo: false, onLogout: widget.onLogout);
}
