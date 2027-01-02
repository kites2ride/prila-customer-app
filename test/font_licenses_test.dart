import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/licenses/font_licenses.dart';

void main() {
  testWidgets('Plus Jakarta Sans OFL text is bundled and registered', (tester) async {
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    registerFontLicenses();

    final entries = (await tester.runAsync(() => LicenseRegistry.licenses.toList()))!;

    expect(entries, hasLength(1));
    expect(entries.single.packages, ['Plus Jakarta Sans']);
    final text = entries.single.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('The Plus Jakarta Sans Project Authors'));
    expect(text, contains('SIL Open Font License, Version 1.1'));
  });
}
