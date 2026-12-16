/// Where an ad may appear. [wire] is the server's slot name; slim slots are 16:5, the rest 16:9.
enum AdSlot {
  bookingSearching('BOOKING_SEARCHING', 16 / 5),
  activeRide('ACTIVE_RIDE', 16 / 5),
  homeBanner('HOME_BANNER', 16 / 9),
  postRide('POST_RIDE', 16 / 9);

  const AdSlot(this.wire, this.aspectRatio);
  final String wire;
  final double aspectRatio;

  bool get isSlim => aspectRatio > 2;

  static AdSlot? fromWire(String? v) {
    for (final s in AdSlot.values) {
      if (s.wire == v) return s;
    }
    return null;
  }
}

/// What a tap does: `NONE` | `IN_APP` | `WHATSAPP` | `CALL` | `WEB_URL`.
enum AdCtaType { none, inApp, whatsapp, call, webUrl }

AdCtaType _cta(String? v) => switch (v) {
  'IN_APP' => AdCtaType.inApp,
  'WHATSAPP' => AdCtaType.whatsapp,
  'CALL' => AdCtaType.call,
  'WEB_URL' => AdCtaType.webUrl,
  _ => AdCtaType.none,
};

/// One campaign from `GET /ads/active`. The server already picked the language for [imageUrl];
/// [imageUrlEn] / [imageUrlTe] are kept so the widget can apply the same rule locally.
class AdBanner {
  const AdBanner({
    required this.id,
    required this.title,
    required this.slot,
    required this.imageUrlEn,
    this.imageUrlTe,
    this.ctaType = AdCtaType.none,
    this.ctaValue,
  });

  final String id;
  final String title;
  final AdSlot slot;
  final String imageUrlEn;
  final String? imageUrlTe;
  final AdCtaType ctaType;
  final String? ctaValue;

  double get aspectRatio => slot.aspectRatio;

  /// Telugu creative for the `te` locale when one exists, otherwise English.
  String imageFor(String languageCode) {
    final te = imageUrlTe?.trim();
    return languageCode == 'te' && te != null && te.isNotEmpty ? te : imageUrlEn;
  }

  /// Returns null for an entry the app cannot show (missing id / image / unknown slot).
  static AdBanner? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString();
    final slot = AdSlot.fromWire(raw['slot']?.toString());
    // `imageUrl` is the server's per-language pick; imageUrlEn / imageUrlTe appear on richer payloads.
    final en = (raw['imageUrlEn'] ?? raw['imageUrl'])?.toString();
    if (id == null || id.isEmpty || slot == null || en == null || en.isEmpty) return null;
    final te = raw['imageUrlTe']?.toString();
    return AdBanner(
      id: id,
      title: raw['title']?.toString() ?? '',
      slot: slot,
      imageUrlEn: en,
      imageUrlTe: (te == null || te.isEmpty) ? null : te,
      ctaType: _cta(raw['ctaType']?.toString()),
      ctaValue: raw['ctaValue']?.toString(),
    );
  }
}
