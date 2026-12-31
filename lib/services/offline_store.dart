import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/queued_scan.dart';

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
  OfflineStore(this._kv);
  final KeyValueStore _kv;

  static const String _manifestPrefix = 'offline_manifest_';
  static const String _admittedAtPrefix = 'offline_admitted_at_';

  String _manifestKey(String eventId) => '$_manifestPrefix$eventId';
  String _queueKey(String eventId) => 'offline_queue_$eventId';
  String _admittedKey(String eventId) => 'offline_admitted_$eventId';
  String _admittedAtKey(String eventId) => '$_admittedAtPrefix$eventId';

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

  Future<List<QueuedScan>> loadQueue(String eventId) async {
    final raw = await _kv.read(_queueKey(eventId));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(QueuedScan.fromJson)
        .toList();
  }

  Future<void> enqueue(String eventId, QueuedScan scan) =>
      _serialised(() async {
        // Ledger first: a crash in between refuses a second entry rather than
        // forgetting that the first one happened.
        await _addToLedger(eventId, scan.ticketId, scan.scannedAt);
        final queue = await loadQueue(eventId)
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
        final remaining = (await loadQueue(
          eventId,
        )).where((s) => !sentKeys.contains(keyOf(s))).toList();
        if (remaining.isEmpty) {
          await _kv.delete(_queueKey(eventId));
          await _setWaiting(eventId, false);
        } else {
          await _saveQueue(eventId, remaining);
        }
        return remaining.length;
      });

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

  /// What goes with a sign-out: every list, the events and the times of
  /// admission. Waiting scans stay for their account, and the ids of admitted
  /// tickets stay so that this phone refuses them until the event is over.
  Future<void> forgetSession() => _serialised(() async {
    for (final key in await _kv.keys()) {
      if (key.startsWith(_manifestPrefix) ||
          key.startsWith(_admittedAtPrefix)) {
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
      ...(await loadQueue(eventId)).map((s) => s.ticketId),
    };
  }
}
