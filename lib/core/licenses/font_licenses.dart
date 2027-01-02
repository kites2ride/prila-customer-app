import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const kPlusJakartaSansLicenseAsset = 'assets/fonts/OFL-PlusJakartaSans.txt';

/// Flutter only collects licenses of pub packages. Fonts bundled as assets must be added by hand,
/// and the SIL Open Font License requires its text to ship with the app.
/// The text is read lazily, only when the licenses are requested. Call once, from `main()`.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(kPlusJakartaSansLicenseAsset);
    yield LicenseEntryWithLineBreaks(const ['Plus Jakarta Sans'], text);
  });
}
