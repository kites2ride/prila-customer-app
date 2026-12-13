/// Display-only clean-up for place strings (Google Places / recents). The raw name, address and
/// coordinates stay untouched in booking payloads; only what the rider READS goes through here.
abstract final class PlaceDisplay {
  /// Google Plus Code prefix, e.g. `XQ4M+9R ` or `7JVW+4X, `.
  static final _plusCode = RegExp(r'^[A-Z0-9]{4,8}\+[A-Z0-9]{2,3}\s*,?\s*');

  static final _hasLatinLetter = RegExp(r'[A-Za-z]');
  static final _hasLower = RegExp(r'[a-z]');
  static const _small = {'of', 'and', 'the', 'in', 'at', 'on', 'for', 'to'};

  /// Removes a leading Plus Code. A string that is only a Plus Code becomes empty.
  static String stripPlusCode(String s) =>
      s.trim().replaceFirst(_plusCode, '').trim();

  /// Shouting ALL-CAPS Latin text → Title Case. Mixed-case and non-Latin (Telugu) text is left as is.
  static String normalizeCase(String s) {
    if (!_hasLatinLetter.hasMatch(s) || _hasLower.hasMatch(s)) return s;
    final words = s.toLowerCase().split(RegExp(r'(?<=\s)'));
    final out = StringBuffer();
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final core = w.trim();
      if (core.isEmpty) {
        out.write(w);
        continue;
      }
      if (i > 0 && _small.contains(core)) {
        out.write(w);
        continue;
      }
      out.write(_capFirstLetter(w));
    }
    return out.toString();
  }

  /// Capitalises the first letter of [w], also after `-`, `(` or `/` inside the word.
  static String _capFirstLetter(String w) {
    final b = StringBuffer();
    var up = true;
    for (final ch in w.split('')) {
      if (up && _hasLatinLetter.hasMatch(ch)) {
        b.write(ch.toUpperCase());
        up = false;
      } else {
        b.write(ch);
        if (ch == '-' || ch == '(' || ch == '/' || ch == '.') up = true;
      }
    }
    return b.toString();
  }

  static String title(String s) => normalizeCase(stripPlusCode(s));

  /// Subtitles/addresses: strip the Plus Code, then also normalise shouting.
  static String subtitle(String s) => normalizeCase(stripPlusCode(s));
}
