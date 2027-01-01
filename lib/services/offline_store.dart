import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/offline_manifest.dart';
import '../models/queued_scan.dart';
import '../scanning/presence.dart';
import 'auth_service.dart';

/// Minimal key-value abstraction so the offline store is unit-testable
/// without the SharedPreferences plugin (which needs a platform channel).
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<Set<String>> keys();
}

/// SharedPreferences-backed implementation (follows the app's existing
/// storage convention: secure_storage for credentials, prefs for app data).
class PrefsKeyValueStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String key, String value) async =>
      (await SharedPreferences.getInstance()).setString(key, value);

  @override
  Future<void> delete(String key) async =>
      (await SharedPreferences.getInstance()).remove(key);

  @override
  Future<Set<String>> keys() async =>
      (await SharedPreferences.getInstance()).getKeys();
}

/// For what would let somebody in: kept like the session, not like app data.
class SecureKeyValueStore implements KeyValueStore {
  static const _storage = AuthService.defaultStorage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<Set<String>> keys() async => (await _storage.readAll()).keys.toSet();
}

/// In-memory store for tests.
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> _data = {};
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
  @override
  Future<void> delete(String key) async => _data.remove(key);
  @override
  Future<Set<String>> keys() async => _data.keys.toSet();
}

/// Persists the synced manifest and the offline scan queue per event.
///
/// Storage is namespaced by event id so multiple events can be prepared and
/// reconciled independently.
class OfflineStore {
  OfflineStore(this._kv, {KeyValueStore? secrets})
    : _secrets =
          secrets ?? (_kv is PrefsKeyValueStore ? SecureKeyValueStore() : _kv);

  final KeyValueStore _kv;

  /// The scanned codes of waiting scans.
  final KeyValueStore _secrets;

  static const String _manifestPrefix = 'offline_manifest_';
  static const String _admittedAtPrefix = 'offline_admitted_at_';

  String _manifestKey(String eventId) => '$_manifestPrefix$eventId';
  String _queueKey(String eventId) => 'offline_queue_$eventId';
  String _admittedKey(String eventId) => 'offline_admitted_$eventId';
  String _admittedAtKey(String eventId) => '$_admittedAtPrefix$eventId';

  static const String _presencePrefix = 'offline_presence_';
  static const String _notedPrefix = 'offline_arrived_';
  String _presenceKey(String eventId) => '$_presencePrefix$eventId';
  String _arrivalsKey(String eventId) => 'offline_arrivals_$eventId';
  String _notedKey(String eventId) => '$_notedPrefix$eventId';
  String _tokenKey(String scanId) => 'offline_token_$scanId';
  String _codeKey(String scanId) => 'offline_code_$scanId';
  String _chipKey(String scanId) => 'offline_chip_$scanId';

  /// The way, kept for the event last worked only.
  static const String _wayKey = 'door_way';

  /// Where this phone stands, per event.
  static const String _placePrefix = 'door_place_';

  /// Events that have scans waiting to be sent.
  static const String _waitingEventsKey = 'offline_waiting_events';

  /// The last event list, so that the picker opens without a network.
  static const String _eventsKey = 'scanner_events';

  /// When each known event starts, so that its data can go once it is over.
  static const String _startsKey = 'offline_event_starts';

  /// Server clock minus phone clock, in milliseconds.
  static const String _offsetKey = 'server_offset_ms';

  /// The latest server time this phone has seen.
  static const String _latestTimeKey = 'clock_latest';

  /// Tail of the queue-mutation chain. Every mutation is a read-modify-write
  /// across awaits, so they run one at a time.
  Future<void> _tail = Future<void>.value();

