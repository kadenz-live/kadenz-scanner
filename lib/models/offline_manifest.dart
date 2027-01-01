import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'door_way.dart';

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// A single ticket entry in an offline manifest: the ticket id, a SHA-256
/// digest of its signed QR token, and a collapsed status.
class ManifestEntry {
  const ManifestEntry({
    required this.id,
    required this.digest,
    required this.status,
    this.codeDigest,
    this.state,
    this.mayReturn,
    this.lastInAt,
    this.lastOutAt,
    this.goneOutAt,
    this.chip,
  });

  final String id;
  final String digest;
  final String status; // active | used | void

  /// Of the chip that stands for this ticket: [OfflineManifest.digestOf] of
  /// what [OfflineManifest.chipDigestOf] makes of its number. Null where there
  /// is none.
  final String? chip;

  /// Of the typed `TIX-` code, as [OfflineManifest.codeDigestOf] makes it. Null
  /// from an older server.
  final String? codeDigest;

  /// `before`, `inside` or `out`. Only free tickets have it, and only they can
  /// go out.
  final String? state;
  final bool? mayReturn;

  /// Only for who may read the names at the door.
  final DateTime? lastInAt;
  final DateTime? lastOutAt;

  /// Set where a way out, not the morning, put the holder outside.
  final DateTime? goneOutAt;

  factory ManifestEntry.fromJson(Map<String, dynamic> j) => ManifestEntry(
    id: j['id'] as String,
    digest: j['digest'] as String,
    status: j['status'] as String,
    codeDigest: j['code_digest'] as String?,
    state: j['state'] as String?,
    mayReturn: j['may_return'] as bool?,
    lastInAt: _time(j['last_in_at']),
    lastOutAt: _time(j['last_out_at']),
    goneOutAt: _time(j['gone_out_at']),
    // A chip this build cannot read must not cost the door its list.
    chip: switch (j['chip']) {
      final String digest when digest.isNotEmpty => digest,
      _ => null,
    },
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'digest': digest,
    'status': status,
    'code_digest': ?codeDigest,
    'state': ?state,
    'may_return': ?mayReturn,
    'last_in_at': ?lastInAt?.toIso8601String(),
    'last_out_at': ?lastOutAt?.toIso8601String(),
    'gone_out_at': ?goneOutAt?.toIso8601String(),
    'chip': ?chip,
  };
}

/// A pass in the list: what it is good for and when, never whose it is.
class PassEntry {
  const PassEntry({
    required this.id,
    required this.digest,
    required this.codeDigest,
    required this.kind,
    required this.areas,
    required this.status,
    required this.eventNameId,
    this.version = 1,
    this.validFrom,
    this.validUntil,
  });

  final String id;

  /// SHA-256 of the whole token.
  final String digest;

  /// SHA-256 of the typed code, see [OfflineManifest.codeDigestOf]. Empty where
  /// the list carries none: then only the camera finds the pass.
  final String codeDigest;
  final int version;
  final String kind;

  /// Where it is good beside the door: `backstage`, `pit`.
  final List<String> areas;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final String status; // active | void
  final String eventNameId;

  factory PassEntry.fromJson(Map<String, dynamic> j) => PassEntry(
    id: j['id'] as String,
    digest: j['digest'] as String,
    codeDigest: (j['code_digest'] as String?) ?? '',
    version: (j['version'] as int?) ?? 1,
    kind: (j['kind'] as String?) ?? '',
    areas: ((j['areas'] as List?) ?? const []).whereType<String>().toList(),
    validFrom: _time(j['valid_from']),
    validUntil: _time(j['valid_until']),
    status: j['status'] as String,
    eventNameId: j['event_name_id'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'digest': digest,
    'code_digest': codeDigest,
    'version': version,
    'kind': kind,
    'areas': areas,
    'valid_from': ?validFrom?.toIso8601String(),
    'valid_until': ?validUntil?.toIso8601String(),
    'status': status,
    'event_name_id': eventNameId,
  };
}

/// How much authority a manifest carries (kadenz#1823, ADR-0055 §C).
///
/// Lives on the model rather than next to the verifier so that a manifest can
/// never be held without its provenance travelling with it.
enum ManifestTrust {
  /// The whole document was verified against a pinned Ed25519 public key: the
  /// admissible set, every entry status, and `valid_until` are server
  /// assertions rather than local state.
  signed,

