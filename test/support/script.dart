// A scriptable server for tests of the API layer and the state machine.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kadenz_scanner/models/offline_manifest.dart';

typedef Answer = FutureOr<http.Response> Function(Map<String, dynamic> body);

class Script {
  Script(this.clock);

  final DateTime Function() clock;

  /// False: every request fails as without a network.
  bool network = true;

  /// False: a server that does not know the two ways and says none back.
  bool echoesWay = true;

  /// `METHOD path` of every request that reached the server, path below
  /// `/api/v1/`.
  final List<String> calls = [];
  final List<Map<String, dynamic>> bodies = [];
  final List<http.BaseRequest> requests = [];

  Answer onCheck = (_) => throw StateError('check not expected');
  Answer? onEvents;
  Answer? onManifest;
  Answer? onReconcile;
  Answer? onSearch;
  Answer? onLetIn;
  Answer? onTieChip;
  Answer? onEndChip;

  int used = 137;

  /// Digest entries of the list for no network: payload to (id, status).
  Map<String, (String, String)> listed = {
    'good': ('t-good', 'active'),
    'gone-in': ('t-used', 'used'),
    'dead': ('t-void', 'void'),
    'odd': ('t-odd', 'exited'),
  };
  Duration listValidFor = const Duration(days: 2);

  /// More of the list: of the whole, and of one entry by its payload.
  Map<String, Object?> listExtra = {};
  Map<String, Map<String, Object?>> entryExtra = {};

  late final http.Client client = MockClient((request) async {
    if (!network) throw http.ClientException('no network', request.url);
    final path = request.url.path.replaceFirst('/api/v1/', '');
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    calls.add('${request.method} $path');
    bodies.add(body);
    requests.add(request);

    if (path.endsWith('scanner/events')) {
      return await (onEvents ?? _events)(body);
    }
    if (path.endsWith('/manifest')) {
      return await (onManifest ?? _manifest)(body);
    }
    if (path.endsWith('/reconcile')) return await (onReconcile ?? accept)(body);
    if (path.endsWith('/door_codes/search')) return await onSearch!(body);
    if (path.contains('/door_codes/')) return await onLetIn!(body);
    if (path.endsWith('/chips')) return await onTieChip!(body);
    if (path.contains('/chips/')) return await onEndChip!(body);
    final answer = await onCheck(body);
    return echoesWay ? _echo(answer, body['direction']) : answer;
  });

  /// The way as sent, unless the answer of the test already says one.
  http.Response _echo(http.Response answer, Object? direction) {
    if (direction == null || answer.body.isEmpty) return answer;
    final Object? said;
    try {
      said = jsonDecode(answer.body);
    } on FormatException {
      return answer;
    }
    if (said is! Map<String, dynamic> ||
        !said.containsKey('status') ||
        said.containsKey('direction')) {
      return answer;
    }
    return http.Response.bytes(
      utf8.encode(jsonEncode({...said, 'direction': direction})),
      answer.statusCode,
      headers: answer.headers,
    );
  }

  /// How often [part] was requested.
  int count(String part) => calls.where((c) => c.contains(part)).length;

  http.Response json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'date': HttpDate.format(clock().toUtc())},
  );

  http.Response admit([Map<String, Object?> ticket = const {}]) => json({
    'ok': true,
    'status': 'ok',
    'message': 'OK',
    'ticket': {
      'id': 't-good',
      'holder_name': 'Jule Brandt',
      'number': 2,
      ...ticket,
    },
  });

  http.Response refuse(
    String status, {
    Map<String, Object?>? ticket,
    int code = 422,
  }) => json({
    'ok': false,
    'status': status,
    'message': 'says $status',
    'ticket': ?ticket,
  }, code);

  http.Response accept(Map<String, dynamic> body) => json({
    'accepted_count': (body['scans'] as List).length,
    'conflicts': <Object>[],
    'duplicates': <Object>[],
  });

  http.Response _events(Map<String, dynamic> _) => json({
    'events': [
      {
        'id': 'e1',
        'title': 'Pflasterkrawall',
        'starts_at': '2027-01-16T19:00:00Z',
        'venue': 'Zeche Nord',
        'tickets_total': 240,
        'tickets_used': used,
      },
    ],
  });

  http.Response _manifest(Map<String, dynamic> _) {
    final now = clock().toUtc();
    return json({
      'event_id': 'e1',
      'event_title': 'Pflasterkrawall',
      'generated_at': now.toIso8601String(),
      'valid_until': now.add(listValidFor).toIso8601String(),
      'tickets': [
        for (final entry in listed.entries)
          {
            'id': entry.value.$1,
            'digest': OfflineManifest.digestOf(entry.key),
            'status': entry.value.$2,
            ...?entryExtra[entry.key],
          },
      ],
      ...listExtra,
    });
  }
}

/// An answer that never comes.
Future<http.Response> never(Map<String, dynamic> _) =>
    Completer<http.Response>().future;
