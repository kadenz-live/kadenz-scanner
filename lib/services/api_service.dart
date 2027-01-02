import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/door_search.dart';
import '../models/door_way.dart';
import '../models/queued_scan.dart';
import '../models/reconcile_result.dart';
import '../models/scan_status.dart';
import '../models/scanner_event.dart';
import '../models/validation_result.dart';
import 'auth_service.dart';

/// Why a request brought no usable answer. None of these is ever a verdict on
/// a guest.
sealed class ApiException implements Exception {
  const ApiException();
}

/// The server could not be reached at all.
final class NoNetworkException extends ApiException {
  const NoNetworkException();
}

/// No answer in time, or an answer that says "not now" (5xx, 429).
final class ServerSilentException extends ApiException {
  const ServerSilentException([this.statusCode]);
  final int? statusCode;
}

/// The session has ended; sign in again.
final class SessionEndedException extends ApiException {
  const SessionEndedException();
}

/// This account may not do that here.
final class ForbiddenException extends ApiException {
  const ForbiddenException();
}

/// An answer this build cannot read, or a refusal of the request itself.
final class UnexpectedAnswerException extends ApiException {
  const UnexpectedAnswerException(this.statusCode, {this.code, this.chipId});
  final int statusCode;

  /// The chip the refusal is about, where the body names it.
  final String? chipId;

  /// `error.code` or `error.type` of the body, if it had one.
  final String? code;
}

class ApiTimeouts {
  const ApiTimeouts({
    this.check = const Duration(seconds: 4),
    this.request = const Duration(seconds: 8),
    this.manifest = const Duration(seconds: 15),
    this.reconcile = const Duration(seconds: 15),
  });

  /// A check or a search: somebody is waiting at the door.
  final Duration check;
  final Duration request;
  final Duration manifest;
  final Duration reconcile;
}

class ApiService {
  ApiService(
    this._auth, {
    http.Client? client,
    this.timeouts = const ApiTimeouts(),
  }) : _client = client ?? http.Client();

  final AuthService _auth;
  final http.Client _client;
  final ApiTimeouts timeouts;

  Duration? _serverOffset;
  Duration? _storedOffset;

  /// Server clock minus phone clock, from the last answer's `Date` header, or
  /// the one stored before a restart.
  Duration get serverOffset => _serverOffset ?? _storedOffset ?? Duration.zero;

  /// Whether an answer has told the server's time since the start.
  bool get hasServerTime => _serverOffset != null;

  /// The offset known before a restart; a fresh answer replaces it.
  void assumeServerOffset(Duration offset) => _storedOffset = offset;

  /// The signed-in account, null if nobody is or storage cannot be read.
  Future<String?> accountId() async {
    try {
      return (await _auth.currentUser())?.id;
    } catch (_) {
      return null;
    }
  }

  /// The phone's clock, injectable for tests.
  DateTime Function() clock = DateTime.now;

  Future<List<ScannerEvent>> events() async {
    final res = await _get('events', timeouts.request);
    _ensureOk(res);
    return _decode(
      res,
      (body) => (body['events'] as List)
          .cast<Map<String, dynamic>>()
          .map(ScannerEvent.fromJson)
          .toList(),
    );
  }

  Future<ValidationResult> validate({
    required String payload,
    String? eventId,
    Direction direction = Direction.enter,
    Place place = Place.door,
    String? scanId,
    String? deviceId,
    bool confirm = false,
  }) async {
    final res = await _post('tickets/validate', timeouts.check, {
      'payload': payload,
      'event_id': ?eventId,
      ..._way(direction, place, scanId, deviceId, confirm),
    });
    return _verdict(res);
  }

  /// A typed `TIX-…` or `PASS-…` code; the server resolves it and runs the same
  /// check as for a camera scan.
  Future<ValidationResult> validateByCode({
    required String eventId,
    required String code,
    Direction direction = Direction.enter,
    Place place = Place.door,
    String? scanId,
    String? deviceId,
    bool confirm = false,
  }) async {
    final res = await _post('events/$eventId/validate_code', timeouts.check, {
      'code': code,
      ..._way(direction, place, scanId, deviceId, confirm),
    });
    return _verdict(res);
  }

