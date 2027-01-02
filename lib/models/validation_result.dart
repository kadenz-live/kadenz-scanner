import 'door_search.dart';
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
    this.pass,
    this.direction,
    this.repeat = false,
    this.lastInAt,
    this.lastOutAt,
    this.reentryBefore,
    this.reentryChangedAt,
    this.reason,
    this.chipId,
  });

  /// Why, where the status alone does not say it: `chip_unknown`.
  final String? reason;

  /// The chip that stands for this ticket, where there is one.
  final String? chipId;

  /// What a scan of a pass says about it; then there is no [ticket].
  final Map<String, dynamic>? pass;

  /// The way the server took the scan for. A server that says none has not
  /// understood the question.
  final String? direction;

  /// The same phone read this code a moment ago: nothing new happened.
  final bool repeat;

  final DateTime? lastInAt;
  final DateTime? lastOutAt;

  /// The way back the host had chosen before, once it has changed.
  final String? reentryBefore;
  final DateTime? reentryChangedAt;

  /// The same answer about [ticket].
  ValidationResult withTicket(Map<String, dynamic> ticket) => ValidationResult(
    ok: ok,
    status: status,
    message: message,
    ticket: ticket,
    pass: pass,
    direction: direction,
    repeat: repeat,
    lastInAt: lastInAt,
    lastOutAt: lastOutAt,
    reentryBefore: reentryBefore,
    reentryChangedAt: reentryChangedAt,
    reason: reason,
    chipId: chipId,
  );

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
      pass: j['pass'] is Map<String, dynamic>
          ? j['pass'] as Map<String, dynamic>
          : null,
      direction: _string(j['direction']),
      repeat: j['repeat'] == true,
      lastInAt: _time(j['last_in_at']),
      lastOutAt: _time(j['last_out_at']),
      reentryBefore: _string(j['reentry_before']),
      reentryChangedAt: _time(j['reentry_changed_at']),
      reason: _string(j['reason']) ?? _errorType(j),
      // Beside the ticket or in it.
      chipId:
          chipIdOf(j) ??
          chipIdOf(ticket is Map<String, dynamic> ? ticket : null),
    );
  }

  String? get passNameId => _string(pass?['event_name_id']);
  String? get passKind => _string(pass?['kind']);
  String? get passName => _string(pass?['name']);
  String? get passAct => _string(pass?['act']);
  String? get passOutlet => _string(pass?['outlet']);
  int get passNumber => switch (pass?['number']) {
    final int n => n,
    _ => 0,
  };
  List<String> get passAreas => switch (pass?['areas']) {
    final List<Object?> areas => areas.whereType<String>().toList(),
    _ => const [],
  };
  DateTime? get passValidFrom => _time(pass?['valid_from']);
  DateTime? get passValidUntil => _time(pass?['valid_until']);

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

  /// Whose guest this is.
  String? get guestOf => _string(ticket?['guest_of']);

  DateTime? get checkedInAt => _time(ticket?['checked_in_at']);
  DateTime? get eventStartsAt => _time(_map('event')?['starts_at']);

  Map<String, dynamic>? _map(String key) {
    final value = ticket?[key];
    return value is Map<String, dynamic> ? value : null;
  }

  static String? _errorType(Map<String, dynamic> j) => switch (j['error']) {
    {'type': final String type} => type,
    _ => null,
  };

  static String? _string(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