  Future<T> _serialised<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Set once this device has ever verified a signed manifest (kadenz#1823).
  ///
  /// Deliberately **not** namespaced by event: it is a statement about the
  /// server this device talks to, not about one door. Namespacing it per event
  /// would reopen the downgrade window on every new event.
  static const String _signedSeenKey = 'manifest_signature_seen';

  /// Storage schema of a manifest record. Records without it are pre-#1823 and
  /// hold the parsed manifest directly.
  static const String _schemaKey = 'schema';
  static const int _schemaVersion = 2;

  /// Persist the manifest as the **exact bytes the server sent**.
  ///
  /// Not `manifest.toJson()`: re-serialising a parsed object would drop the
  /// signature envelope and every field this build does not know about, so the
  /// stored copy could never be verified again. Storing the wire document means
  /// load and fetch run the identical verification, which is the only way "the
  /// manifest on disk was not edited" can be a real claim rather than a
  /// re-assertion of whatever was parsed at sync time.
  Future<void> saveRawManifest(String eventId, String rawDocument) => _kv.write(
    _manifestKey(eventId),
    jsonEncode({_schemaKey: _schemaVersion, 'body': rawDocument}),
  );

  /// The stored wire document, or null when nothing is stored.
  ///
  /// A pre-#1823 record — written by an older build as a bare manifest object —
  /// is handed back as-is. It has no signature, so it lands on the unsigned
  /// branch of the verifier and is tolerated only while the ratchet is open.
  /// That is what stops an app upgrade from bricking a prepared door.
  Future<String?> loadRawManifest(String eventId) async {
    final raw = await _kv.read(_manifestKey(eventId));
    if (raw == null) return null;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return raw;
    }
    if (decoded is Map<String, dynamic> &&
        decoded[_schemaKey] == _schemaVersion) {
      final body = decoded['body'];
      return body is String ? body : null;
    }
    return raw;
  }

  /// The one-way ratchet (ADR-0055 §C). Once true, an unverifiable manifest is
  /// never accepted again on this device.
  Future<bool> hasSeenSignedManifest() async =>
      (await _kv.read(_signedSeenKey)) == 'true';

  Future<void> markSignedManifestSeen() => _kv.write(_signedSeenKey, 'true');

  /// The waiting scans with their codes, ready to be sent.
  Future<List<QueuedScan>> loadQueue(String eventId) async => [
    for (final scan in await _queue(eventId))
      scan.scanId == null
          ? scan
          : scan.withSecrets(
              token: await _secrets.read(_tokenKey(scan.scanId!)),
              code: await _secrets.read(_codeKey(scan.scanId!)),
              chipDigest: await _secrets.read(_chipKey(scan.scanId!)),
            ),
  ];

  Future<List<QueuedScan>> _queue(String eventId) async {
    final raw = await _kv.read(_queueKey(eventId));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(QueuedScan.fromJson)
        .toList();
  }

  /// [admits] is false for a scan that lets nobody in, such as a way out.
  Future<void> enqueue(String eventId, QueuedScan scan, {bool admits = true}) =>
      _serialised(() async {
        // Ledger first: a crash in between refuses a second entry rather than
        // forgetting that the first one happened.
        if (admits) {
          await _addToLedger(
            eventId,
            scan.ticketId,
            scan.scannedAt.add(scan.clockOffset),
          );
        }
        final token = scan.token;
        final scanId = scan.scanId;
        if (token != null && scanId != null) {
          await _secrets.write(_tokenKey(scanId), token);
        }
        final code = scan.code;
        if (code != null && scanId != null) {
          await _secrets.write(_codeKey(scanId), code);
        }
        final chip = scan.chipDigest;
        if (chip != null && scanId != null) {
          await _secrets.write(_chipKey(scanId), chip);
        }
        final queue = await _queue(eventId)
          ..add(scan);
        await _saveQueue(eventId, queue);
        await _setWaiting(eventId, true);
      });

  /// Writes an admission made online, so that the list on this phone refuses
  /// the ticket later.
  Future<void> markAdmitted(String eventId, String ticketId, DateTime? at) =>
      _serialised(() => _addToLedger(eventId, ticketId, at));

