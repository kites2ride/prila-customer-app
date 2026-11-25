import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Support flow: dials the support number from bootstrap. There is no in-app Support screen yet,
/// so when the server sends no (valid) number the rider sees a short message instead of a dead tap.
Future<void> callSupport(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final number = ref.read(bootstrapProvider).valueOrNull?.supportPhone?.trim();
  if (number == null || number.isEmpty || !RegExp(r'^\+?[0-9 ()\-]{3,20}$').hasMatch(number)) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
    return;
  }
  final ok = await launchUrl(Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^0-9+]'), '')));
  if (!ok) messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
}
