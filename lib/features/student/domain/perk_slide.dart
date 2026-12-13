/// One slide of the Student Perks showcase. Text and the optional banner come from the admin config.
enum PerkKey {
  freeRide('free_ride'),
  commute('commute'),
  quickVerify('quick_verify');

  const PerkKey(this.wire);
  final String wire;

  static PerkKey? parse(Object? v) {
    for (final k in values) {
      if (k.wire == v) return k;
    }
    return null;
  }
}

class StudentPerkSlide {
  const StudentPerkSlide({required this.key, required this.title, required this.subtitle, this.imageUrl});

  final PerkKey key;
  final String title;
  final String subtitle;

  /// https banner from admin. null = draw the built-in card for [key].
  final String? imageUrl;

  /// null when the entry is unusable (unknown key, no text); the caller drops it.
  static StudentPerkSlide? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final key = PerkKey.parse(raw['key']);
    final title = raw['title'];
    final subtitle = raw['subtitle'];
    if (key == null || title is! String || subtitle is! String || title.trim().isEmpty) return null;
    final img = raw['imageUrl'];
    final url = img is String && img.trim().toLowerCase().startsWith('https://') ? img.trim() : null;
    return StudentPerkSlide(key: key, title: title.trim(), subtitle: subtitle.trim(), imageUrl: url);
  }

  Map<String, dynamic> toJson() => {
    'key': key.wire,
    'title': title,
    'subtitle': subtitle,
    if (imageUrl != null) 'imageUrl': imageUrl,
  };
}

/// Parses the bootstrap list (max 4). Empty or invalid input yields an empty list so callers fall back to [defaultPerkSlides].
List<StudentPerkSlide> parsePerkSlides(Object? raw) =>
    raw is List ? raw.map(StudentPerkSlide.tryParse).whereType<StudentPerkSlide>().take(4).toList() : const [];

/// Used only when an older server sends no slides. Same copy as the backend default.
const defaultPerkSlides = <StudentPerkSlide>[
  StudentPerkSlide(
    key: PerkKey.freeRide,
    title: 'Take 5 rides, get 1 FREE',
    subtitle: 'Complete 5 rides on Prila and unlock a free ride (up to ₹40 off) automatically.',
  ),
  StudentPerkSlide(
    key: PerkKey.commute,
    title: 'Built for daily college rides',
    subtitle: 'Unlock student-only coupons and lower fares on everyday campus trips.',
  ),
  StudentPerkSlide(
    key: PerkKey.quickVerify,
    title: 'Verify once in 30 seconds',
    subtitle: 'Snap a clear photo of your College ID. Once approved, perks apply automatically.',
  ),
];
