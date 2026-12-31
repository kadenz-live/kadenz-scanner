/// Every `status` the scanner API answers with on a check (kadenz ADR-0110).
///
/// A status this build does not know becomes [unrecognised], which the app
/// reports as "not checked": it neither lets anyone in nor calls them out.
enum ScanStatus {
  ok('ok'),
  alreadyUsed('already_used'),
  notForThisEvent('not_for_this_event'),
  doorClosed('door_closed'),
  revoked('revoked'),
  versionMismatch('version_mismatch'),
  eventCancelled('event_cancelled'),
  eventNotScannable('event_not_scannable'),
  eventCutoffReached('event_cutoff_reached'),
  unknown('unknown'),
  invalidSignature('invalid_signature'),
  unrecognised(null);

  const ScanStatus(this.wire);

  /// The string on the wire, null for [unrecognised].
  final String? wire;

  static ScanStatus fromWire(String? value) => values.firstWhere(
    (s) => s.wire != null && s.wire == value,
    orElse: () => unrecognised,
  );
}
