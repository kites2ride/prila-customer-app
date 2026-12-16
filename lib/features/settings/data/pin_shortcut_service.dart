import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:customer/features/places/domain/place.dart';

enum PinShortcutResult { requested, unsupported, error }

/// Pins a shortcut icon on the Android home screen (MainActivity.kt, `com.prila/shortcuts`).
/// iOS and other platforms have no such API, so they report [PinShortcutResult.unsupported].
class PinShortcutService {
  PinShortcutService({MethodChannel? channel, bool Function()? isAndroid})
    : _channel = channel ?? const MethodChannel(channelName),
      _isAndroid = isAndroid ?? (() => !kIsWeb && Platform.isAndroid);

  static const channelName = 'com.prila/shortcuts';

  /// Launcher id of the pinned shortcut for a saved favourite.
  static String idFor(SavedLabel label) => switch (label) {
    SavedLabel.home => 'prila_home',
    SavedLabel.work => 'prila_work',
  };

  /// Ids of every favourite shortcut this app may have pinned (all [SavedLabel]s).
  static final favouriteIds = [for (final l in SavedLabel.values) idFor(l)];
  final MethodChannel _channel;
  final bool Function() _isAndroid;

  Future<PinShortcutResult> pin({
    required String id,
    required String shortLabel,
    required String longLabel,
    required Uri routeUri,
  }) async {
    if (!_isAndroid()) return PinShortcutResult.unsupported;
    try {
      final ok = await _channel.invokeMethod<bool>('pinShortcut', {
        'id': id,
        'shortLabel': shortLabel,
        'longLabel': longLabel,
        'routeUri': routeUri.toString(),
      });
      return ok == true
          ? PinShortcutResult.requested
          : PinShortcutResult.unsupported;
    } catch (_) {
      return PinShortcutResult.error;
    }
  }

  /// Keeps already-pinned favourite shortcuts honest: those in [active] get their current label,
  /// pinned ones for a favourite that no longer exists are disabled (the launcher greys them out).
  /// Best effort and silent: launchers without support just ignore it.
  Future<void> syncFavourites(List<({String id, String label, Uri routeUri})> active) async {
    if (!_isAndroid()) return;
    try {
      await _channel.invokeMethod<void>('syncShortcuts', {
        'managedIds': favouriteIds,
        'active': [
          for (final a in active) {'id': a.id, 'label': a.label, 'routeUri': a.routeUri.toString()},
        ],
      });
    } catch (_) {}
  }
}

final pinShortcutServiceProvider = Provider<PinShortcutService>(
  (ref) => PinShortcutService(),
);

/// Thin seam over the `quick_actions` plugin (long-press the app icon) so tests can inject a fake.
abstract class QuickActionsClient {
  void initialize(void Function(String type) onAction);
  Future<void> setItems(List<({String type, String title})> items);
}

class PluginQuickActionsClient implements QuickActionsClient {
  final _qa = const QuickActions();

  @override
  void initialize(void Function(String type) onAction) {
    _qa.initialize(onAction).catchError((_) {});
  }

  @override
  Future<void> setItems(List<({String type, String title})> items) async {
    try {
      await _qa.setShortcutItems([
        for (final i in items)
          ShortcutItem(type: i.type, localizedTitle: i.title),
      ]);
    } catch (_) {
      // launcher without shortcut support: nothing to show, nothing to fail
    }
  }
}

final quickActionsClientProvider = Provider<QuickActionsClient>(
  (ref) => PluginQuickActionsClient(),
);
