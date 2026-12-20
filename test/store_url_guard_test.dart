import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/gates/presentation/update_page.dart';

void main() {
  test('safeStoreUri allows only store https hosts and market:', () {
    expect(safeStoreUri('https://play.google.com/store/apps/details?id=com.prila.customer'), isNotNull);
    expect(safeStoreUri('https://apps.apple.com/app/id1'), isNotNull);
    expect(safeStoreUri('market://details?id=com.prila.customer'), isNotNull);
    expect(safeStoreUri('http://play.google.com/x'), isNull);
    expect(safeStoreUri('https://evil.example.com/x'), isNull);
    expect(safeStoreUri('https://play.google.com.evil.com/x'), isNull);
    expect(safeStoreUri('https://user@play.google.com/x'), isNull);
    expect(safeStoreUri('intent://x#Intent;scheme=http;end'), isNull);
    expect(safeStoreUri('javascript:alert(1)'), isNull);
    expect(safeStoreUri('file:///etc/passwd'), isNull);
    expect(safeStoreUri(''), isNull);
    expect(safeStoreUri(null), isNull);
  });
}
