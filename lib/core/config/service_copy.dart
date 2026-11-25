import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/l10n/app_localizations.dart';

/// One-line description of a service: the server's text (per language) when it sends one, otherwise
/// the app's default for the type. Shared by Home and the vehicle picker so they never disagree.
String serviceSubtitle(AppLocalizations l10n, String lang, ServiceTile s) {
  final fromServer = s.subtitle.resolve(lang);
  if (fromServer.isNotEmpty) return fromServer;
  return switch (s.type) {
    'bike' => l10n.serviceSubtitleBike,
    'auto' => l10n.serviceSubtitleAuto,
    'parcel' => l10n.serviceSubtitleParcel,
    'logistics' => l10n.serviceSubtitleLogistics,
    _ => '',
  };
}
