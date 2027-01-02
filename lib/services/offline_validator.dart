import '../models/door_way.dart';
import '../models/offline_manifest.dart';
import '../models/validation_result.dart';
import '../scanning/presence.dart';

/// Outcome of an offline scan: the result to show the operator, and what has to
/// be kept for later.
class OfflineScanOutcome {
  const OfflineScanOutcome({
    required this.result,
    this.acceptedTicketId,
    this.queuedTicketId,
    this.arrivedNameId,
    this.staleWarning = false,
    this.forceOnline = false,
  });

  final ValidationResult result;

  /// Non-null only when somebody is let in.
  final String? acceptedTicketId;

  /// Non-null when the scan has to reach the server: every way in that was
  /// accepted, and every way out.
  final String? queuedTicketId;

  /// The name behind a pass that was let through.
  final String? arrivedNameId;

  /// True when the manifest is past the soft threshold: the scan still counts
  /// but the operator should be prompted to re-sync soon.
  final bool staleWarning;

  /// True when the scan was refused because the manifest is past the hard
  /// staleness threshold — the operator must go back online to validate.
  final bool forceOnline;

  bool get accepted => acceptedTicketId != null;
}

/// Pure-Dart offline validation against a pre-synced manifest.
///
/// No network, no signing secret: the scanned QR token is hashed (SHA-256)
/// and matched against the manifest digest. Tickets already scanned in this
/// offline session are rejected locally to prevent same-device double entry.
///
/// Staleness gate: a manifest cannot observe revoke/refund events that happen
/// after it was generated. Once [OfflineManifest.isStaleHard] trips — the
/// server-side [OfflineManifest.validUntil] when present (authoritative,
/// kadenz#1778), the [OfflineManifest.hardStaleThreshold] constant otherwise —
/// this validator refuses to admit any ticket and signals [OfflineScanOutcome.forceOnline]
/// so the operator revalidates against the live server. Past the softer
/// [OfflineManifest.softStaleThreshold] scans still go through but each carries
/// a [OfflineScanOutcome.staleWarning].
class OfflineValidator {
  OfflineValidator(
    this.manifest, {
    Set<String>? alreadyScanned,
    Map<String, LocalPresence>? presence,
    Set<String>? pending,
    DateTime Function()? clock,
  }) : _alreadyScanned = alreadyScanned ?? <String>{},
       _presence = presence ?? <String, LocalPresence>{},
       _pending = pending ?? <String>{},
       _byDigest = manifest.byDigest,
       _byChip = {for (final e in manifest.entries) ?e.chip: e},
       _passes = {for (final p in manifest.passes) p.digest: p},
       _clock = clock ?? DateTime.now;

  final OfflineManifest manifest;
  final Map<String, ManifestEntry> _byDigest;
  final Map<String, ManifestEntry> _byChip;
  final Map<String, PassEntry> _passes;
  final Set<String> _alreadyScanned;
  final Map<String, LocalPresence> _presence;
  final Set<String> _pending;
  final DateTime Function() _clock;

  /// Out for less than this at the entrance: "let in anyway" is asked for.
  static const Duration justLeft = Duration(minutes: 2);

  Set<String> get alreadyScanned => Set.unmodifiable(_alreadyScanned);

  OfflineScanOutcome validate(
    String qrToken, {
    Direction way = Direction.enter,
    Place place = Place.door,
    bool confirm = false,
  }) {
    final now = _clock();
    if (manifest.isStaleHard(now)) return _stale();

    final digest = OfflineManifest.digestOf(qrToken);
    final namesPass = OfflineManifest.namesPass(qrToken);
    // A pass is looked up only among passes, a ticket only among tickets.
    final pass = namesPass == false ? null : _passes[digest];
    if (pass != null) return _pass(pass, place, now);

    final entry = namesPass == true ? null : _byDigest[digest];
    if (entry == null) return _reject('not_found');
    return _ticket(entry, way, place, confirm, now);
  }

