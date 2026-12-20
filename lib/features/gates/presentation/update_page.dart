import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/l10n/app_localizations.dart';

const _allowedStoreHosts = {'play.google.com', 'apps.apple.com', 'itunes.apple.com'};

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

class UpdatePage extends ConsumerWidget {
  const UpdatePage({super.key, required this.requiredUpdate});

  final bool requiredUpdate;

  Future<void> _update(BuildContext context, WidgetRef ref) async {
    final cfg = ref.read(bootstrapProvider).valueOrNull;
    if (Platform.isAndroid) {
      try {
        final info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable) {
          await InAppUpdate.performImmediateUpdate();
          return;
        }
      } catch (_) {}
    }
    final raw = cfg?.storeUrl;
    if (raw == null || raw.isEmpty) return;
    final uri = safeStoreUri(raw);
    if (uri == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).updateStoreUnavailable)),
        );
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                requiredUpdate ? l10n.updateRequiredTitle : l10n.updateOptionalTitle,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              PrilaButton(label: l10n.updateNow, onPressed: () => _update(context, ref)),
              if (!requiredUpdate) ...[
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
