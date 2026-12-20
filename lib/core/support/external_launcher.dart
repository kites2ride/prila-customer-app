import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens `tel:`, `sms:` and `https:` links. A seam over url_launcher so call / share flows are testable.
abstract class ExternalLauncher {
  /// True when the OS handed the link to an app.
  Future<bool> open(Uri uri, {bool external = false});
}

class UrlExternalLauncher implements ExternalLauncher {
  const UrlExternalLauncher();

  @override
  Future<bool> open(Uri uri, {bool external = false}) async {
    try {
      return await launchUrl(
        uri,
        mode: external ? LaunchMode.externalApplication : LaunchMode.platformDefault,
      );
    } catch (_) {
      return false;
    }
  }
}

final externalLauncherProvider = Provider<ExternalLauncher>(
  (_) => const UrlExternalLauncher(),
);