  /// A chip held to the phone, checked like the code of its ticket. An unknown
  /// one is refused with the reason `chip_unknown`.
  Future<ValidationResult> validateChip({
    required String uid,
    required String eventId,
    Direction direction = Direction.enter,
    Place place = Place.door,
    String? scanId,
    String? deviceId,
    bool confirm = false,
  }) async {
    final res = await _post('tickets/validate', timeouts.check, {
      'chip': uid,
      'event_id': eventId,
      ..._way(direction, place, scanId, deviceId, confirm),
    });
    return _verdict(res);
  }

  /// Ties the chip [uid] to a ticket that was let in, and returns the chip's
  /// id. Safe to repeat. [payload] or [code] show that the ticket was there:
  /// what its QR code held, or what was typed. Without either the server asks
  /// for the right to search by name.
  ///
  /// A refusal is an [UnexpectedAnswerException] with its code: `chip_not_fit`,
  /// `chip_taken`, `chip_ticket_out`, `chip_not_in`, `chip_ticket_not_shown`.
  Future<String> tieChip(
    String eventId,
    String doorCodeId,
    String uid, {
    String? payload,
    String? code,
  }) async {
    final res = await _post('events/$eventId/chips', timeouts.check, {
      'door_code_id': doorCodeId,
      'uid': uid,
      'payload': ?payload,
      'code': ?code,
    });
    _ensureOk(res);
    return _decode(res, (body) {
      final chip = body['chip'] as Map;
      if (chip['door_code_id'] != doorCodeId) {
        throw const FormatException('another ticket');
      }
      return chip['id'] as String;
    });
  }

  /// Safe to repeat: a chip that is not there any more (`chip_unknown`) stands
  /// for nobody either. Every other 404 is a failure.
  Future<void> endChip(String eventId, String chipId) async {
    final url = await _url('events/$eventId/chips/$chipId');
    final headers = await _headers();
    final res = await _send(
      () => _client.delete(url, headers: headers),
      timeouts.check,
    );
    if (res.statusCode == 204) return;
    if (res.statusCode == 404) {
      final error = _jsonObject(res)?['error'];
      if (error is Map && error['type'] == 'chip_unknown') return;
    }
    _ensureOk(res);
    // Only 204 says that it has ended.
    throw UnexpectedAnswerException(res.statusCode);
  }

  static Map<String, Object?> _way(
    Direction direction,
    Place place,
    String? scanId,
    String? deviceId,
    bool confirm,
  ) => {
    'direction': direction.wire,
    'place': place.name,
    'scan_id': ?scanId,
    'device_id': ?deviceId,
    if (confirm) 'confirm': true,
  };

  /// A part of a name (three letters or more) or a whole code.
  Future<DoorSearchResult> searchDoor(String eventId, String query) async {
    final res = await _post(
      'events/$eventId/door_codes/search',
      timeouts.check,
      {'q': query},
    );
    _ensureOk(res);
    return _decode(res, DoorSearchResult.fromJson);
  }

  /// Lets the holder of one free place in without a scan. Safe to repeat: the
  /// first time of entry stays.
  ///
  /// `alreadyIn` says that somebody was faster; `lastIn` is when the holder
  /// last went in, where the server says it.
  Future<({bool alreadyIn, DateTime? lastIn})> letIn(
    String eventId,
    String doorCodeId, {
    String? scanId,
    String? deviceId,
  }) async {
    final url = await _url('events/$eventId/door_codes/$doorCodeId');
    final headers = await _headers();
    final res = await _send(
      () => _client.put(
        url,
        headers: headers,
        body: jsonEncode({
          'admitted': true,
          'scan_id': ?scanId,
          'device_id': ?deviceId,
        }),
      ),
      timeouts.check,
    );
    _ensureOk(res);
    // Only an answer that says "admitted" lets anyone in.
    final answer = _decode(res, (body) {
      final ticket = body['ticket'] as Map;
      final time = body['last_in_at'];
      return (
        admitted: ticket['admitted'] == true,
        alreadyIn: body['already_in'] == true,
        lastIn: time is String ? DateTime.tryParse(time) : null,
      );
    });
    if (!answer.admitted && !answer.alreadyIn) {
      throw UnexpectedAnswerException(res.statusCode);
    }
    return (alreadyIn: answer.alreadyIn, lastIn: answer.lastIn);
  }

