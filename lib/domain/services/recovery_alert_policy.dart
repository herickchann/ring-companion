/// Repeated low-readiness push notifications have a 48-hour cooldown.
/// Passive details remain visible; this is not a medical alert channel.
class RecoveryAlertPolicy {
  const RecoveryAlertPolicy();
  bool allows({
    required DateTime now,
    required String state,
    DateTime? lastAt,
    String? lastState,
  }) {
    if (lastAt == null) return true;
    final elapsed = now.difference(lastAt);
    if (elapsed.isNegative) return false;
    // A newly persistent pattern may be surfaced without repeating a watch cue.
    if (state == 'strained' && lastState == 'watch') return true;
    return elapsed >= const Duration(hours: 48);
  }
}
