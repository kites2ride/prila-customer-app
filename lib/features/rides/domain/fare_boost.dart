/// The "+₹10 / +₹20 ..." choices shown when no pilot accepted.
///
/// Each option is an EXTRA amount on top of what the rider already added, so the choices shrink as the
/// total approaches the cap. The server has the last word (step, cap, on/off); this only decides which
/// buttons are worth showing. Empty list = nothing to offer (feature off, or already at the cap).
List<int> boostOptions({
  required int currentPaise,
  required int stepPaise,
  required int maxPaise,
  int maxOptions = 5,
}) {
  if (stepPaise <= 0 || maxPaise <= 0) return const [];
  final room = maxPaise - (currentPaise < 0 ? 0 : currentPaise);
  if (room < stepPaise) return const [];
  return [
    for (var i = 1; i <= maxOptions && i * stepPaise <= room; i++)
      i * stepPaise,
  ];
}
