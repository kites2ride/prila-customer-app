import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bumped just before the rider flips the theme, so the app can play the switch transition for a
/// user tap but apply the saved theme silently at launch.
final themeUserSwitchProvider = StateProvider<int>((ref) => 0);

final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(
    onUserSwitch: () => ref.read(themeUserSwitchProvider.notifier).state++,
  ),
);

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController({this.onUserSwitch}) : super(ThemeMode.light) {
    _load();
  }

  final void Function()? onUserSwitch;

  static const _key = 'prila_theme_mode';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == 'dark') state = ThemeMode.dark;
    if (raw == 'light') state = ThemeMode.light;
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode != state) onUserSwitch?.call();
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> toggle() =>
      setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}
