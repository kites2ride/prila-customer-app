import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the Prila design rules (docs/UI_REFERENCE.md) so they cannot silently regress:
///  - zero gradients,
///  - no raw colours / hex codes outside the token files,
///  - Lucide icons only (no Material `Icons.*`),
///  - no heavy shadows on normal widgets (`elevation:` above 2).
/// Widgets built to an explicit visual spec (exact glass/neutral hex values, one-shot sheen sweep).
const _specced = [
  'core/widgets/prila_bottom_nav.dart',
  'core/widgets/animated_search_border.dart',
  'core/widgets/prila_vehicle_icon.dart',
  'features/auth/presentation/phone_login_page.dart',
  'features/home/presentation/recent_destinations_card.dart',
];

void main() {
  // Files allowed to define colours or paint with raw colours.
  bool exempt(String path) {
    final p = path.replaceAll('\\', '/');
    return p.endsWith('core/theme/prila_colors.dart') ||
        p.endsWith('core/theme/prila_theme.dart') ||
        p.contains('/l10n/') ||
        p.contains('core/maps/') || // canvas painting of map marker bitmaps
        _specced.any(p.endsWith);
  }

  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !exempt(f.path))
      .toList();

  List<String> offenders(RegExp re) {
    final out = <String>[];
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        if (re.hasMatch(line)) out.add('${f.path}:${i + 1}: ${line.trim()}');
      }
    }
    return out;
  }

  test('no gradients anywhere in app code', () {
    expect(offenders(RegExp(r'\b(Linear|Radial|Sweep)Gradient\b|\bbrandGradient\b|ShaderMask')), isEmpty);
  });

  test('no raw Colors.* or hex colours outside the token files', () {
    expect(offenders(RegExp(r'\bColors\.(?!transparent)[a-zA-Z]|Color\(0x')), isEmpty);
  });

  test('icons are Lucide only (no Material Icons.*), except the two vehicle glyphs in service_icon.dart', () {
    final bad = offenders(RegExp(r'(?<![A-Za-z])Icons\.[a-z]')).where((l) => !l.replaceAll('\\', '/').contains('core/widgets/service_icon.dart')).toList();
    expect(bad, isEmpty);
  });

  test('no heavy elevation on normal widgets', () {
    final heavy = offenders(RegExp(r'\belevation:\s*([3-9]|\d{2,})'));
    expect(heavy, isEmpty);
  });

  test('no hardcoded support / emergency phone numbers in app code (Admin-managed only)', () {
    // Quoted 10-13 digit numbers (optional +) and literal tel: / wa.me numbers. 112 lives only as the
    // offline-first-run fallback constant and is 3 digits, so it is not matched.
    final bad = offenders(RegExp(r'''['"]\+?\d{10,13}['"]|tel:\+?\d|wa\.me/\d'''));
    expect(bad, isEmpty);
  });
}
