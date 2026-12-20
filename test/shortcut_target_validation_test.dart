import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';

ShortcutTarget? _t(String q) => ShortcutTarget.fromUri(Uri.parse('prila://book?type=place&$q'));

void main() {
  test('valid place link is kept', () {
    final t = _t('lat=17.4&lng=78.4&name=Cafe');
    expect(t!.kind, ShortcutKind.place);
    expect(t.place!.lat, 17.4);
    expect(t.place!.name, 'Cafe');
  });

  test('out-of-range or non-finite coordinates fall back to plain book', () {
    for (final q in ['lat=91&lng=0', 'lat=-91&lng=0', 'lat=0&lng=181', 'lat=0&lng=-181', 'lat=NaN&lng=0', 'lat=Infinity&lng=0']) {
      expect(_t(q)!.kind, ShortcutKind.book, reason: q);
    }
  });

  test('name is stripped of control chars and capped at 80', () {
    final t = _t('lat=1&lng=1&name=${Uri.encodeComponent('A\u0000B\nC${'x' * 200}')}');
    final n = t!.place!.name;
    expect(n.length, lessThanOrEqualTo(80));
    expect(RegExp(r'[\u0000-\u001F]').hasMatch(n), isFalse);
  });
}
