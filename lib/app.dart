import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/brand.dart';
import 'core/l10n.dart';
import 'data/store.dart';
import 'features/home_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'state/app_state.dart';

class WateeraApp extends StatelessWidget {
  const WateeraApp({super.key, required this.store, this.appState});

  final AppStore store;
  final AppState? appState;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) => (appState ?? AppState(store: store))..init(),
      child: const _WateeraMaterialApp(),
    );
  }
}

/// لو أي ويدجت وقعت، المستخدم بيشوف رسالة هادية بدل شاشة حمرا.
/// بتتظبط مرة واحدة في main().
Widget wateeraErrorWidget(FlutterErrorDetails details) {
  return Container(
    color: Brand.background,
    alignment: Alignment.center,
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('وتيرة', style: Brand.heading(size: 20)),
        const SizedBox(height: 8),
        Text(
          'حصلت مشكلة في الشاشة دي. جرّب ترجع وتفتحها تاني.',
          style: Brand.body(size: 14, color: Brand.textMuted),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _WateeraMaterialApp extends StatelessWidget {
  const _WateeraMaterialApp();

  @override
  Widget build(BuildContext context) {
    final AppState app = context.watch<AppState>();
    final AppStrings strings = AppStrings(arabic: app.isArabic);
    final Locale locale = Locale(app.isArabic ? 'ar' : 'en');

    return StringsScope(
      strings: strings,
      child: MaterialApp(
        title: strings.appName,
        debugShowCheckedModeBanner: false,
        theme: buildWateeraTheme(),
        locale: locale,
        supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: !app.ready
            ? const _Splash()
            : (app.settings.onboardingDone
                ? const HomeShell()
                : const OnboardingScreen()),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Brand.background,
      body: Center(child: CircularProgressIndicator(color: Brand.accent)),
    );
  }
}
