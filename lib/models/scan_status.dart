/// Every `status` the scanner API answers with on a check.
///
/// A status this build does not know becomes [unrecognised], which the app
/// reports as "not checked": it neither lets anyone in nor calls them out.
enum ScanStatus {
  ok('ok'),
  returned('returned'),
  wentOut('went_out'),
  alreadyUsed('already_used'),
  justLeft('just_left'),
  alreadyOut('already_out'),
  notInYet('not_in_yet'),
  noReentry('no_reentry'),
  noExit('no_exit'),
  scanIdUsed('scan_id_used'),
  invalidScanId('invalid_scan_id'),
  invalidDirection('invalid_direction'),
  invalidPlace('invalid_place'),
  passOk('pass_ok'),
  frontOnly('front_only'),
  passNotYet('pass_not_yet'),
  passOver('pass_over'),
  passEnded('pass_ended'),
  passOnly('pass_only'),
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