  /// Not verified — either the API does not sign yet, or it signs with a key
  /// this build does not hold. Accepted only until this device has verified a
  /// signed manifest at least once; see `ManifestVerifier`.
  unsigned,
}

/// The offline-validation manifest for one event.
///
/// The HMAC signing secret never reaches the device. Validation works by
/// hashing the scanned QR token (SHA-256) and matching it against the
/// precomputed [ManifestEntry.digest] — a forged token cannot produce a
/// matching digest without the server-side secret.
///
/// ## The QR token is opaque to this app — keep it that way (kadenz#1827)
///
/// The server signs QR tokens from a **keyring**: each token names the key
/// that signed it (an optional `k` claim inside the signed payload, absent for
/// key 1), so the signing secret can be rotated without invalidating tickets
/// already sitting in wallets. See kadenz ADR-0055.
///
/// The client survives that because nothing it decides rests on what is inside
/// a token: online it forwards the scanned string verbatim to `/validate`, offline it
/// hashes the whole string with [digestOf]. Adding a claim changes the token's
/// bytes, and therefore its digest — which the server recomputes from the same
/// bytes, so the two still agree.
///
/// The one claim read is `t` ([namesPass]), to look a pass up among passes and
/// a ticket among tickets; a token that cannot be read is looked up in both.
///
/// That is a contract, not a coincidence. Do **not** teach this app to read
/// `eid`/`tid`/`v`/`k` out of a token — not for a display label, not to pre-filter a scan, not as an
/// optimisation. Doing so re-couples the client to the payload format and
/// turns a server-side key rotation into a door outage that only shows up at
/// the gate. Ticket identity comes from [ManifestEntry.id] offline and from
/// the server response online.
class OfflineManifest {
  const OfflineManifest({
    required this.eventId,
    required this.eventTitle,
    required this.generatedAt,
    required this.entries,
    this.validUntil,
    this.eventState,
    this.manifestVersion,
    this.trust = ManifestTrust.unsigned,
    this.passes = const [],
    this.exits = false,
    this.reentry,
    this.reentryBefore,
    this.reentryChangedAt,
    this.dayBorder,
    this.chipKey,
  });

  final List<PassEntry> passes;

  /// Turns the number of a chip into the digest the list knows it by. Null
  /// where the event has no chips. It makes no ticket and no code.
  final List<int>? chipKey;

  /// Whether a typed ticket code can be looked up; an older server sends no
  /// digests of them.
  bool get listsTicketCodes => entries.any((e) => e.codeDigest != null);

  /// How to judge the way back without a network.
  final bool exits;
  final Reentry? reentry;
  final Reentry? reentryBefore;
  final DateTime? reentryChangedAt;

  /// The next morning between two days of the event, at which all count as out.
  final DateTime? dayBorder;

  final String eventId;
  final String eventTitle;
  final DateTime generatedAt;
  final List<ManifestEntry> entries;

  /// Server-side event state: `open | cancelled | cutoff_reached`. Carried so
  /// it is available to the offline decision; not yet gated on (kadenz#1823
  /// follow-up). Cancelled and cutoff manifests already ship an empty
  /// allow-list, so they admit nobody regardless.
  final String? eventState;

  /// Monotonic counter bumped by every cascade write-path on the server. Used
  /// as a freshness oracle on the next online poll; carried, not yet gated on.
  final int? manifestVersion;

  /// Whether this document was verified (kadenz#1823, ADR-0055).
  ///
  /// Defaults to [ManifestTrust.unsigned] so anything constructed by hand — a
  /// test, a legacy record replayed out of storage — is never silently treated
  /// as verified. Trust has to be earned by going through `ManifestVerifier`.
  final ManifestTrust trust;

  bool get isSigned => trust == ManifestTrust.signed;

  /// Server-side offline-validity deadline (kadenz#1778).
  ///
  /// When present it is **authoritative in both directions** for the hard
  /// staleness gate — see [isStaleHard]:
  ///
  ///  * server says expired  → stale, even if the manifest is younger than
  ///    [hardStaleThreshold]. Refusing fails safe: worst case the operator is
  ///    forced online; admitting from an expired manifest could let a
  ///    revoked/refunded ticket through, which is unrecoverable at the door.
  ///    **An expired manifest must NEVER admit.**
  ///  * server says still valid → not stale, even past [hardStaleThreshold].
  ///    That is the point of moving the policy server-side: the server knows
  ///    event timing (e.g. multi-day events) and can extend or shorten the
  ///    window without an app release.
  ///
  /// `null` when the server predates the field — [isStaleHard] then falls
  /// back to the [hardStaleThreshold] constant (backward compatible across
  /// one release cycle).
  final DateTime? validUntil;

  /// Soft threshold: past this age the operator sees a prominent
  /// stale-manifest warning but scans still go through. Re-sync recommended.
  static const Duration softStaleThreshold = Duration(hours: 2);

  /// Hard threshold: past this age offline validation refuses to admit any
  /// ticket. A manifest this old may not reflect revoke/refund events since
  /// the last sync, so we force the operator back online rather than risk
  /// admitting a ticket that was revoked after the manifest was generated.
  ///
  /// Fallback only (kadenz#1778): applied to [generatedAt] when the server
  /// did not ship a [validUntil]. When [validUntil] is present it is
  /// authoritative and this constant is ignored — see [isStaleHard].
  static const Duration hardStaleThreshold = Duration(hours: 12);

  /// Index by digest for O(1) lookup during scanning.
  Map<String, ManifestEntry> get byDigest => {
    for (final e in entries) e.digest: e,
  };

  int get ticketCount => entries.length;

  /// Age of this manifest relative to [now] (defaults to wall-clock).
  Duration ageAt([DateTime? now]) =>
      (now ?? DateTime.now()).toUtc().difference(generatedAt.toUtc());

