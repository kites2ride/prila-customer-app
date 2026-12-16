import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Creates the live-trip share link and copies it. Shared by the live ride screen and the Help sheet.
Future<void> shareLiveTrip(
  BuildContext context,
  WidgetRef ref,
  String rideId,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final share = await ref.read(devicesRepositoryProvider).createShare(rideId);
  final path = share?['path']?.toString();
  if (path == null) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.helpUnavailable)));
    return;
  }
  await Clipboard.setData(ClipboardData(text: path));
  messenger.showSnackBar(SnackBar(content: Text(l10n.shareTripCopied)));
}
