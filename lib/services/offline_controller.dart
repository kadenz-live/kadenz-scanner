import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/door_way.dart';
import '../models/offline_manifest.dart';
import '../models/queued_scan.dart';
import '../models/reconcile_result.dart';
import '../models/validation_result.dart';
import '../scanning/presence.dart';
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

  /// Scanned on this phone and not yet known to the server.
  final Set<String> _pending = <String>{};

  /// Of those, the ways in.
  final Set<String> _pendingIn = <String>{};

  /// What this phone last saw happen to each ticket. Shared like [_admitted].
  final Map<String, LocalPresence> _presence = <String, LocalPresence>{};

  int _firstQueued = 0;
  ({int out, bool any})? _outside;

  /// The latest server time seen: a clock set back does not go behind it.
  DateTime? _latest;

  bool _withdrawn = false;

  bool isPending(String ticketId) => _pendingIn.contains(ticketId);

  /// Whether this phone has let the ticket in, or knows that it is in.
  bool hasAdmitted(String ticketId) =>
      _admitted.contains(ticketId) || _pendingIn.contains(ticketId);

  /// A random id for one scan.
  String newScanId() => _newScanId();

  /// How far the phone may seem to be before the list was made.
  static const Duration clockSlack = Duration(minutes: 5);

  DateTime _serverClock() => _clock().add(api.serverOffset);

  /// The time as the server counts it, never earlier than already seen.
  DateTime now() {
    final time = _serverClock();
    final latest = _latest;
    return latest != null && latest.isAfter(time) ? latest : time;
  }

  Future<Direction> takeWay() async =>
      Direction.fromWire(await _store.takeWay(eventId));

  Future<void> saveWay(Direction way) => _store.saveWay(eventId, way.wire);

  /// Null until somebody said where this phone stands.
  Future<Place?> storedPlace() async {
    final value = await _store.place(eventId);
    return value == null ? null : Place.fromWire(value);
  }

  Future<void> savePlace(Place place) => _store.savePlace(eventId, place.name);

  /// Keeps the difference to the server and the time reached.
  Future<void> noteTime() async {
    final time = _latest = now();
    // The morning may have passed.
    _outside = null;
    if (api.hasServerTime) await _store.saveServerOffset(api.serverOffset);
    await _store.saveLatestTime(time);
  }

  /// A list made later than "now" means the phone's clock cannot be trusted.
  bool _isOutdated(OfflineManifest manifest) =>
      _serverClock().isBefore(manifest.generatedAt.subtract(clockSlack)) ||
      manifest.isStaleHard(now());

  /// Whether the list in hand is past the point where it may admit.
  bool get isListStale {
    final manifest = _manifest;
    return manifest != null && _isOutdated(manifest);
  }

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

  /// Waiting scans that let somebody in for the first time.
  int get queuedFirstEntries => _firstQueued;

  /// How the list says the way back works.
  Reentry? get reentry => _manifest?.reentry;
  Reentry? get reentryBefore => _manifest?.reentryBefore;
  DateTime? get reentryChangedAt => _manifest?.reentryChangedAt;
  bool get listSaysExits => _manifest?.exits ?? false;
  bool get hasPasses => _manifest?.passes.isNotEmpty ?? false;

  /// Whether the list knows chips: it has their key only where some count.
  bool get hasChips => _manifest?.chipKey != null;

  /// Whether the list has a chip for the ticket.
  bool hasChip(String ticketId) =>
      _manifest?.entries.any((e) => e.id == ticketId && e.chip != null) ??
      false;

  /// The ticket behind a scan, as far as the list knows it. Nothing is judged
  /// or counted.
  String? ticketIdOf(String value, {bool typed = false, bool chip = false}) =>
      _validator?.entryOf(value, typed: typed, chip: chip)?.id;

  /// Whether some typed codes can be checked without a network.
  bool get typesCodes => hasPasses || (_manifest?.listsTicketCodes ?? false);

  /// How many are outside now, as far as this phone knows, and whether anybody
  /// was ever scanned out. No count for fire safety.
  ({int out, bool any}) get outside => _outside ??= _countOutside();

  ({int out, bool any}) _countOutside() {
    final manifest = _manifest;
    final listed = <String>{};
    var out = 0;
    var any = _presence.values.any((p) => p.everOut);
    if (manifest != null) {
      final at = now();
      for (final entry in manifest.entries) {
        listed.add(entry.id);
        if (entry.state == null) continue;
        any = any || entry.state == 'out' || entry.lastOutAt != null;
        final standing = standingOf(
          entry,
          manifest,
          now: at,
          local: _presence[entry.id],
          pending: _pending.contains(entry.id),
          admittedHere: _admitted.contains(entry.id),
        );
        if (standing.state == Inside.out) out++;
      }
    }
    for (final entry in _presence.entries) {
      if (entry.value.out && !listed.contains(entry.key)) out++;
    }
    return (out: out, any: any);
  }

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
    final offset = await _store.serverOffset();
    if (offset != null) api.assumeServerOffset(offset);
    _latest = await _store.latestTime();
    await noteTime();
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
    final own = await _own(queue);
    final arrivals = await _ownArrivals();
    _queued = own.length + arrivals.length;
    _firstQueued = own
        .where((s) => s.firstEntry && s.direction != Direction.leave.wire)
        .length;
    _pending
      ..clear()
      ..addAll(queue.map((s) => s.ticketId));
    _pendingIn
      ..clear()
      ..addAll([
        for (final s in queue)
          if (s.direction != Direction.leave.wire) s.ticketId,
      ]);
    _admitted.addAll(await _store.admittedTicketIds(eventId));
    for (final e in (await _store.presence(eventId)).entries) {
      final held = _presence[e.key];
      if (held == null || held.at.isBefore(e.value.at)) {
        _presence[e.key] = e.value;
      }
    }
    _outside = null;
  }

  Future<List<PassArrival>> _ownArrivals() async {
    final account = await api.accountId();
    return [
      for (final a in await _store.loadArrivals(eventId))
        if (a.accountId == null || a.accountId == account) a,
    ];
  }

  /// The scans of the signed-in account. Scans without an account were queued
  /// before accounts were noted.
  Future<List<QueuedScan>> _own(List<QueuedScan> queue) async {
    final account = await api.accountId();
    return [
      for (final scan in queue)
        if (scan.accountId == null || scan.accountId == account) scan,
    ];
  }

  /// The right to this door is gone: the list goes. Waiting scans stay.
  Future<void> withdraw() async {
    _withdrawn = true;
    _manifest = null;
    _validator = null;
    await _store.dropList(eventId);
    notifyListeners();
  }

  Future<void> _install(OfflineManifest manifest) async {
    _admitted.addAll(await _store.admittedTicketIds(eventId));
    _manifest = manifest;
    _validator = OfflineValidator(
      manifest,
      alreadyScanned: _admitted,
      presence: _presence,
      pending: _pending,
      clock: now,
    );
    _outside = null;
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
      final account = await api.accountId();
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

      // Signed out or withdrawn while the list was on its way.
      if (_withdrawn || await api.accountId() != account) return;

      await _store.saveRawManifest(eventId, raw);
      // A fresh answer of the server settles what time it is.
      if (api.hasServerTime) _latest = _serverClock();
      await noteTime();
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
  /// [at] is null where the time is not known.
  Future<void> recordAdmission(String ticketId, DateTime? at) async {
    _admitted.add(ticketId);
    await _store.markAdmitted(eventId, ticketId, at);
    final justNow =
        at == null || !at.isBefore(now().subtract(const Duration(seconds: 1)));
    await _keepPresence(ticketId, out: false, at: justNow ? _sinceList() : at);
  }

  /// The server says the holder is inside: the list does not let anybody in on
  /// this ticket until it knows better.
  Future<void> recordInside(String ticketId) =>
      _keepPresence(ticketId, out: false, at: _sinceList());

  /// This phone scanned the holder out.
  Future<void> recordExit(String ticketId) =>
      _keepPresence(ticketId, out: true, at: _sinceList());

  /// Now, and never before the list was made: what happens here happens after
  /// it, also where the clocks differ by a moment.
  DateTime _sinceList() {
    final time = now();
    final made = _manifest?.generatedAt;
    return made == null || time.isAfter(made)
        ? time
        : made.add(const Duration(milliseconds: 1));
  }

  Future<void> _keepPresence(
    String ticketId, {
    required bool out,
    required DateTime at,
  }) async {
    final value = LocalPresence(
      out: out,
      at: at,
      everOut: out || (_presence[ticketId]?.everOut ?? false),
    );
    _presence[ticketId] = value;
    _outside = null;
    await _store.savePresence(eventId, ticketId, value);
    notifyListeners();
  }

  /// Validate a scan offline and queue it where the server has to learn of it.
  ///
  /// [scanId] is that of an earlier online check of this code that got no
  /// answer: the server then knows the two as one. [typed] is a `PASS-…` code.
  /// With [chip], [qrToken] is the number of a chip; what is kept and sent is
  /// its digest. The result's ticket carries `checked_in_at` when this phone
  /// knows when the ticket went in.
  Future<ValidationResult> validateOffline(
    String qrToken, {
    String? scanId,
    Direction way = Direction.enter,
    Place place = Place.door,
    bool confirm = false,
    bool typed = false,
    bool chip = false,
  }) async {
    final validator = _validator;
    if (validator == null) {
      return ValidationResult(
        ok: false,
        status: 'no_manifest',
        message: 'no_manifest',
      );
    }
    await noteTime();
    if (_isOutdated(validator.manifest)) {
      return ValidationResult(
        ok: false,
        status: 'manifest_stale',
        message: 'manifest_stale',
      );
    }
    final outcome = chip
        ? validator.validateChip(
            qrToken,
            way: way,
            place: place,
            confirm: confirm,
          )
        : typed
        ? validator.validateCode(
            qrToken,
            way: way,
            place: place,
            confirm: confirm,
          )
        : validator.validate(qrToken, way: way, place: place, confirm: confirm);
    final arrived = outcome.arrivedNameId;
    if (arrived != null) await _noteArrival(arrived);

    final ticketId = outcome.queuedTicketId;
    if (ticketId != null) {
      final first = outcome.result.status == 'ok';
      _pending.add(ticketId);
      if (way == Direction.enter) _pendingIn.add(ticketId);
      _queued += 1;
      if (first) _firstQueued += 1;
      _outside = null;
      final account = await api.accountId();
      final phone = _clock();
      var offset = now().difference(phone);
      var scannedAt = phone;
      // The server does not take a difference of more than a day.
      if (offset.abs() > const Duration(days: 1)) {
        scannedAt = now();
        offset = Duration.zero;
      }
      await _store.enqueue(
        eventId,
        QueuedScan(
          accountId: account,
          ticketId: ticketId,
          scannedAt: scannedAt,
          clockOffset: offset,
          deviceId: deviceId,
          scanId: scanId ?? _newScanId(),
          direction: way.wire,
          confirm: confirm,
          listLoadedAt: validator.manifest.generatedAt,
          token: typed || chip ? null : qrToken,
          code: typed ? qrToken : null,
          chipDigest: chip ? validator.manifest.chipDigestOf(qrToken) : null,
          firstEntry: first,
        ),
        admits: outcome.accepted,
      );
      final seen = _presence[ticketId];
      if (seen != null && outcome.result.ok) {
        await _store.savePresence(eventId, ticketId, seen);
      }
      notifyListeners();
    }

    final result = outcome.result;
    final known = result.ticketId;
    if (result.status != 'already_used' || known == null) return result;
    final at = (await _store.admittedAt(eventId))[known];
    return ValidationResult(
      ok: false,
      status: result.status,
      message: result.message,
      ticket: {...?result.ticket, 'checked_in_at': ?at?.toIso8601String()},
      lastInAt: result.lastInAt,
    );
  }

  /// Once per name and day of the event: all that is kept about a pass.
  Future<void> _noteArrival(String eventNameId) async {
    final at = now();
    // A night counts to the evening before until six.
    final day = at.toLocal().subtract(const Duration(hours: 6));
    await _store.addArrival(
      eventId,
      PassArrival(
        eventNameId: eventNameId,
        scannedAt: at,
        accountId: await api.accountId(),
      ),
      '${day.year}-${day.month}-${day.day}',
    );
    await _loadQueueState();
    notifyListeners();
  }

  /// How many arrivals the server reads in one go.
  static const int _arrivalsAtOnce = 2000;

  /// Push the queue of the signed-in account to the server. On success the
  /// scans that were sent leave the queue and the conflict list is returned for
  /// review. Scans taken while the request was in flight stay queued for the
  /// next run.
  Future<ReconcileResult> reconcile() async {
    _setBusy(true);
    try {
      final queue = await _own(await _store.loadQueue(eventId));
      final arrivals = (await _ownArrivals()).take(_arrivalsAtOnce).toList();
      if (queue.isEmpty && arrivals.isEmpty) {
        await _loadQueueState();
        return const ReconcileResult(acceptedCount: 0, conflicts: []);
      }
      final result = await api.reconcile(eventId, queue, arrivals: arrivals);
      await _store.removeFromQueue(eventId, queue);
      await _store.removeArrivals(eventId, arrivals);
      await _loadQueueState();
      _offline = false;
      return result;
    } finally {
      _setBusy(false);
    }
  }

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
