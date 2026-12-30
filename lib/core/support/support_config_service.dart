import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Used only when the app is offline and has never cached the Admin value.
const kFallbackEmergencyNumber = '112';

/// Support + emergency numbers from `GET /public/support-config` (Admin-managed, no auth, no app release).
/// Nothing here is hardcoded except the offline-first-run emergency fallback above.
class SupportConfig {
  const SupportConfig({
    this.phone = '',
    this.whatsApp = '',
    this.emergencyNumber = kFallbackEmergencyNumber,
    this.hoursEn = '',
    this.hoursTe = '',
    this.email = '',
  });

  factory SupportConfig.fromJson(Map<String, dynamic> json) {
    String s(String k) => (json[k] as String?)?.trim() ?? '';
    String first(String a, String b) => s(a).isNotEmpty ? s(a) : s(b);
    final emergency = s('emergencyNumber');
    return SupportConfig(
      phone: first('supportPhone', 'customerSupportPhone'),
      whatsApp: first('supportWhatsapp', 'customerSupportWhatsApp'),
      emergencyNumber: emergency.isEmpty ? kFallbackEmergencyNumber : emergency,
      hoursEn: s('supportHoursEn'),
      hoursTe: s('supportHoursTe'),
      email: first('supportEmail', 'customerSupportEmail'),
    );
  }

  Map<String, dynamic> toJson() => {
    'supportPhone': phone,
    'supportWhatsapp': whatsApp,
    'emergencyNumber': emergencyNumber,
    'supportHoursEn': hoursEn,
    'supportHoursTe': hoursTe,
    'supportEmail': email,
  };

  final String phone;
  final String whatsApp;
  final String emergencyNumber;
  final String hoursEn;
  final String hoursTe;

  /// Customer support email (account-restore requests). Admin-managed; empty until the first fetch.
  final String email;

  static final _valid = RegExp(r'^\+?[0-9 ()\-]{3,20}$');
  bool get hasPhone => _valid.hasMatch(phone);
  bool get hasWhatsApp => _valid.hasMatch(whatsApp);
  bool get hasEmergency => emergencyNumber.trim().isNotEmpty;
  bool get hasEmail => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  /// Digits only (`91XXXXXXXXXX`) for `https://wa.me/{digits}`.
  String get whatsAppDigits => whatsApp.replaceAll(RegExp(r'[^0-9]'), '');

  String get phoneDisplay => formatPhone(phone);
  String get whatsAppDisplay => formatPhone(whatsApp);

  /// `+91 98765 43210` for a 10-digit Indian number (with or without 91 / +91); anything else as given.
  static String formatPhone(String raw) {
    final d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length == 12 && d.startsWith('91')) {
      return '+91 ${d.substring(2, 7)} ${d.substring(7)}';
    }
    if (d.length == 10) return '+91 ${d.substring(0, 5)} ${d.substring(5)}';
    return raw.trim();
  }
}

/// Local copy so the Help sheet has numbers instantly on the next launch, even offline.
class SupportConfigStore {
  const SupportConfigStore();
  static const key = 'support_config_v1';

  Future<SupportConfig?> read() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(key);
      if (raw == null) return null;
      return SupportConfig.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(SupportConfig cfg) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        key,
        jsonEncode(cfg.toJson()),
      );
    } catch (_) {
      /* cache is best effort */
    }
  }
}

final supportConfigStoreProvider = Provider<SupportConfigStore>(
  (_) => const SupportConfigStore(),
);

/// Unauthenticated client: the support config works before sign-in.
final supportConfigDioProvider = Provider<Dio>(
  (_) => Dio(
    BaseOptions(
      baseUrl: AppEnv.apiBaseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  ),
);

/// Cache first (never blocks the UI), then refreshes from the network in the background.
class SupportConfigNotifier extends Notifier<SupportConfig> {
  Future<void>? _inflight;
  var _disposed = false;

  @override
  SupportConfig build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(_init);
    return const SupportConfig();
  }

  Future<void> _init() async {
    final cached = await ref.read(supportConfigStoreProvider).read();
    if (_disposed) return;
    if (cached != null) state = cached;
    await refresh();
  }

  /// Fetches the Admin numbers and caches them. Never throws; offline keeps the cache.
  Future<void> refresh() => _inflight ??= _fetch().whenComplete(
    () => _inflight = null,
  );

  Future<void> _fetch() async {
    try {
      final res = await ref
          .read(supportConfigDioProvider)
          .get<Map<String, dynamic>>('/public/support-config');
      var body = res.data ?? const <String, dynamic>{};
      if (body['data'] is Map) {
        body = (body['data'] as Map).cast<String, dynamic>();
      }
      final cfg = SupportConfig.fromJson(body);
      if (_disposed) return;
      state = cfg;
      await ref.read(supportConfigStoreProvider).write(cfg);
    } catch (_) {
      // Offline or bad payload: keep whatever the cache gave us.
    }
  }
}

final supportConfigProvider =
    NotifierProvider<SupportConfigNotifier, SupportConfig>(
      SupportConfigNotifier.new,
    );

Future<void> dialSupport(
  BuildContext context,
  SupportConfig cfg, {
  ExternalLauncher? launcher,
}) => dialNumber(
  context,
  cfg.hasPhone ? cfg.phone : '',
  launcher: launcher,
);

/// Dials [number] (helpline or an emergency number from config); a snackbar when it is empty or cannot be opened.
Future<void> dialNumber(
  BuildContext context,
  String number, {
  ExternalLauncher? launcher,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final digits = number.replaceAll(RegExp(r'[^0-9+]'), '');
  final ok =
      digits.isNotEmpty &&
      await (launcher ?? const UrlExternalLauncher()).open(
        Uri(scheme: 'tel', path: digits),
      );
  if (!ok) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
  }
}

/// [message] is prefilled in the chat (e.g. the ride the rider is asking about).
Future<void> whatsAppSupport(
  BuildContext context,
  SupportConfig cfg, {
  String? message,
  ExternalLauncher? launcher,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final number = cfg.whatsAppDigits;
  final ok =
      number.isNotEmpty &&
      await (launcher ?? const UrlExternalLauncher()).open(
        Uri.parse(
          'https://wa.me/$number${message == null ? '' : '?text=${Uri.encodeComponent(message)}'}',
        ),
        external: true,
      );
  if (!ok) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
  }
}