  Future<void> _addToLedger(
    String eventId,
    String ticketId,
    DateTime? at,
  ) async {
    final admitted = await admittedTicketIds(eventId)
      ..add(ticketId);
    await _kv.write(_admittedKey(eventId), jsonEncode(admitted.toList()));
    if (at == null) return;
    final times = await _times(eventId)
      ..putIfAbsent(ticketId, () => at.toUtc().toIso8601String());
    await _kv.write(_admittedAtKey(eventId), jsonEncode(times));
  }

  Future<Map<String, String>> _times(String eventId) async {
    final raw = await _kv.read(_admittedAtKey(eventId));
    return raw == null ? {} : (jsonDecode(raw) as Map).cast<String, String>();
  }

  /// When this phone let each ticket in.
  Future<Map<String, DateTime>> admittedAt(String eventId) async => {
    for (final entry in (await _times(eventId)).entries)
      entry.key: DateTime.parse(entry.value),
  };

  /// Drops [sent] from the queue and returns how many scans remain.
  Future<int> removeFromQueue(String eventId, List<QueuedScan> sent) =>
      _serialised(() async {
        String keyOf(QueuedScan s) => jsonEncode(s.toJson());
        final sentKeys = sent.map(keyOf).toSet();
        final remaining = (await _queue(
          eventId,
        )).where((s) => !sentKeys.contains(keyOf(s))).toList();
        if (remaining.isEmpty) {
          await _kv.delete(_queueKey(eventId));
          await _settleWaiting(eventId);
        } else {
          await _saveQueue(eventId, remaining);
        }
        for (final scan in sent) {
          final scanId = scan.scanId;
          if (scanId == null) continue;
          await _secrets.delete(_tokenKey(scanId));
          await _secrets.delete(_codeKey(scanId));
          await _secrets.delete(_chipKey(scanId));
        }
        return remaining.length;
      });

  /// An event waits as long as scans or arrivals do.
  Future<void> _settleWaiting(String eventId) async {
    if (await _kv.read(_queueKey(eventId)) != null) return;
    if (await _kv.read(_arrivalsKey(eventId)) != null) return;
    await _setWaiting(eventId, false);
  }

  Future<List<PassArrival>> loadArrivals(String eventId) async {
    final raw = await _kv.read(_arrivalsKey(eventId));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(PassArrival.fromJson)
        .toList();
  }

  /// Keeps an arrival, once per name and [day].
  Future<void> addArrival(String eventId, PassArrival arrival, String day) =>
      _serialised(() async {
        final raw = await _kv.read(_notedKey(eventId));
        final noted = raw == null
            ? <String>{}
            : (jsonDecode(raw) as List).cast<String>().toSet();
        if (!noted.add('${arrival.eventNameId}|$day')) return;
        final waiting = await loadArrivals(eventId)
          ..add(arrival);
        await _saveArrivals(eventId, waiting);
        await _setWaiting(eventId, true);
        await _kv.write(_notedKey(eventId), jsonEncode(noted.toList()));
      });

  Future<void> removeArrivals(String eventId, List<PassArrival> sent) =>
      _serialised(() async {
        String keyOf(PassArrival a) => jsonEncode(a.toJson());
        final sentKeys = sent.map(keyOf).toSet();
        final remaining = (await loadArrivals(
          eventId,
        )).where((a) => !sentKeys.contains(keyOf(a))).toList();
        if (remaining.isEmpty) {
          await _kv.delete(_arrivalsKey(eventId));
          await _settleWaiting(eventId);
        } else {
          await _saveArrivals(eventId, remaining);
        }
      });

  Future<void> _saveArrivals(String eventId, List<PassArrival> arrivals) =>
      _kv.write(
        _arrivalsKey(eventId),
        jsonEncode(arrivals.map((a) => a.toJson()).toList()),
      );

