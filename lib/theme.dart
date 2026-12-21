import 'package:flutter/material.dart';

import 'data/store.dart';

const kAccent = Color(0xFF3DD6C6); // PULPY teal

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: kAccent,
    brightness: b,
    surface: dark ? const Color(0xFF12161C) : const Color(0xFFF6F8FA),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF0B0E12) : const Color(0xFFF0F3F6),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF161B22) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF0B0E12) : const Color(0xFFF0F3F6),
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF11151B) : Colors.white,
      indicatorColor: kAccent.withAlpha(60),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// App preferences (theme...).
class AppSettings extends ChangeNotifier {
  AppSettings(this.store);
  final JsonStore store;

  ThemeMode themeMode = ThemeMode.dark; // dark by default
  bool autoScan = true;

  Future<void> init() async {
    final j = await store.read('settings');
    if (j is Map) {
      themeMode = ThemeMode.values[(j['theme'] as int?) ?? ThemeMode.dark.index];
      autoScan = (j['autoScan'] as bool?) ?? true;
    }
    notifyListeners();
  }

  void _save() => store.write('settings', {'theme': themeMode.index, 'autoScan': autoScan});

  void setTheme(ThemeMode m) {
    themeMode = m;
    _save();
    notifyListeners();
  }

  void setAutoScan(bool v) {
    autoScan = v;
    _save();
    notifyListeners();
  }
}
