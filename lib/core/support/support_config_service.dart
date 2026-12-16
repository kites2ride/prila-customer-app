import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Rider-facing helpline numbers from `GET /public/support-config` (admin-editable, no app release needed).
class SupportConfig {
  const SupportConfig({
    this.phone = '',
    this.whatsApp = '',
    this.hoursEn = '',
    this.hoursTe = '',
  });

  factory SupportConfig.fromJson(Map<String, dynamic> json) {
    String s(String k) => (json[k] as String?)?.trim() ?? '';
    return SupportConfig(
      phone: s('customerSupportPhone'),
      whatsApp: s('customerSupportWhatsApp'),
      hoursEn: s('supportHoursEn'),
      hoursTe: s('supportHoursTe'),
    );
  }

  final String phone;
  final String whatsApp;
  final String hoursEn;
  final String hoursTe;

  static final _valid = RegExp(r'^\+?[0-9 ()\-]{3,20}$');
  bool get hasPhone => _valid.hasMatch(phone);
  bool get hasWhatsApp => _valid.hasMatch(whatsApp);
}

/// Reads the public support config; never throws (falls back to the bootstrap `support.phone`).
class SupportConfigService {
  SupportConfigService(this._dio, this._bootstrapPhone);
  final Dio _dio;
  final String? _bootstrapPhone;

  Future<SupportConfig> load() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/public/support-config',
      );
      var body = res.data ?? const <String, dynamic>{};
      if (body['data'] is Map)
        body = (body['data'] as Map).cast<String, dynamic>();
      final cfg = SupportConfig.fromJson(body);
      if (cfg.phone.isNotEmpty || cfg.whatsApp.isNotEmpty) return cfg;
    } catch (_) {
      // Offline or bad payload: use the bootstrap number below.
    }
    return SupportConfig(phone: _bootstrapPhone?.trim() ?? '');
  }
}

final supportConfigServiceProvider = Provider<SupportConfigService>(
  (ref) => SupportConfigService(
    Dio(
      BaseOptions(
        baseUrl: AppEnv.apiBaseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ),
    ),
    ref.watch(bootstrapProvider).valueOrNull?.supportPhone,
  ),
);

final supportConfigProvider = FutureProvider.autoDispose<SupportConfig>(
  (ref) => ref.watch(supportConfigServiceProvider).load(),
);

String _digits(String n) => n.replaceAll(RegExp(r'[^0-9+]'), '');

Future<void> dialSupport(BuildContext context, SupportConfig cfg) =>
    dialNumber(context, cfg.hasPhone ? cfg.phone : '');

/// Dials [number] (helpline or an emergency number from config); a snackbar when it is empty or cannot be opened.
Future<void> dialNumber(BuildContext context, String number) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final digits = _digits(number);
  final ok =
      digits.isNotEmpty && await launchUrl(Uri(scheme: 'tel', path: digits));
  if (!ok)
    messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
}

/// [message] is prefilled in the chat (e.g. the ride the rider is asking about).
Future<void> whatsAppSupport(
  BuildContext context,
  SupportConfig cfg, {
  String? message,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final number = _digits(cfg.hasWhatsApp ? cfg.whatsApp : cfg.phone)
      .replaceAll('+', '');
  final ok =
      number.isNotEmpty &&
      await launchUrl(
        Uri.parse(
          'https://wa.me/$number${message == null ? '' : '?text=${Uri.encodeComponent(message)}'}',
        ),
        mode: LaunchMode.externalApplication,
      );
  if (!ok)
    messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
}
