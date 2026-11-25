import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App language (English / Telugu), persisted like the theme mode.
final localeProvider = StateNotifierProvider<LocaleController, Locale>((ref) => LocaleController());

class LocaleController extends StateNotifier<Locale> {
  LocaleController() : super(const Locale('en')) {
    _load();
  }

  static const supported = ['en', 'te'];
  static const _key = 'prila_locale';

  Future<void> _load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw != null && supported.contains(raw)) state = Locale(raw);
    } catch (_) {
      // keep the default
    }
  }

  Future<void> set(String code) async {
    if (!supported.contains(code)) return;
    state = Locale(code);
    try {
      await (await SharedPreferences.getInstance()).setString(_key, code);
    } catch (_) {
      // language just won't persist this time
    }
  }
}
