/// Quick-feedback chips on the rating screen. The keys are what the server stores (stable English
/// identifiers, never translated); the screen shows a localised label for each.
const positiveRatingTags = [
  'polite',
  'safe',
  'on_time',
  'clean_vehicle',
  'knew_route',
];
const negativeRatingTags = [
  'rude',
  'unsafe_driving',
  'asked_extra_money',
  'late',
  'dirty_vehicle',
  'wrong_route',
];

/// 4–5 stars → what went well; 1–3 stars → what went wrong.
bool isPositiveRating(int stars) => stars >= 4;

List<String> ratingTagsFor(int stars) =>
    isPositiveRating(stars) ? positiveRatingTags : negativeRatingTags;

/// When the stars change, drop chips that no longer apply (a "Polite" chip must not ride along with a
/// 1-star "Rude" complaint).
Set<String> keepApplicableTags(Set<String> selected, int stars) {
  final allowed = ratingTagsFor(stars).toSet();
  return selected.where(allowed.contains).toSet();
}
