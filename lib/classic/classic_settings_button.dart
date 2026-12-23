import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../ui/pages/settings_page.dart';
import '../ui/theme.dart';

/// The only thing added to the original screens: a way to Settings, so the
/// design can be switched back.
class ClassicSettingsButton extends StatelessWidget {
  const ClassicSettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Tetapan',
        icon: const Icon(Icons.settings, color: Colors.white),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const _SettingsScreen()),
        ),
      );
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen();

  @override
  Widget build(BuildContext context) {
    final dark = switch (AppScope.of(context).themeMode) {
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      final mode => mode == ThemeMode.dark,
    };
    return Theme(
      data: buildTheme(dark ? Brightness.dark : Brightness.light),
      child: const Scaffold(body: SettingsPage(showBack: true)),
    );
  }
}