  /// Somebody found by name goes out, or back in: judged like a scan, so the
  /// answer and the refusals are those of one. A server without ways refuses a
  /// request that does not say `admitted`.
  Future<ValidationResult> scanByName(
    String eventId,
    String doorCodeId, {
    required Direction direction,
    String? scanId,
    String? deviceId,
    bool confirm = false,
  }) async {
    final url = await _url('events/$eventId/door_codes/$doorCodeId');
    final headers = await _headers();
    final res = await _send(
      () => _client.put(
        url,
        headers: headers,
        body: jsonEncode({
          'direction': direction.wire,
          'scan_id': ?scanId,
          'device_id': ?deviceId,
          if (confirm) 'confirm': true,
        }),
      ),
      timeouts.check,
    );
    final refusal = res.statusCode == 422 ? _jsonObject(res) : null;
    final error = refusal?['error'];
    final code = error is Map<String, dynamic> ? error['code'] : null;
    final status = code is String ? ScanStatus.fromWire(code) : null;
    // A closed door and unknown codes are said like any other failed call.
    if (status != null &&
        status != ScanStatus.unrecognised &&
        status != ScanStatus.doorClosed) {
      return ValidationResult.fromJson({
        ...refusal!,
        'ok': false,
        'status': code,
      });
    }
    _ensureOk(res);
    return _decode(res, (body) {
      // Only an answer with a status says anything about the person.
      if (body['status'] is! String) throw const FormatException('no status');
      return ValidationResult.fromJson(body);
    });
  }

  /// Issues the ticket of an invited guest and lets them in.
  Future<({String ticketId, bool alreadyIn, DateTime? lastIn})> admitGuest(
    String eventId,
    String invitationId,
    int number, {
    String? scanId,
  }) async {
    final res = await _post(
      'events/$eventId/guest_invitations/$invitationId/admit',
      timeouts.check,
      {'number': number, 'scan_id': ?scanId},
    );
    _ensureOk(res);
    final answer = _decode(res, (body) {
      final ticket = body['ticket'] as Map;
      final time = body['last_in_at'];
      return (
        ticketId: ticket['id'] as String,
        admitted: ticket['admitted'] == true,
        alreadyIn: body['already_in'] == true,
        lastIn: time is String ? DateTime.tryParse(time) : null,
      );
    });
    if (!answer.admitted && !answer.alreadyIn) {
      throw UnexpectedAnswerException(res.statusCode);
    }
    return (
      ticketId: answer.ticketId,
      alreadyIn: answer.alreadyIn,
      lastIn: answer.lastIn,
    );
  }

  /// A pass found by name, answered like a scanned one.
  Future<ValidationResult> admitPass(
    String eventId,
    String passId,
    Place place,
  ) async {
    final res = await _post('passes/admit', timeouts.check, {
      'event_id': eventId,
      'pass_id': passId,
      'place': place.name,
    });
    return _verdict(res);
  }

  /// Parse a validate/validate_code response into a [ValidationResult] that is
  /// safe for a door decision.
  ///
  /// An admit (`ok: true`) only ever comes from a 2xx answer with a well-formed
  /// JSON object. A 4xx that carries a `status` is the server's refusal (today
  /// 404 and 422): the status says why, and `ok` is forced to false. Everything
  /// else is `server_error`.
  @visibleForTesting
  static ValidationResult parseValidation(http.Response res) {
    final ok2xx = res.statusCode >= 200 && res.statusCode < 300;
    final refusal =
        res.statusCode >= 400 &&
        res.statusCode < 500 &&
        !const {401, 403, 429}.contains(res.statusCode);
    final decoded = ok2xx || refusal ? _jsonObject(res) : null;

    if (decoded == null || (refusal && decoded['status'] is! String)) {
      return ValidationResult(
        ok: false,
        status: 'server_error',
        message: 'HTTP ${res.statusCode}',
      );
    }
    final result = ValidationResult.fromJson(decoded);
    if (!refusal) return result;
    return ValidationResult(
      ok: false,
      status: result.status,
      message: result.message,
      ticket: result.ticket,
      pass: result.pass,
      direction: result.direction,
      repeat: result.repeat,
      lastInAt: result.lastInAt,
      lastOutAt: result.lastOutAt,
      reentryBefore: result.reentryBefore,
      reentryChangedAt: result.reentryChangedAt,
      reason: result.reason,
      chipId: result.chipId,
    );
  }

