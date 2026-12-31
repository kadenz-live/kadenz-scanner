import 'scan_status.dart';

/// The answer to one check: from the server, or from the list on this phone.
///
/// `ticket` is read defensively. A field of an unexpected type counts as
/// absent; it must never stop the door.
class ValidationResult {
  final bool ok;
  final String status;
  final String message;
  final Map<String, dynamic>? ticket;

  ValidationResult({
    required this.ok,
    required this.status,
    required this.message,
    this.ticket,
  });

  factory ValidationResult.fromJson(Map<String, dynamic> j) {
    final status = j['status'];
    final message = j['message'];
    final ticket = j['ticket'];
    return ValidationResult(
      ok: j['ok'] == true,
      // Without a status the app knows nothing; it is not "unknown ticket".
      status: status is String ? status : '',
      message: message is String ? message : '',
      ticket: ticket is Map<String, dynamic> ? ticket : null,
    );
  }

  ScanStatus get scanStatus => ScanStatus.fromWire(status);

  String? get ticketId => _string(ticket?['id']);
  String get holderName => _string(ticket?['holder_name']) ?? '';
  String get code => _string(ticket?['code']) ?? '';
  String get ticketTypeName => _string(_map('ticket_type')?['name']) ?? '';
  String get eventTitle => _string(_map('event')?['title']) ?? '';

  /// Position within a booking; free places carry it.
  int? get number {
    final value = ticket?['number'];
    return value is int ? value : null;
  }

  /// `free_place`, `sold` or `free`.
  String? get source => _string(ticket?['source']);

  /// Whose guest this is. Optional: the server does not send it yet.
  String? get guestOf => _string(ticket?['guest_of']);

  DateTime? get checkedInAt => _time(ticket?['checked_in_at']);
  DateTime? get eventStartsAt => _time(_map('event')?['starts_at']);

  Map<String, dynamic>? _map(String key) {
    final value = ticket?[key];
    return value is Map<String, dynamic> ? value : null;
  }

  static String? _string(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
