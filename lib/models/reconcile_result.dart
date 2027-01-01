/// A conflict surfaced by the server during reconcile — typically a
/// double-scan across devices or against an online scan in the offline window.
class ReconcileConflict {
  const ReconcileConflict({
    required this.ticketId,
    required this.reason,
    this.deviceId,
    this.ticketCode,
    this.scannedAt,
    this.alreadyCheckedInAt,
    this.alreadyCheckedInBy,
  });

  final String ticketId;

  /// already_used | unknown | not_eligible | door_closed | invalid_timestamp |
  /// not_scannable | invalid_signature | signature_mismatch | chip_ended
  final String reason;
  final String? deviceId;
  final String? ticketCode;

  /// When this phone let the ticket in.
  final DateTime? scannedAt;
  final DateTime? alreadyCheckedInAt;
  final String? alreadyCheckedInBy;

  factory ReconcileConflict.fromJson(Map<String, dynamic> j) =>
      ReconcileConflict(
        ticketId: j['ticket_id'] as String,
        reason: (j['reason'] as String?) ?? 'unknown',
        deviceId: j['device_id'] as String?,
        ticketCode: j['ticket_code'] as String?,
        scannedAt: _time(j['scanned_at']),
        alreadyCheckedInAt: _time(j['already_checked_in_at']),
        alreadyCheckedInBy: j['already_checked_in_by'] as String?,
      );

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}

/// Outcome of a reconcile run.
class ReconcileResult {
  const ReconcileResult({required this.acceptedCount, required this.conflicts});

  final int acceptedCount;
  final List<ReconcileConflict> conflicts;

  int get conflictCount => conflicts.length;
  bool get hasConflicts => conflicts.isNotEmpty;

  /// `duplicates` are scans the server had already processed (a send that was
  /// repeated). Each carries its first outcome, so it counts as that again.
  factory ReconcileResult.fromJson(Map<String, dynamic> j) {
    final replayed = ((j['duplicates'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .toList();
    return ReconcileResult(
      acceptedCount:
          ((j['accepted_count'] as int?) ?? 0) +
          replayed.where((r) => r['reason'] == null).length,
      conflicts: [
        ...((j['conflicts'] as List?) ?? const []).cast<Map<String, dynamic>>(),
        ...replayed.where((r) => r['reason'] != null),
      ].map(ReconcileConflict.fromJson).toList(),
    );
  }
}
