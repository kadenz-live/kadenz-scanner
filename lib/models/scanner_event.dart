import 'door_way.dart';

class ScannerEvent {
  final String id;
  final String title;
  final DateTime startsAt;
  final String? venue;
  final int ticketsTotal;
  final int ticketsUsed;

  /// Whether the server takes a way out at all.
  final bool exits;
  final Reentry reentry;

  /// What the host had chosen before, and when that changed.
  final Reentry? reentryBefore;
  final DateTime? reentryChangedAt;

  /// Whether this account may read the names at the door, and so search for
  /// them.
  final bool names;

  ScannerEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.ticketsTotal,
    required this.ticketsUsed,
    this.venue,
    this.exits = false,
    this.reentry = Reentry.scan,
    this.reentryBefore,
    this.reentryChangedAt,
    this.names = false,
  });

  factory ScannerEvent.fromJson(Map<String, dynamic> j) => ScannerEvent(
    id: j['id'] as String,
    title: j['title'] as String,
    startsAt: DateTime.parse(j['starts_at'] as String),
    venue: j['venue'] as String?,
    ticketsTotal: j['tickets_total'] as int? ?? 0,
    ticketsUsed: j['tickets_used'] as int? ?? 0,
    exits: j['exits'] == true,
    reentry: Reentry.fromWire(j['reentry']) ?? Reentry.scan,
    reentryBefore: Reentry.fromWire(j['reentry_before']),
    reentryChangedAt: switch (j['reentry_changed_at']) {
      final String value => DateTime.tryParse(value),
      _ => null,
    },
    names: j['names'] == true,
  );

  /// What the phone keeps for a start without a network.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'starts_at': startsAt.toIso8601String(),
    'venue': venue,
    'tickets_total': ticketsTotal,
    'tickets_used': ticketsUsed,
    'exits': exits,
    'reentry': reentry.name,
    'reentry_before': reentryBefore?.name,
    'reentry_changed_at': reentryChangedAt?.toIso8601String(),
    'names': names,
  };
}
