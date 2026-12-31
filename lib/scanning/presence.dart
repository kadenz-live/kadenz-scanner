/// Where the holder of a ticket is, as far as a phone without a network can
/// tell: from the list, and from what this phone did itself.
library;

import '../models/door_way.dart';
import '../models/offline_manifest.dart';

export '../models/door_way.dart' show Inside;

/// The last thing this phone saw happen to a ticket.
class LocalPresence {
  const LocalPresence({
    required this.out,
    required this.at,
    this.everOut = false,
  });

  final bool out;

  /// In server time.
  final DateTime at;

  /// Somebody was scanned out with it at some point.
  final bool everOut;

  Map<String, dynamic> toJson() => {
    'out': out,
    'at': at.toUtc().toIso8601String(),
    if (everOut) 'ever_out': true,
  };

  factory LocalPresence.fromJson(Map<String, dynamic> j) => LocalPresence(
    out: j['out'] == true,
    at: DateTime.parse(j['at'] as String),
    everOut: j['ever_out'] == true,
  );
}

class Standing {
  const Standing(
    this.state, {
    required this.mayReturn,
    this.lastIn,
    this.lastOut,
    this.goneOut,
  });

  final Inside state;
  final bool mayReturn;
  final DateTime? lastIn;
  final DateTime? lastOut;

  /// Set where a way out, not the morning, put the holder outside.
  final DateTime? goneOut;
}

/// [pending]: the server does not know yet what this phone did.
/// [admittedHere]: this phone has let the ticket in before.
Standing standingOf(
  ManifestEntry entry,
  OfflineManifest list, {
  required DateTime now,
  LocalPresence? local,
  bool pending = false,
  bool admittedHere = false,
}) {
  var state = switch (entry.state) {
    'inside' => Inside.inside,
    'out' => Inside.out,
    'before' => Inside.before,
    _ => entry.status == 'used' ? Inside.inside : Inside.before,
  };
  var lastIn = entry.lastInAt;
  var lastOut = entry.lastOutAt;
  var goneOut = entry.goneOutAt;
  var asOf = list.generatedAt;
  var listedReturn = entry.mayReturn;

  // What this phone did counts until a list made later has seen it.
  if (local != null && (pending || local.at.isAfter(list.generatedAt))) {
    asOf = local.at;
    listedReturn = null;
    if (local.out) {
      state = Inside.out;
      lastOut = goneOut = local.at;
    } else {
      state = Inside.inside;
      lastIn = local.at;
      goneOut = null;
    }
  } else if (state == Inside.before && admittedHere) {
    state = Inside.inside;
    listedReturn = null;
  }

  // Six in the morning between two days: all count as out, which is no going
  // out.
  final border = list.dayBorder;
  if (border != null && !now.isBefore(border) && asOf.isBefore(border)) {
    if (state == Inside.inside) state = Inside.out;
    goneOut = null;
    listedReturn = null;
  }

  return Standing(
    state,
    mayReturn:
        listedReturn ?? _mayReturn(list, state, goneOut),
    lastIn: lastIn,
    lastOut: lastOut,
    goneOut: goneOut,
  );
}

/// Under "nobody comes back in", whoever went out before the host chose it was
/// promised the way back.
bool _mayReturn(OfflineManifest list, Inside state, DateTime? goneOut) {
  if (state == Inside.before || list.reentry != Reentry.none) return true;
  if (state == Inside.inside) return false;
  final changed = list.reentryChangedAt;
  return goneOut == null || (changed != null && goneOut.isBefore(changed));
}
