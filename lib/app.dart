import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'classic/splash_screen.dart';
import 'core/app_state.dart';
import 'ui/shell.dart';
import 'ui/stage.dart';
import 'ui/theme.dart';

/// Shows either the new design or the original one, on the same data.
class EziParcelApp extends StatelessWidget {
  const EziParcelApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: Builder(builder: (context) {
          final state = AppScope.of(context);
          final classic = state.design == AppDesign.classic;
          return MaterialApp(
            // A new key per design, so switching starts from its first screen.
            key: ValueKey(state.design),
            debugShowCheckedModeBanner: false,
            title: 'UKM EziParcel',
            locale: state.locale,
            supportedLocales: const [Locale('ms'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            scrollBehavior: const _TouchLikeScrolling(),
            theme: classic
                ? ThemeData(fontFamily: 'Roboto')
                : buildTheme(Brightness.light),
            darkTheme: classic ? null : buildTheme(Brightness.dark),
            themeMode: classic ? ThemeMode.light : state.themeMode,
            builder: (context, child) => Stage(child: child!),
            home: classic ? const SplashScreen() : const AppShell(),
          );
        }),
      );
}

/// Lets a mouse drag the page like a finger, for people trying the web link.
class _TouchLikeScrolling extends MaterialScrollBehavior {
  const _TouchLikeScrolling();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
