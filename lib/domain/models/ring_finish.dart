/// The finish the ring was bought in.
///
/// Nothing in the protocol reports this. The Device Information Service
/// carries a firmware and a hardware revision, and two rings of different
/// colours ship identical strings for both — the finish is a cosmetic choice
/// made at assembly, not something the firmware knows about itself. So the
/// only honest way to have it is to ask once and remember the answer.
enum RingFinish {
  silver,
  black,
  gold,
  roseGold;

  String get label => switch (this) {
        RingFinish.silver => 'Silver',
        RingFinish.black => 'Black',
        RingFinish.gold => 'Gold',
        RingFinish.roseGold => 'Rose gold',
      };

  /// Persisted by name rather than by index, so adding a finish later cannot
  /// silently repaint every ring already stored.
  static RingFinish? fromName(String? name) {
    if (name == null) return null;
    for (final finish in RingFinish.values) {
      if (finish.name == name) return finish;
    }
    return null;
  }
}