  /// Past the soft threshold: warn the operator, still admit.
  bool isStaleSoft([DateTime? now]) => ageAt(now) >= softStaleThreshold;

  /// Hard staleness gate: refuse offline admits, force online.
  ///
  /// Authority order (kadenz#1778, see [validUntil]): a server-provided
  /// `valid_until` wins over the [hardStaleThreshold] constant in both
  /// directions. The deadline itself counts as expired (`now >= validUntil`)
  /// — at the expiry instant the manifest must already refuse, matching the
  /// server's `valid_until <= now` semantics. An expired manifest must
  /// NEVER admit.
  bool isStaleHard([DateTime? now]) {
    final deadline = validUntil;
    final reference = (now ?? DateTime.now()).toUtc();
    if (deadline != null) {
      return !reference.isBefore(deadline.toUtc());
    }
    return ageAt(now) >= hardStaleThreshold;
  }

  /// SHA-256 of the **entire** scanned token, byte for byte.
  ///
  /// The whole string is the input — prefix, separator, signature and any
  /// future claim. Hashing a substring (say, only the payload half) would
  /// break the moment the server changed anything the digest is supposed to
  /// cover, and would drop the signature out of the hashed material.
  static String digestOf(String qrToken) =>
      sha256.convert(utf8.encode(qrToken)).toString();

  /// Digest of a typed code: upper case, without blanks, with its prefix.
  static String codeDigestOf(String code) =>
      digestOf(code.replaceAll(RegExp(r'\s'), '').toUpperCase());

  /// Digest of a chip's number [uid], 14 upper-case hex characters: what a
  /// waiting scan carries to show that the chip was there. The list holds only
  /// the digest of it. Null where the event has no chips.
  String? chipDigestOf(String uid) {
    final key = chipKey;
    return key == null
        ? null
        : Hmac(sha256, key).convert(ascii.encode(uid)).toString();
  }

  static List<int>? _key(Object? value) {
    if (value is! String || value.isEmpty) return null;
    try {
      return base64.decode(value);
    } on FormatException {
      return null;
    }
  }

  /// What a signed token says it names: true for a pass, false for a ticket,
  /// null where the token cannot be read. Used only to pick the list to look
  /// in; what counts stays the digest of the whole token.
  static bool? namesPass(String qrToken) {
    try {
      final head = qrToken.substring(0, qrToken.indexOf('.'));
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(head))),
      );
      return claims is Map ? claims['t'] == 'p' : null;
    } catch (_) {
      return null;
    }
  }

  /// [trust] is required from the caller rather than inferred from the JSON,
  /// because the presence of a `signature` key proves nothing on its own — only
  /// `ManifestVerifier` knows whether it checked out.
  factory OfflineManifest.fromJson(
    Map<String, dynamic> j, {
    ManifestTrust trust = ManifestTrust.unsigned,
  }) {
    // Absent on pre-#1778 servers → null → hardStaleThreshold fallback.
    final rawValidUntil = j['valid_until'] as String?;
    return OfflineManifest(
      eventId: j['event_id'] as String,
      eventTitle: (j['event_title'] as String?) ?? '',
      generatedAt: DateTime.parse(j['generated_at'] as String),
      entries: ((j['tickets'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(ManifestEntry.fromJson)
          .toList(),
      validUntil: rawValidUntil == null ? null : DateTime.parse(rawValidUntil),
      eventState: j['event_state'] as String?,
      manifestVersion: j['manifest_version'] as int?,
      trust: trust,
      passes: ((j['passes'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(PassEntry.fromJson)
          .toList(),
      exits: j['exits'] == true,
      reentry: Reentry.fromWire(j['reentry']),
      reentryBefore: Reentry.fromWire(j['reentry_before']),
      reentryChangedAt: _time(j['reentry_changed_at']),
      dayBorder: _time(j['day_border']),
      chipKey: _key(j['chip_key']),
    );
  }

  Map<String, dynamic> toJson() {
    // valid_until MUST round-trip through the offline store: dropping it on
    // persist would silently demote a server-expired manifest to the 12h
    // fallback after an app relaunch — the unsafe direction.
    final deadline = validUntil;
    final chips = chipKey;
    return {
      'event_id': eventId,
      'event_title': eventTitle,
      'generated_at': generatedAt.toIso8601String(),
      if (deadline != null) 'valid_until': deadline.toIso8601String(),
      if (eventState != null) 'event_state': eventState,
      if (manifestVersion != null) 'manifest_version': manifestVersion,
      'tickets': entries.map((e) => e.toJson()).toList(),
      'passes': passes.map((e) => e.toJson()).toList(),
      'exits': exits,
      'reentry': ?reentry?.name,
      'reentry_before': ?reentryBefore?.name,
      'reentry_changed_at': ?reentryChangedAt?.toIso8601String(),
      'day_border': ?dayBorder?.toIso8601String(),
      if (chips != null) 'chip_key': base64.encode(chips),
    };
  }
}
