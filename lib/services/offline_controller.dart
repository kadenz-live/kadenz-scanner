import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/offline_manifest.dart';
import '../models/queued_scan.dart';
import '../models/reconcile_result.dart';
import '../models/validation_result.dart';
import 'api_service.dart';
import 'manifest_verifier.dart';
import 'offline_store.dart';
import 'offline_validator.dart';

/// Raised when a manifest was refused (kadenz#1823, ADR-0055).
///
/// Carries the reason so the UI can say which of the three refusals happened —
/// "the document was edited" and "this build does not hold the signing key"
/// need very different operator responses.
class ManifestRejectedException implements Exception {
  const ManifestRejectedException(this.reason);

  final ManifestRejection reason;

  @override
  String toString() => 'ManifestRejectedException(${reason.name})';
}

/// Coordinates offline preparation, offline scanning, and reconcile for one
/// event. UI listens to this; all storage + validation goes through it.
class OfflineController extends ChangeNotifier {
  OfflineController({
    required this.api,
    required this.eventId,
    required this.deviceId,
    OfflineStore? store,
    ManifestVerifier? verifier,
    DateTime Function()? clock,
    String Function()? newScanId,
  }) : _store = store ?? OfflineStore(PrefsKeyValueStore()),
       _verifier = verifier ?? ManifestVerifier(),
       _clock = clock ?? DateTime.now,
       _newScanId = newScanId ?? randomScanId;

  final ApiService api;
  final String eventId;
  final String deviceId;
  final OfflineStore _store;
  final ManifestVerifier _verifier;
  final DateTime Function() _clock;
  final String Function() _newScanId;

  OfflineManifest? _manifest;
  OfflineValidator? _validator;
  bool _offline = false;
  int _queued = 0;
  bool _busy = false;
  ManifestRejection? _lastRejection;

  /// Admitted on this phone. One set for the life of the controller, shared
  /// with each validator, so that a new list loaded mid-scan forgets nothing.
  final Set<String> _admitted = <String>{};

  /// Admitted on this phone and not yet known to the server.
  final Set<String> _pending = <String>{};

  bool isPending(String ticketId) => _pending.contains(ticketId);

  /// Whether the list in hand is past the point where it may admit.
  bool get isListStale => _manifest?.isStaleHard(_clock()) ?? false;

  /// A random UUID (version 4).
  static String randomScanId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  bool get isOffline => _offline;
  bool get isReady => _manifest != null;
  bool get isBusy => _busy;
  int get queuedCount => _queued;
  DateTime? get manifestGeneratedAt => _manifest?.generatedAt;
  int get manifestTicketCount => _manifest?.ticketCount ?? 0;

  /// Whether the manifest currently in hand was verified (kadenz#1823).
  bool get isManifestVerified => _manifest?.isSigned ?? false;

  /// Why the last manifest was refused, if one was. Cleared on the next
  /// successful sync or restore.
  ManifestRejection? get lastRejection => _lastRejection;

  /// Restore a previously synced manifest + queue (e.g. on screen open).
  ///
  /// The stored document goes through the same verification a freshly fetched
  /// one does. A manifest that was edited in local storage after it was synced
  /// is refused here, which is the point: storage is not a trust boundary.
  Future<void> restore() async {
    // Loaded first: queued scans must stay visible and reconcilable even when
    // the stored manifest is missing or refused.
    await _loadQueueState();
    final raw = await _store.loadRawManifest(eventId);
    if (raw == null) {
      notifyListeners();
      return;
    }

    final verification = await _verify(raw);
    if (!verification.accepted) {
      // Refuse to load it. With no validator, offline validation returns
      // `no_manifest` and admits nobody — the safe direction.
      _manifest = null;
      _validator = null;
      _lastRejection = verification.rejection;
      notifyListeners();
      return;
    }

    _lastRejection = null;
    await _install(verification.manifest!);
    notifyListeners();
  }

  Future<void> _loadQueueState() async {
    final queue = await _store.loadQueue(eventId);
    _queued = queue.length;
    _pending
      ..clear()
      ..addAll(queue.map((s) => s.ticketId));
  }

  Future<void> _install(OfflineManifest manifest) async {
    _admitted.addAll(await _store.admittedTicketIds(eventId));
    _manifest = manifest;
    _validator = OfflineValidator(
      manifest,
      alreadyScanned: _admitted,
      clock: _clock,
    );
  }

  /// Signature policy plus the event binding: a signature proves the server
  /// produced the document, not that it belongs to this door.
  Future<ManifestVerification> _verify(String raw) async {
    final verification = await _verifier.verify(
      raw,
      hasSeenSignedManifest: await _store.hasSeenSignedManifest(),
    );
    if (verification.accepted && verification.manifest!.eventId != eventId) {
      return const ManifestVerification.rejected(ManifestRejection.wrongEvent);
    }
    return verification;
  }