  OfflineScanOutcome _ticket(
    ManifestEntry entry,
    Direction way,
    Place place,
    bool confirm,
    DateTime now,
  ) {
    // Allow-list: only `active` and `used` are read. A status a newer server
    // may introduce is refused too, without saying anything about the ticket.
    if (entry.status == 'void') return _reject('void');
    if (entry.status != 'active' && entry.status != 'used') {
      return _reject('unreadable');
    }
    if (!const [null, 'before', 'inside', 'out'].contains(entry.state)) {
      return _reject('unreadable');
    }
    // Tickets are for the door alone.
    if (place != Place.door) return _reject('pass_only');

    final standing = standingOf(
      entry,
      manifest,
      now: now,
      local: _presence[entry.id],
      pending: _pending.contains(entry.id),
      admittedHere: _alreadyScanned.contains(entry.id),
    );
    final free = entry.state != null;
    final everOut = _presence[entry.id]?.everOut ?? false;
    // Never before the list: this is what happened after it.
    final at = now.isAfter(manifest.generatedAt)
        ? now
        : manifest.generatedAt.add(const Duration(milliseconds: 1));

    ValidationResult result(String status, {bool ok = false}) =>
        ValidationResult(
          ok: ok,
          status: status,
          message: status,
          ticket: {'id': entry.id, if (free) 'source': 'free_place'},
          lastInAt: standing.lastIn,
          lastOutAt: standing.lastOut,
        );

    if (way == Direction.leave) {
      if (!free || (manifest.reentry ?? Reentry.scan) != Reentry.scan) {
        return OfflineScanOutcome(result: result('no_exit'));
      }
      // Each exit scan is kept: the server works out the state from all of
      // them, also for somebody who seems not to be in.
      switch (standing.state) {
        case Inside.inside:
          _presence[entry.id] = LocalPresence(out: true, at: at, everOut: true);
          return OfflineScanOutcome(
            result: result('went_out', ok: true),
            queuedTicketId: entry.id,
          );
        case Inside.out:
          return OfflineScanOutcome(
            result: result('already_out'),
            queuedTicketId: entry.id,
          );
        case Inside.before:
          return OfflineScanOutcome(
            result: result('not_in_yet'),
            queuedTicketId: entry.id,
          );
      }
    }

    OfflineScanOutcome admit(String status) {
      _alreadyScanned.add(entry.id);
      _presence[entry.id] = LocalPresence(out: false, at: at, everOut: everOut);
      return OfflineScanOutcome(
        result: result(status, ok: true),
        acceptedTicketId: entry.id,
        queuedTicketId: entry.id,
        staleWarning: manifest.isStaleSoft(now),
      );
    }

    switch (standing.state) {
      case Inside.before:
        return admit('ok');
      case Inside.inside:
        return OfflineScanOutcome(result: result('already_used'));
      case Inside.out:
        if (!standing.mayReturn) {
          return OfflineScanOutcome(result: result('no_reentry'));
        }
        final gone = standing.goneOut;
        if (!confirm && gone != null && gone.isAfter(now.subtract(justLeft))) {
          return OfflineScanOutcome(result: result('just_left'));
        }
        return admit('returned');
    }
  }

  /// A typed code, found by its digest: `TIX-…`, `PASS-…`, or the twelve
  /// characters alone, which are read as a ticket's first and then as a pass's.
  ///
  /// `needs_network` where only the server can answer: a code that may be a
  /// ticket's on a list without ticket codes.
  OfflineScanOutcome validateCode(
    String code, {
    Direction way = Direction.enter,
    Place place = Place.door,
    bool confirm = false,
  }) {
    final now = _clock();
    if (manifest.isStaleHard(now)) return _stale();
    final bare = !code.contains('-');
    if (bare || code.startsWith('TIX-')) {
      final digest = OfflineManifest.codeDigestOf(bare ? 'TIX-$code' : code);
      for (final entry in manifest.entries) {
        if (entry.codeDigest == digest) {
          return _ticket(entry, way, place, confirm, now);
        }
      }
    }
    if (bare || code.startsWith('PASS-')) {
      final digest = OfflineManifest.codeDigestOf(bare ? 'PASS-$code' : code);
      for (final pass in manifest.passes) {
        if (pass.codeDigest == digest) return _pass(pass, place, now);
      }
    }
    final maybeTicket = !code.startsWith('PASS-') && !manifest.listsTicketCodes;
    return _reject(maybeTicket ? 'needs_network' : 'not_found');
  }

  /// The ticket behind a scan, without judging it. Null for a pass and for what
  /// the list does not know.
  ManifestEntry? entryOf(
    String value, {
    bool typed = false,
    bool chip = false,
  }) {
    if (chip) {
      final digest = manifest.chipDigestOf(value);
      return digest == null ? null : _byChip[OfflineManifest.digestOf(digest)];
    }
    if (!typed) return _byDigest[OfflineManifest.digestOf(value)];
    final code = value.contains('-') ? value : 'TIX-$value';
    final digest = OfflineManifest.codeDigestOf(code);
    for (final entry in manifest.entries) {
      if (entry.codeDigest == digest) return entry;
    }
    return null;
  }

  /// A chip, by its number [uid]. Only tickets have one.
  OfflineScanOutcome validateChip(
    String uid, {
    Direction way = Direction.enter,
    Place place = Place.door,
    bool confirm = false,
  }) {
    final now = _clock();
    if (manifest.isStaleHard(now)) return _stale();
    final entry = entryOf(uid, chip: true);
    if (entry == null) return _reject('not_found');
    return _ticket(entry, way, place, confirm, now);
  }

  OfflineScanOutcome _pass(PassEntry pass, Place place, DateTime now) {
    final from = pass.validFrom;
    final until = pass.validUntil;
    final status = pass.status != 'active'
        ? 'pass_ended'
        : from != null && now.isBefore(from)
        ? 'pass_not_yet'
        : until != null && now.isAfter(until)
        ? 'pass_over'
        : place != Place.door && !pass.areas.contains(place.name)
        ? 'front_only'
        : 'pass_ok';
    return OfflineScanOutcome(
      result: ValidationResult(
        ok: status == 'pass_ok',
        status: status,
        message: status,
        pass: {
          'event_name_id': pass.eventNameId,
          'kind': pass.kind,
          'areas': pass.areas,
          'valid_from': ?from?.toIso8601String(),
          'valid_until': ?until?.toIso8601String(),
        },
      ),
      arrivedNameId: status == 'pass_ok' ? pass.eventNameId : null,
    );
  }

  OfflineScanOutcome _stale() => OfflineScanOutcome(
    result: ValidationResult(
      ok: false,
      status: 'manifest_stale',
      message: 'manifest_stale',
    ),
    forceOnline: true,
  );

  OfflineScanOutcome _reject(String status) => OfflineScanOutcome(
    result: ValidationResult(ok: false, status: status, message: status),
  );
}
