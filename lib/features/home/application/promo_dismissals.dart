import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Frequency capping for the Home promo, stored on the phone per promo key (the server's version key changes
/// whenever Admin edits or replaces the promo, so a new promo always starts visible).
///
/// Rules, from Admin's "Show" setting:
/// - `once`: hidden for good after the rider dismisses it (✕) or taps its button.
/// - `daily`: hidden for 24 hours after ✕.
/// - `weekly`: hidden for 7 days after ✕.
/// - `every_open`: ✕ hides it until the app is opened again (nothing saved).
/// Merely seeing the promo never counts: only an explicit ✕ or button tap does.
class PromoDismissals extends StateNotifier<Map<String, int>?> {
  PromoDismissals({DateTime Function()? clock}) : _clock = clock ?? DateTime.now, super(null) {
    _load();
  }

  static const prefsKey = 'home_promo_dismissed_v1';

  /// Old keys beyond this are dropped so the map never grows without bound.
  static const _maxKept = 20;

  final DateTime Function() _clock;

  /// Dismissed this app session (also covers `every_open`, which is never saved).
  final Set<String> _session = {};

  Future<void> _load() async {
    var saved = <String, int>{};
    try {
      final raw = (await SharedPreferences.getInstance()).getString(prefsKey);
      if (raw != null) {
        final m = jsonDecode(raw);
        if (m is Map) {
          for (final e in m.entries) {
            if (e.value is num) saved[e.key.toString()] = (e.value as num).toInt();
          }
        }
      }
    } catch (_) {
      saved = {}; // unreadable store: start clean, never crash the home screen
    }
    if (mounted) state = {...saved, ...?state};
  }

  /// true until the saved dismissals are read, so a capped promo never flashes in and back out.
  bool get loading => state == null;

  bool isHidden(String key, String frequency) {
    if (_session.contains(key)) return true;
    final at = state?[key];
    if (at == null) return false;
    final since = _clock().millisecondsSinceEpoch - at;
    return switch (frequency) {
      'once' => true,
      'daily' => since < const Duration(hours: 24).inMilliseconds,
      'weekly' => since < const Duration(days: 7).inMilliseconds,
      _ => false,
    };
  }

  /// The rider closed the promo with ✕.
  Future<void> dismiss(String key, String frequency) => _record(key, frequency);

  /// The rider tapped the promo's button: only a `once` promo is used up by that.
  Future<void> acted(String key, String frequency) async {
    if (frequency == 'once') await _record(key, frequency);
  }

  Future<void> _record(String key, String frequency) async {
    _session.add(key);
    if (frequency == 'every_open') {
      state = {...?state}; // rebuild listeners; nothing persisted
      return;
    }
    final next = {...?state, key: _clock().millisecondsSinceEpoch};
    if (next.length > _maxKept) {
      final oldest = next.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      for (final e in oldest.take(next.length - _maxKept)) {
        next.remove(e.key);
      }
    }
    state = next;
    try {
      await (await SharedPreferences.getInstance()).setString(prefsKey, jsonEncode(next));
    } catch (_) {
      // could not save: still hidden for this session
    }
  }
}

final promoDismissalsProvider = StateNotifierProvider<PromoDismissals, Map<String, int>?>(
  (ref) => PromoDismissals(),
);