  /// What this phone last saw happen to each ticket.
  Future<Map<String, LocalPresence>> presence(String eventId) async {
    final raw = await _kv.read(_presenceKey(eventId));
    if (raw == null) return {};
    return {
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
        e.key: LocalPresence.fromJson(e.value as Map<String, dynamic>),
    };
  }

  Future<void> savePresence(
    String eventId,
    String ticketId,
    LocalPresence value,
  ) => _serialised(() async {
    final all = await presence(eventId)
      ..[ticketId] = value;
    await _kv.write(
      _presenceKey(eventId),
      jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
    );
  });

  /// The way chosen on this phone. Coming from another event it is "in" again.
  Future<String> takeWay(String eventId) async {
    try {
      final raw = await _kv.read(_wayKey);
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        if (j['event_id'] == eventId) return j['way'] as String;
      }
    } catch (_) {
      // Unreadable: the way in.
    }
    await saveWay(eventId, 'in');
    return 'in';
  }

  Future<void> saveWay(String eventId, String way) =>
      _kv.write(_wayKey, jsonEncode({'event_id': eventId, 'way': way}));

  /// Null until the question was answered for this event.
  Future<String?> place(String eventId) => _kv.read('$_placePrefix$eventId');

  Future<void> savePlace(String eventId, String place) =>
      _kv.write('$_placePrefix$eventId', place);

  Future<void> _saveQueue(String eventId, List<QueuedScan> queue) => _kv.write(
    _queueKey(eventId),
    jsonEncode(queue.map((s) => s.toJson()).toList()),
  );

  Future<Set<String>> eventsWithQueue() async {
    final raw = await _kv.read(_waitingEventsKey);
    return raw == null
        ? <String>{}
        : (jsonDecode(raw) as List).cast<String>().toSet();
  }

  Future<void> _setWaiting(String eventId, bool waiting) async {
    final events = await eventsWithQueue();
    if (waiting ? events.add(eventId) : events.remove(eventId)) {
      await _kv.write(_waitingEventsKey, jsonEncode(events.toList()));
    }
  }

  Future<void> saveEvents(List<Map<String, dynamic>> events) =>
      _kv.write(_eventsKey, jsonEncode(events));

  Future<List<Map<String, dynamic>>> loadEvents() async {
    try {
      final raw = await _kv.read(_eventsKey);
      if (raw == null) return const [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return const [];
    }
  }

  Future<void> dropList(String eventId) => _kv.delete(_manifestKey(eventId));

  /// For an account that may work no door any more. Waiting scans stay.
  Future<void> dropAllLists() => _serialised(() async {
    for (final key in await _kv.keys()) {
      if (key.startsWith(_manifestPrefix)) await _kv.delete(key);
    }
  });

  /// A night counts to the evening before until six.
  static const Duration nightEnds = Duration(hours: 6);

  /// Deletes each list that has run out, once the day of its event is over.
  /// Needs no network. Waiting scans and the ids of admitted tickets stay.
  ///
  /// [phone] is the phone's clock. The stored difference to the server may be
  /// from before that clock was set right, so the earlier of both times counts:
  /// in doubt the list stays.
  Future<void> dropSpentLists(DateTime phone) => _serialised(() async {
    final offset = await serverOffset() ?? Duration.zero;
    final now = offset.isNegative ? phone.add(offset) : phone;
    final starts = await _starts();
    for (final key in await _kv.keys()) {
      if (!key.startsWith(_manifestPrefix)) continue;
      final eventId = key.substring(_manifestPrefix.length);
      final start = DateTime.tryParse(starts[eventId] ?? '');
      // The day first: on the evening itself no list has to be read.
      if (start != null && !_dayIsOver(start, now)) continue;
      final list = await _datesOf(eventId);
      if (list == null || !list.isStaleHard(now)) continue;
      if (start == null && !_dayIsOver(list.generatedAt, now)) continue;
      await _kv.delete(key);
    }
  });

  static bool _dayIsOver(DateTime start, DateTime now) {
    DateTime day(DateTime t) => DateTime(t.year, t.month, t.day);
    return day(
      start.toLocal(),
    ).isBefore(day(now.toLocal().subtract(nightEnds)));
  }

  /// The stored list without its tickets, or null where it cannot be read.
  Future<OfflineManifest?> _datesOf(String eventId) async {
    try {
      final j = jsonDecode((await loadRawManifest(eventId))!) as Map;
      final until = j['valid_until'] as String?;
      return OfflineManifest(
        eventId: eventId,
        eventTitle: '',
        generatedAt: DateTime.parse(j['generated_at'] as String),
        validUntil: until == null ? null : DateTime.parse(until),
        entries: const [],
      );
    } catch (_) {
      return null;
    }
  }

  /// What goes with a sign-out: every list, the events, the times of admission
  /// and who was seen going in or out. Waiting scans stay for their account,
  /// and the ids of admitted
  /// tickets stay so that this phone refuses them until the event is over.
  Future<void> forgetSession() => _serialised(() async {
    for (final key in await _kv.keys()) {
      if (key.startsWith(_manifestPrefix) ||
          key.startsWith(_admittedAtPrefix) ||
          key.startsWith(_presencePrefix) ||
          key.startsWith(_notedPrefix)) {
        await _kv.delete(key);
      }
    }
    await _kv.delete(_eventsKey);
  });

  Future<Map<String, String>> _starts() async {
    final raw = await _kv.read(_startsKey);
    return raw == null ? {} : (jsonDecode(raw) as Map).cast<String, String>();
  }

  Future<void> noteEventStarts(Map<String, DateTime> starts) =>
      _serialised(() async {
        final known = await _starts();
        for (final entry in starts.entries) {
          known[entry.key] = entry.value.toUtc().toIso8601String();
        }
        await _kv.write(_startsKey, jsonEncode(known));
      });

  /// Deletes what belongs to events that are over: not [listed] by the server
  /// any more, and [isOver] for their start. Scans that still wait to be sent
  /// are not touched.
  Future<void> purgeEnded({
    required Set<String> listed,
    required bool Function(DateTime start) isOver,
  }) => _serialised(() async {
    final known = await _starts();
    final ended = [
      for (final entry in known.entries)
        if (!listed.contains(entry.key) && isOver(DateTime.parse(entry.value)))
          entry.key,
    ];
    if (ended.isEmpty) return;
    for (final eventId in ended) {
      await _kv.delete(_manifestKey(eventId));
      await _kv.delete(_admittedKey(eventId));
      await _kv.delete(_admittedAtKey(eventId));
      await _kv.delete(_presenceKey(eventId));
      await _kv.delete(_notedKey(eventId));
      await _kv.delete('$_placePrefix$eventId');
      known.remove(eventId);
    }
    await _kv.write(_startsKey, jsonEncode(known));
  });

  Future<Duration?> serverOffset() async {
    final ms = int.tryParse(await _kv.read(_offsetKey) ?? '');
    return ms == null ? null : Duration(milliseconds: ms);
  }

  Future<void> saveServerOffset(Duration offset) =>
      _kv.write(_offsetKey, '${offset.inMilliseconds}');

  Future<DateTime?> latestTime() async =>
      DateTime.tryParse(await _kv.read(_latestTimeKey) ?? '');

  Future<void> saveLatestTime(DateTime time) =>
      _kv.write(_latestTimeKey, time.toUtc().toIso8601String());

  /// Ticket ids this device has admitted for the event. Seeds the validator's
  /// dedupe set and, unlike the queue, survives reconcile: the stored manifest
  /// still lists those tickets as active.
  Future<Set<String>> admittedTicketIds(String eventId) async {
    final raw = await _kv.read(_admittedKey(eventId));
    return {
      if (raw != null) ...(jsonDecode(raw) as List).cast<String>(),
      // Queued by a build that predates the ledger.
      for (final s in await _queue(eventId))
        if (s.direction != 'out') s.ticketId,
    };
  }
}
