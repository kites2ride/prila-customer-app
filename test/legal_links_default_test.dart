import 'package:customer/core/config/bootstrap_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('blank / non-https legal URLs fall back to prila.in; admin https values win', () {
    final blank = BootstrapConfig.fromJson({'support': {'termsUrl': '', 'privacyUrl': 'http://x.in/p'}});
    expect(blank.termsUrl, kDefaultTermsUrl);
    expect(blank.privacyUrl, kDefaultPrivacyUrl);
    final set = BootstrapConfig.fromJson({'support': {'termsUrl': 'https://a.in/t', 'privacyUrl': 'https://a.in/p'}});
    expect(set.termsUrl, 'https://a.in/t');
    expect(set.privacyUrl, 'https://a.in/p');
    expect(BootstrapConfig.safeDefaults().termsUrl, kDefaultTermsUrl);
    expect(BootstrapConfig.safeDefaults().privacyUrl, kDefaultPrivacyUrl);
  });
}
