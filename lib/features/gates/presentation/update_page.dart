import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/gates/presentation/back_to_ride_button.dart';
import 'package:customer/l10n/app_localizations.dart';

const _allowedStoreHosts = {'play.google.com', 'apps.apple.com', 'itunes.apple.com'};

/// Android applicationId (android/app/build.gradle.kts). Used to build the Play Store fallback
/// when the server gives no (or an unsafe) store link, so a rider is never stuck on this screen.
const kAndroidPackageName = 'com.prila.customer';

/// The server-supplied store link is only opened when it is a Play / App Store https URL or a
/// `market:` deep link. Anything else (http, intent:, javascript:, other hosts) is rejected.
Uri? safeStoreUri(String? raw) {
  if (raw == null) return null;
  final uri = Uri.tryParse(raw.trim());
  if (uri == null) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'market') return uri;
  if (scheme == 'https' && uri.userInfo.isEmpty && _allowedStoreHosts.contains(uri.host.toLowerCase())) {
    return uri;
  }
  return null;
}

/// Links to try, in order, for "Update now": the (allowlisted) server URL first, then on Android
/// the Play Store app (`market:`) and the Play Store web page built from [packageName].
/// Empty on iOS without a valid server URL: the screen then offers support instead.
List<Uri> updateLaunchCandidates({
  required String? storeUrl,
  required bool isAndroid,
  String packageName = kAndroidPackageName,
}) {
  final out = <Uri>[];
  final server = safeStoreUri(storeUrl);
  if (server != null) out.add(server);
  if (isAndroid) {
    for (final u in [
      Uri.parse('market://details?id=$packageName'),
      Uri.parse('https://play.google.com/store/apps/details?id=$packageName'),
    ]) {
      if (!out.contains(u)) out.add(u);
    }
  }
  return out;
}

class UpdatePage extends ConsumerStatefulWidget {
  const UpdatePage({super.key, required this.requiredUpdate});

  final bool requiredUpdate;

  @override
  ConsumerState<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends ConsumerState<UpdatePage> {
  bool _busy = false;
  bool _showSupport = false;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _update() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_isAndroid) {
        try {
          final info = await InAppUpdate.checkForUpdate();
          if (info.updateAvailability == UpdateAvailability.updateAvailable) {
            await InAppUpdate.performImmediateUpdate();
            return;
          }
        } catch (_) {}
      }
      if (!mounted) return;
      final cfg = ref.read(bootstrapProvider).valueOrNull;
      final launcher = ref.read(externalLauncherProvider);
      for (final uri in updateLaunchCandidates(storeUrl: cfg?.storeUrl, isAndroid: _isAndroid)) {
        if (await launcher.open(uri, external: true)) return;
      }
      if (!mounted) return;
      setState(() => _showSupport = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).updateStoreUnavailable)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final support = ref.watch(supportConfigProvider);
    final launcher = ref.read(externalLauncherProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.requiredUpdate ? l10n.updateRequiredTitle : l10n.updateOptionalTitle,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              PrilaButton(
                key: const Key('update_now'),
                label: l10n.updateNow,
                loading: _busy,
                onPressed: _busy ? null : _update,
              ),
              if (_showSupport) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.updateContactSupport,
                  key: const Key('update_support_hint'),
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                PrilaButton(
                  key: const Key('update_call_support'),
                  kind: PrilaButtonKind.secondary,
                  icon: LucideIcons.phone,
                  label: l10n.callSupport,
                  onPressed: () => dialSupport(context, support, launcher: launcher),
                ),
                if (support.hasWhatsApp) ...[
                  const SizedBox(height: 12),
                  PrilaButton(
                    key: const Key('update_whatsapp_support'),
                    kind: PrilaButtonKind.secondary,
                    icon: LucideIcons.messageCircle,
                    label: l10n.whatsAppSupport,
                    onPressed: () => whatsAppSupport(context, support, launcher: launcher),
                  ),
                ],
              ],
              // A forced update must not strand a rider mid-ride (tracking, SOS, chat).
              if (widget.requiredUpdate) const BackToRideButton(),
              if (!widget.requiredUpdate) ...[
                const SizedBox(height: 12),
                TextButton(onPressed: () => context.go('/home'), child: Text(l10n.later)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
