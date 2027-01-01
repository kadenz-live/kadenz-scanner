/// A scan captured while offline, awaiting reconcile with the server.
class QueuedScan {
  const QueuedScan({
    required this.ticketId,
    required this.scannedAt,
    required this.deviceId,
    this.scanId,
    this.accountId,
    this.direction,
    this.confirm = false,
    this.listLoadedAt,
    this.clockOffset = Duration.zero,
    this.token,
    this.code,
    this.chipDigest,
    this.firstEntry = true,
  });

  final String ticketId;

  /// The phone's own clock; [clockOffset] corrects it.
  final DateTime scannedAt;
  final String deviceId;

  /// UUID per scan. It makes sending the same scan twice harmless, and an
  /// online check that got no answer shares it. Null for scans queued by an
  /// older build.
  final String? scanId;

  /// The account that scanned; only under it is the scan sent. Kept on this
  /// phone only.
  final String? accountId;

  /// `in` or `out`. Null for scans queued by an older build.
  final String? direction;

  /// Let in although the way out was only moments ago.
  final bool confirm;

  /// When the list that judged the scan was made.
  final DateTime? listLoadedAt;

  /// What the server's clock is ahead of this phone's.
  final Duration clockOffset;

  /// The scanned code. A scan with a way has to carry it, [code] or
  /// [chipDigest]. It is a way in, so it is never written into [toJson].
  final String? token;

  /// The typed code, in place of [token] and kept like it.
  final String? code;

  /// The digest of the chip that was read, in place of [token] and kept like
  /// it. Never the chip's number.
  final String? chipDigest;

  /// Counted as somebody let in for the first time. Kept on this phone only.
  final bool firstEntry;

  QueuedScan withSecrets({String? token, String? code, String? chipDigest}) =>
      QueuedScan(
        ticketId: ticketId,
        scannedAt: scannedAt,
        deviceId: deviceId,
        scanId: scanId,
        accountId: accountId,
        direction: direction,
        confirm: confirm,
        listLoadedAt: listLoadedAt,
        clockOffset: clockOffset,
        token: token,
        code: code,
        chipDigest: chipDigest,
        firstEntry: firstEntry,
      );

  /// What the reconcile endpoint takes.
  Map<String, dynamic> toWire() => {
    ..._plain(),
    'token': ?token,
    'code': ?code,
    'chip_digest': ?chipDigest,
  };

  Map<String, dynamic> _plain() => {
    'scan_id': ?scanId,
    'ticket_id': ticketId,
    'scanned_at': scannedAt.toUtc().toIso8601String(),
    'device_id': deviceId,
    'direction': ?direction,
    if (confirm) 'confirm': true,
    'list_loaded_at': ?listLoadedAt?.toUtc().toIso8601String(),
    if (direction != null) 'clock_offset': clockOffset.inMilliseconds / 1000,
  };

  /// What the offline store keeps in the open: all but [token], [code] and
  /// [chipDigest].
  Map<String, dynamic> toJson() => {
    ..._plain(),
    'account_id': ?accountId,
    if (!firstEntry) 'first_entry': false,
  };

  factory QueuedScan.fromJson(Map<String, dynamic> j) => QueuedScan(
    ticketId: j['ticket_id'] as String,
    scannedAt: DateTime.parse(j['scanned_at'] as String),
    deviceId: j['device_id'] as String,
    scanId: j['scan_id'] as String?,
    accountId: j['account_id'] as String?,
    direction: j['direction'] as String?,
    confirm: j['confirm'] == true,
    listLoadedAt: switch (j['list_loaded_at']) {
      final String value => DateTime.tryParse(value),
      _ => null,
    },
    clockOffset: switch (j['clock_offset']) {
      final num seconds => Duration(milliseconds: (seconds * 1000).round()),
      _ => Duration.zero,
    },
    token: j['token'] as String?,
    code: j['code'] as String?,
    firstEntry: j['first_entry'] != false,
  );
}

/// The first time somebody with a pass was here without a network. The only
/// thing kept about a pass.
class PassArrival {
  const PassArrival({
    required this.eventNameId,
    required this.scannedAt,
    this.accountId,
  });

  final String eventNameId;
  final DateTime scannedAt;

  /// Kept on this phone only.
  final String? accountId;

  Map<String, dynamic> toWire() => {
    'event_name_id': eventNameId,
    'scanned_at': scannedAt.toUtc().toIso8601String(),
  };

  Map<String, dynamic> toJson() => {...toWire(), 'account_id': ?accountId};

  factory PassArrival.fromJson(Map<String, dynamic> j) => PassArrival(
    eventNameId: j['event_name_id'] as String,
    scannedAt: DateTime.parse(j['scanned_at'] as String),
    accountId: j['account_id'] as String?,
  );
}