  /// Pre-sync the offline manifest for an event. The signing secret stays
  /// server-side: the manifest carries SHA-256 digests, not the secret.
  ///
  /// Returns the **undecoded wire document**: `ManifestVerifier` owns the
  /// decode, because the signature covers exactly these bytes.
  Future<String> manifestDocument(String eventId) async {
    final res = await _get('events/$eventId/manifest', timeouts.manifest);
    _ensureOk(res);
    // utf8-decode the raw bytes rather than trusting res.body: http's default
    // latin-1 fallback for a missing charset would corrupt a non-ASCII title.
    return utf8.decode(res.bodyBytes);
  }

  /// Push the offline scan queue back to the server for reconciliation.
  Future<ReconcileResult> reconcile(
    String eventId,
    List<QueuedScan> scans, {
    List<PassArrival> arrivals = const [],
  }) async {
    final res = await _post('events/$eventId/reconcile', timeouts.reconcile, {
      'scans': scans.map((s) => s.toWire()).toList(),
      if (arrivals.isNotEmpty)
        'passes_arrived': arrivals.map((a) => a.toWire()).toList(),
    });
    _ensureOk(res);
    return _decode(res, ReconcileResult.fromJson);
  }

  /// Marker so the API knows this is a native (non-browser) client.
  static const String _kClientHeaderName = 'X-Kadenz-Client';
  static const String _kClientHeaderValue = 'mobile-scanner/1.8.2';

  /// Binds the session to this phone, so it can be revoked. It grants nothing.
  static const String _kDeviceHeaderName = 'X-Device-Id';

  Future<Map<String, String>> _headers() async {
    final token = await _auth.token();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      _kClientHeaderName: _kClientHeaderValue,
      _kDeviceHeaderName: await _auth.deviceId(),
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Uri> _url(String path) async =>
      Uri.parse('${await _auth.baseUrl()}/api/v1/scanner/$path');

  Future<http.Response> _get(String path, Duration timeout) async {
    final url = await _url(path);
    final headers = await _headers();
    return _send(() => _client.get(url, headers: headers), timeout);
  }

  Future<http.Response> _post(
    String path,
    Duration timeout,
    Map<String, Object?> body,
  ) async {
    final url = await _url(path);
    final headers = await _headers();
    return _send(
      () => _client.post(url, headers: headers, body: jsonEncode(body)),
      timeout,
    );
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request,
    Duration timeout,
  ) async {
    final http.Response res;
    try {
      res = await request().timeout(timeout);
    } on TimeoutException {
      throw const ServerSilentException();
    } catch (_) {
      throw const NoNetworkException();
    }
    _noteServerTime(res);
    return res;
  }

  void _noteServerTime(http.Response res) {
    final date = res.headers['date'];
    if (date == null) return;
    try {
      _serverOffset = HttpDate.parse(date).difference(clock().toUtc());
    } on Exception {
      // Keep the last offset.
    }
  }

  ValidationResult _verdict(http.Response res) {
    _throwForTransport(res);
    final result = parseValidation(res);
    if (result.status == 'server_error') {
      throw UnexpectedAnswerException(res.statusCode);
    }
    return result;
  }

  void _throwForTransport(http.Response res) {
    switch (res.statusCode) {
      case 401:
        throw const SessionEndedException();
      case 403:
        throw const ForbiddenException();
      case 429:
      case >= 500:
        throw ServerSilentException(res.statusCode);
    }
  }

  void _ensureOk(http.Response res) {
    _throwForTransport(res);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final error = _jsonObject(res)?['error'];
      final code = error is Map<String, dynamic>
          ? error['code'] ?? error['type']
          : null;
      throw UnexpectedAnswerException(
        res.statusCode,
        code: code is String ? code : null,
        chipId: error is Map<String, dynamic> ? chipIdOf(error) : null,
      );
    }
  }

  T _decode<T>(http.Response res, T Function(Map<String, dynamic>) read) {
    final body = _jsonObject(res);
    if (body != null) {
      try {
        return read(body);
      } catch (_) {
        // Falls through: a shape this build does not know.
      }
    }
    throw UnexpectedAnswerException(res.statusCode);
  }

  static Map<String, dynamic>? _jsonObject(http.Response res) {
    try {
      // JSON is UTF-8. `res.body` would fall back to latin-1 without a charset
      // header and garble a guest's name.
      final decoded = jsonDecode(
        utf8.decode(res.bodyBytes, allowMalformed: true),
      );
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
