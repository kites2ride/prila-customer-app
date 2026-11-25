import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/profile/application/member_since.dart';

void main() {
  final now = DateTime(2026, 11, 25, 12);

  test('a real server timestamp becomes the account creation date', () {
    final d = parseMemberSince('2026-03-14T09:30:00.000Z', now: now)!;
    expect(d.year, 2026);
    expect(d.month, 3);
  });

  test('garbage, null, ancient or future values are "unknown", never a made-up date', () {
    expect(parseMemberSince(null, now: now), isNull);
    expect(parseMemberSince(12345, now: now), isNull);
    expect(parseMemberSince('not a date', now: now), isNull);
    expect(parseMemberSince('2001-01-01T00:00:00Z', now: now), isNull);
    expect(parseMemberSince('2031-01-01T00:00:00Z', now: now), isNull);
  });
}
