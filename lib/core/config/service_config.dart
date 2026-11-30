import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/network/api_client.dart';

/// One row of the server's service visibility control (`GET /config/services`).
class ServiceVisibility {
  const ServiceVisibility({
    required this.serviceKey,
    required this.isVisible,
    required this.isComingSoon,
    required this.comingSoonMessage,
    required this.sortOrder,
  });

  final String serviceKey;
  final bool isVisible;
  final bool isComingSoon;
  final String comingSoonMessage;
  final int sortOrder;

  factory ServiceVisibility.fromJson(Map<String, dynamic> json) {
    final visible = json['isVisible'] as bool? ?? true;
    return ServiceVisibility(
      serviceKey: json['serviceKey'] as String? ?? '',
      isVisible: visible,
      // Hidden overrides Coming Soon.
      isComingSoon: visible && (json['isComingSoon'] as bool? ?? false),
      comingSoonMessage: (json['comingSoonMessage'] as String?)?.trim() ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'serviceKey': serviceKey,
    'isVisible': isVisible,
    'isComingSoon': isComingSoon,
    'comingSoonMessage': comingSoonMessage,
    'sortOrder': sortOrder,
  };
}

/// [ready] flips true once the saved copy (or the "all live" default) is in place, so Home never
/// paints a service that ops had hidden for the split second before the cache loads.
class ServiceConfigState {
  const ServiceConfigState({this.services = const [], this.ready = false});
  final List<ServiceVisibility> services;
  final bool ready;
}

final serviceConfigProvider =
    StateNotifierProvider<ServiceConfigController, ServiceConfigState>(
      (ref) => ServiceConfigController(ref),
    );

class ServiceConfigController extends StateNotifier<ServiceConfigState> {
  ServiceConfigController(this._ref) : super(const ServiceConfigState()) {
    _start();
  }

  final Ref _ref;
  static const _cacheKey = 'prila_service_config_v1';
  Timer? _poll;

  /// While the app is open, re-check every 5s so an admin hiding a service takes effect without
  /// the rider doing anything (resume + pull-to-refresh + tap-time checks cover the rest).
  static const _pollEvery = Duration(seconds: 5);

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    await _loadCache();
    _poll = Timer.periodic(_pollEvery, (_) => refresh());
    await refresh();
  }

  Future<void> _loadCache() async {
    var list = const <ServiceVisibility>[];
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_cacheKey);
      if (raw != null) list = _parse(jsonDecode(raw));
    } catch (_) {
      // no usable cache: fall back to "everything live"
    }
    if (mounted) state = ServiceConfigState(services: list, ready: true);
  }

  /// Startup, Home load, pull-to-refresh and app resume. Never throws: on failure the last good
  /// copy stays (config must not break Home).
  Future<void> refresh() async {
    try {
      final res = await _ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/config/services');
      final list = _parse(res.data);
      if (list.isEmpty || !mounted) return;
      state = ServiceConfigState(services: list, ready: true);
      try {
        (await SharedPreferences.getInstance()).setString(
          _cacheKey,
          jsonEncode({'services': [for (final s in list) s.toJson()]}),
        );
      } catch (_) {
        // cache just won't persist this time
      }
    } catch (_) {
      if (mounted && !state.ready) {
        state = ServiceConfigState(services: state.services, ready: true);
      }
    }
  }

  static List<ServiceVisibility> _parse(Object? json) {
    final raw = json is Map ? json['services'] : null;
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map<String, dynamic>) ServiceVisibility.fromJson(e),
    ];
  }
}

/// A service tile as Home shows it: the bootstrap tile plus its visibility state.
class HomeService {
  const HomeService({
    required this.tile,
    this.comingSoon = false,
    this.comingSoonMessage = '',
  });
  final ServiceTile tile;
  final bool comingSoon;
  final String comingSoonMessage;
}

/// Drops hidden services, flags Coming Soon ones, and orders by the server's sortOrder.
/// A service the server says nothing about stays live (fail open).
List<HomeService> applyServiceConfig(
  List<ServiceTile> tiles,
  List<ServiceVisibility> config,
) {
  final byKey = {for (final c in config) c.serviceKey: c};
  final out = <(int, HomeService)>[];
  for (final t in tiles) {
    final c = byKey[t.type];
    if (c != null && !c.isVisible) continue;
    out.add((
      c?.sortOrder ?? t.order,
      HomeService(
        tile: t,
        comingSoon: c?.isComingSoon ?? false,
        comingSoonMessage: c?.comingSoonMessage ?? '',
      ),
    ));
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final e in out) e.$2];
}
