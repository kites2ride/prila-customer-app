import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/service_config.dart';

ServiceTile _tile(String type, int order) =>
    ServiceTile(type: type, name: type, order: order);

ServiceVisibility _cfg(
  String key, {
  bool visible = true,
  bool soon = false,
  int order = 1,
  String message = '',
}) => ServiceVisibility.fromJson({
  'serviceKey': key,
  'isVisible': visible,
  'isComingSoon': soon,
  'comingSoonMessage': message,
  'sortOrder': order,
});

void main() {
  final tiles = [
    _tile('bike', 1),
    _tile('auto', 2),
    _tile('parcel', 3),
    _tile('logistics', 4),
  ];

  test('no config → every service stays live (fail open)', () {
    final out = applyServiceConfig(tiles, const []);
    expect(out.map((s) => s.tile.type), ['bike', 'auto', 'parcel', 'logistics']);
    expect(out.any((s) => s.comingSoon), isFalse);
  });

  test('hidden services disappear; coming soon stays and is flagged', () {
    final out = applyServiceConfig(tiles, [
      _cfg('bike', order: 1),
      _cfg('auto', visible: false, order: 2),
      _cfg('parcel', soon: true, order: 3, message: 'Parcel lands in March'),
      _cfg('logistics', order: 4),
    ]);
    expect(out.map((s) => s.tile.type), ['bike', 'parcel', 'logistics']);
    final parcel = out.firstWhere((s) => s.tile.type == 'parcel');
    expect(parcel.comingSoon, isTrue);
    expect(parcel.comingSoonMessage, 'Parcel lands in March');
  });

  test('hidden overrides coming soon', () {
    final c = _cfg('bike', visible: false, soon: true);
    expect(c.isComingSoon, isFalse);
  });

  test('all hidden → empty list', () {
    final out = applyServiceConfig(tiles, [
      for (final t in tiles) _cfg(t.type, visible: false, order: t.order),
    ]);
    expect(out, isEmpty);
  });

  test('server sortOrder drives the order', () {
    final out = applyServiceConfig(tiles, [
      _cfg('bike', order: 4),
      _cfg('auto', order: 3),
      _cfg('parcel', order: 2),
      _cfg('logistics', order: 1),
    ]);
    expect(out.map((s) => s.tile.type), ['logistics', 'parcel', 'auto', 'bike']);
  });

  test('ServiceVisibility round-trips through the cache JSON', () {
    final c = _cfg('auto', soon: true, order: 2, message: 'Soon');
    final back = ServiceVisibility.fromJson(c.toJson());
    expect(back.serviceKey, 'auto');
    expect(back.isComingSoon, isTrue);
    expect(back.comingSoonMessage, 'Soon');
    expect(back.sortOrder, 2);
  });
}
