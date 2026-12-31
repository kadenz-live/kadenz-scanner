/// The answer of `door_codes/search`: a few bookings, never a list of who
/// booked.
class DoorSearchResult {
  const DoorSearchResult({required this.bookings, this.more = false});

  final List<DoorBooking> bookings;

  /// There are further matches; type more of the name.
  final bool more;

  factory DoorSearchResult.fromJson(Map<String, dynamic> j) => DoorSearchResult(
    bookings: ((j['bookings'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorBooking.fromJson)
        .toList(),
    more: j['more'] == true,
  );
}

class DoorBooking {
  const DoorBooking({
    required this.id,
    required this.name,
    required this.tickets,
  });

  final String id;
  final String name;
  final List<DoorTicket> tickets;

  factory DoorBooking.fromJson(Map<String, dynamic> j) => DoorBooking(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? '',
    tickets: ((j['tickets'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(DoorTicket.fromJson)
        .toList(),
  );
}

class DoorTicket {
  const DoorTicket({
    required this.id,
    required this.number,
    required this.admitted,
  });

  final String id;
  final int number;
  final bool admitted;

  factory DoorTicket.fromJson(Map<String, dynamic> j) => DoorTicket(
    id: j['id'] as String,
    number: (j['number'] as int?) ?? 0,
    admitted: j['admitted'] == true,
  );
}