  /// "Offline-Modus vorbereiten" — pull, verify and persist the manifest.
  ///
  /// **Last-known-good is preferred over nothing** (ADR-0055 §E). A manifest
  /// that does not verify is neither stored nor installed, and — critically —
  /// does not evict the one already in hand. A door that was prepared stays
  /// prepared until its manifest legitimately expires; the operator is told the
  /// sync was refused via [ManifestRejectedException].
  ///
  /// The alternative, clearing on rejection, would hand anyone who can put one
  /// bad response in front of the device the ability to shut the door
  /// immediately. That is a worse primitive than the stale-manifest residual it
  /// would close.
  Future<void> prepareOffline() async {
    _setBusy(true);
    try {
      final raw = await api.manifestDocument(eventId);
      final verification = await _verify(raw);

      if (!verification.accepted) {
        _lastRejection = verification.rejection;
        // Thrown before anything is written or replaced: whatever manifest and
        // validator were in hand are still in hand.
        throw ManifestRejectedException(verification.rejection!);
      }

      // Close the ratchet before storing, so a crash between the two leaves the
      // device stricter rather than more permissive.
      if (verification.verified) await _store.markSignedManifestSeen();

      await _store.saveRawManifest(eventId, raw);
      _lastRejection = null;
      await _install(verification.manifest!);
      await _loadQueueState();
    } finally {
      _setBusy(false);
    }
  }

  void enterOfflineMode() {
    _offline = true;
    notifyListeners();
  }

  void exitOfflineMode() {
    _offline = false;
    notifyListeners();
  }

  /// When this phone let each ticket in.
  Future<Map<String, DateTime>> admissionTimes() => _store.admittedAt(eventId);

  /// Records an admission the server made, so that the list refuses it later.
  Future<void> recordAdmission(String ticketId, DateTime at) async {
    _admitted.add(ticketId);
    await _store.markAdmitted(eventId, ticketId, at);
  }

  /// Validate a scan offline and queue it on acceptance.
  ///
  /// [attemptedAt] is the server time of an earlier online check of this code
  /// that got no answer. The result's ticket carries `checked_in_at` when this
  /// phone knows when the ticket went in.
  Future<ValidationResult> validateOffline(
    String qrToken, {
    DateTime? attemptedAt,
  }) async {
    final validator = _validator;
    if (validator == null) {
      return ValidationResult(
        ok: false,
        status: 'no_manifest',
        message: 'no_manifest',
      );
    }
    final outcome = validator.validate(qrToken);
    final ticketId = outcome.acceptedTicketId;
    if (ticketId != null) {
      _pending.add(ticketId);
      _queued += 1;
      await _store.enqueue(
        eventId,
        QueuedScan(
          ticketId: ticketId,
          scannedAt: _clock(),
          deviceId: deviceId,
          scanId: _newScanId(),
          attemptedAt: attemptedAt,
        ),
      );
      notifyListeners();
      return outcome.result;
    }

    final known = outcome.result.ticketId;
    if (outcome.result.status != 'already_used' || known == null) {
      return outcome.result;
    }
    final at = (await _store.admittedAt(eventId))[known];
    return ValidationResult(
      ok: false,
      status: outcome.result.status,
      message: outcome.result.message,
      ticket: {'id': known, 'checked_in_at': ?at?.toIso8601String()},
    );
  }

  /// Push the queue to the server. On success the scans that were sent leave
  /// the queue and the conflict list is returned for review. Scans taken while
  /// the request was in flight stay queued for the next run.
  Future<ReconcileResult> reconcile() async {
    _setBusy(true);
    try {
      final queue = await _store.loadQueue(eventId);
      final result = await api.reconcile(eventId, queue);
      _queued = await _store.removeFromQueue(eventId, queue);
      await _loadQueueState();
      _offline = false;
      return _withoutOwnAttempts(queue, result);
    } finally {
      _setBusy(false);
    }
  }

  /// A check that got no answer may still have admitted the ticket on the
  /// server. The list then admitted the same guest, and reconcile reports a
  /// conflict that is no second person. Those count as accepted.
  ReconcileResult _withoutOwnAttempts(
    List<QueuedScan> sent,
    ReconcileResult result,
  ) {
    final attempts = {
      for (final scan in sent) scan.ticketId: ?scan.attemptedAt,
    };
    final others = result.conflicts.where((c) {
      final attempt = attempts[c.ticketId];
      final at = c.alreadyCheckedInAt;
      return !(c.reason == 'already_used' &&
          attempt != null &&
          at != null &&
          at.isAfter(attempt.subtract(ownAttemptBefore)) &&
          at.isBefore(attempt.add(ownAttemptAfter)));
    }).toList();
    return ReconcileResult(
      acceptedCount:
          result.acceptedCount + result.conflicts.length - others.length,
      conflicts: others,
    );
  }

  /// How far the server's check-in time may lie around an unanswered attempt
  /// for the admission to count as that attempt's.
  static const Duration ownAttemptBefore = Duration(seconds: 5);
  static const Duration ownAttemptAfter = Duration(seconds: 40);

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// A list that arrives after the door was left has nobody to tell.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
