/// A scan captured while offline, awaiting reconcile with the server.
class QueuedScan {
  const QueuedScan({
    required this.ticketId,
    required this.scannedAt,
    required this.deviceId,
    this.scanId,
    this.attemptedAt,
    this.accountId,
  });

  final String ticketId;
  final DateTime scannedAt;
  final String deviceId;

  /// UUID per queued scan. It makes sending the same scan twice harmless.
  /// Null for scans queued by an older build.
  final String? scanId;

  /// Server time of an online check of this ticket that got no answer before
  /// the list took over. The server may have admitted the ticket then; kept on
  /// this phone only, to tell that apart from a second admission.
  final DateTime? attemptedAt;

  /// The account that scanned; only under it is the scan sent. Kept on this
  /// phone only.
  final String? accountId;

  /// What the reconcile endpoint takes.
  Map<String, dynamic> toWire() => {
    'scan_id': ?scanId,
    'ticket_id': ticketId,
    'scanned_at': scannedAt.toUtc().toIso8601String(),
    'device_id': deviceId,
  };

  /// What the offline store keeps.
  Map<String, dynamic> toJson() => {
    ...toWire(),
    'attempted_at': ?attemptedAt?.toUtc().toIso8601String(),
    'account_id': ?accountId,
  };

  factory QueuedScan.fromJson(Map<String, dynamic> j) => QueuedScan(
    ticketId: j['ticket_id'] as String,
    scannedAt: DateTime.parse(j['scanned_at'] as String),
    deviceId: j['device_id'] as String,
    scanId: j['scan_id'] as String?,
    accountId: j['account_id'] as String?,
    attemptedAt: switch (j['attempted_at']) {
      final String value => DateTime.tryParse(value),
      _ => null,
    },
  );
}
