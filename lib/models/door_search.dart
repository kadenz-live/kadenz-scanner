import 'door_way.dart';

/// The id in a ticket's `chip: {id}`, or null.
String? chipIdOf(Map<String, dynamic>? ticket) => switch (ticket?['chip']) {
  {'id': final String id} when id.isNotEmpty => id,
  _ => null,
};

/// The answer of `door_codes/search`: a few bookings, never a list of who
/// booked.
class DoorSearchResult {
  const DoorSearchResult({
    required this.bookings,
    this.guests = const [],
    this.passes = const [],
    this.more = false,
  });

  final List<DoorBooking> bookings;

  /// Invited guests who have no ticket yet.
  final List<DoorGuest> guests;

  /// Names with a pass.
  final List<DoorPassName> passes;

  bool get isEmpty => bookings.isEmpty && guests.isEmpty && passes.isEmpty;

  /// There are further matches; type more of the name.
  final bool more;

  factory DoorSearchResult.fromJson(Map<String, dynamic> j) => DoorSearchResult(
    bookings: ((j['bookings'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorBooking.fromJson)
        .toList(),
    guests: ((j['guests'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorGuest.fromJson)
        .toList(),
    passes: ((j['passes'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorPassName.fromJson)
        .toList(),
    more: j['more'] == true,
  );
}

class DoorBooking {
  const DoorBooking({
    required this.id,
    required this.name,
    required this.tickets,
    this.guestOf,
    this.companion = false,
  });

  final String id;
  final String name;
  final List<DoorTicket> tickets;

  /// Whose guest; null for a free place.
  final String? guestOf;

  /// Comes with the invited person, under that person's name.
  final bool companion;

  bool get isGuest => guestOf != null || companion;

  factory DoorBooking.fromJson(Map<String, dynamic> j) => DoorBooking(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? '',
    tickets: ((j['tickets'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorTicket.fromJson)
        .toList(),
    guestOf: j['guest_of'] as String?,
    companion: j['companion'] == true,
  );
}

class DoorTicket {
  const DoorTicket({
    required this.id,
    required this.number,
    required this.admitted,
    this.standing,
    this.chipId,
  });

  final String id;
  final int number;
  final bool admitted;

  /// Sent as `where`. Null from a server that does not say it.
  final Inside? standing;

  /// The chip that stands for this ticket, where there is one.
  final String? chipId;

  factory DoorTicket.fromJson(Map<String, dynamic> j) => DoorTicket(
    id: j['id'] as String,
    number: (j['number'] as int?) ?? 0,
    admitted: j['admitted'] == true,
    standing: Inside.fromWire(j['where']),
    chipId: chipIdOf(j),
  );
}

/// An invitation nobody has made a ticket from yet.
class DoorGuest {
  const DoorGuest({
    required this.id,
    required this.name,
    required this.openNumbers,
    this.guestOf,
  });

  final String id;
  final String name;
  final String? guestOf;

  /// 0 is the invited person, 1 and up come with them.
  final List<int> openNumbers;

  factory DoorGuest.fromJson(Map<String, dynamic> j) => DoorGuest(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? '',
    guestOf: j['guest_of'] as String?,
    openNumbers: ((j['open_numbers'] as List?) ?? const [])
        .whereType<int>()
        .toList(),
  );
}

/// A name on the list for the door that has passes.
class DoorPassName {
  const DoorPassName({
    required this.eventNameId,
    required this.name,
    required this.kind,
    required this.passes,
    this.act,
  });

  final String eventNameId;
  final String name;
  final String kind;
  final String? act;
  final List<DoorPass> passes;

  factory DoorPassName.fromJson(Map<String, dynamic> j) => DoorPassName(
    eventNameId: j['event_name_id'] as String,
    name: (j['name'] as String?) ?? '',
    kind: (j['kind'] as String?) ?? '',
    act: j['act'] as String?,
    passes: ((j['passes'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorPass.fromJson)
        .toList(),
  );
}

class DoorPass {
  const DoorPass({required this.id, required this.number});

  final String id;

  /// 0 is the named person, 1 and up come with them.
  final int number;

  factory DoorPass.fromJson(Map<String, dynamic> j) =>
      DoorPass(id: j['id'] as String, number: (j['number'] as int?) ?? 0);
}
