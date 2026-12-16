/// Query clean-up for strict geocoders (OSM/Nominatim return 0 results for `Cyber Towers - HITEC City`).
/// The user's raw text stays in the field; only what we send to autocomplete is normalised.
abstract final class PlaceQuery {
  static final _separators = RegExp(r'[-–—/]+');
  static final _spaces = RegExp(r'\s+');

  /// Hyphens/dashes/slashes → space, repeated whitespace collapsed, trimmed.
  static String normalize(String raw) =>
      raw.replaceAll(_separators, ' ').replaceAll(_spaces, ' ').trim();

  /// For a long comma-separated address: the first two segments, normalised. Null when there is no
  /// shorter form worth a retry.
  static String? fallback(String raw) {
    final parts = raw
        .split(',')
        .map(normalize)
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 3) return null; // two segments is already the short form
    return parts.take(2).join(' ');
  }
}
