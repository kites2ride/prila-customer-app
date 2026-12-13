import 'package:customer/features/places/domain/place_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('stripPlusCode', () {
    test('removes a leading plus code', () {
      expect(
        PlaceDisplay.stripPlusCode('XQ4M+9R Huzurabad, Telangana'),
        'Huzurabad, Telangana',
      );
      expect(PlaceDisplay.stripPlusCode('7JVW+4X, Warangal'), 'Warangal');
      expect(PlaceDisplay.stripPlusCode('XQ4M+9R'), '');
    });
    test('leaves normal text and mid-string codes alone', () {
      expect(
        PlaceDisplay.stripPlusCode('MGM Hospital, Warangal'),
        'MGM Hospital, Warangal',
      );
      expect(PlaceDisplay.stripPlusCode('Near XQ4M+9R'), 'Near XQ4M+9R');
      expect(PlaceDisplay.stripPlusCode('  Kazipet  '), 'Kazipet');
    });
  });

  group('normalizeCase', () {
    test('title-cases ALL-CAPS', () {
      expect(
        PlaceDisplay.normalizeCase('HUZURABAD MUNICIPALITY OFFICE'),
        'Huzurabad Municipality Office',
      );
      expect(
        PlaceDisplay.normalizeCase('BUS STAND OF KAZIPET'),
        'Bus Stand of Kazipet',
      );
      expect(
        PlaceDisplay.normalizeCase('RTC X-ROADS (MAIN)'),
        'Rtc X-Roads (Main)',
      );
    });
    test('keeps mixed-case, acronyms in mixed text, and Telugu', () {
      expect(PlaceDisplay.normalizeCase('MGM Hospital'), 'MGM Hospital');
      expect(
        PlaceDisplay.normalizeCase('Kazipet Junction'),
        'Kazipet Junction',
      );
      expect(PlaceDisplay.normalizeCase('హుజూరాబాద్'), 'హుజూరాబాద్');
      expect(PlaceDisplay.normalizeCase('123 456'), '123 456');
    });
  });

  test('title/subtitle combine both', () {
    expect(
      PlaceDisplay.title('XQ4M+9R HUZURABAD MUNICIPALITY'),
      'Huzurabad Municipality',
    );
    expect(
      PlaceDisplay.subtitle('XQ4M+9R, Huzurabad, Telangana'),
      'Huzurabad, Telangana',
    );
  });
}
