// A list goes once it is of no use, also where the phone starts without a
// network. In doubt it stays: somebody may still need it tonight.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/queued_scan.dart';
import 'package:kadenz_scanner/screens/event_picker_screen.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/splash_screen.dart';
import 'package:kadenz_scanner/services/offline_store.dart';

import 'support/door.dart';

const String event = 'fake-event';

/// Doors at eight, the list loaded an hour before.
final DateTime starts = DateTime(2027, 1, 16, 20);
final DateTime loaded = DateTime(2027, 1, 16, 19);

Future<void> keepList(
  OfflineStore store, {
  DateTime? until,
  bool start = true,
}) async {
  await store.saveRawManifest(
    event,
    jsonEncode({
      'event_id': event,
      'generated_at': loaded.toUtc().toIso8601String(),
      'valid_until': ?until?.toUtc().toIso8601String(),
      'chip_key': base64.encode([for (var i = 0; i < 32; i++) i]),
      'tickets': <Object>[],
    }),
  );
  if (start) await store.noteEventStarts({event: starts});
}

void main() {
  setUpAll(loadAppFonts);

  group('the app starts without a network', () {
    for (final signedIn in [true, false]) {
      testWidgets('the day after, ${signedIn ? '' : 'not '}signed in', (
        tester,
      ) async {
        usePhone(tester);
        final door = Door.make(
          tester,
          signedIn: signedIn,
          start: DateTime(2027, 1, 17, 12),
        );
        door.server.offline = true;
        await keepList(door.store, until: DateTime(2027, 1, 17, 8));
        await door.store.enqueue(
          event,
          QueuedScan(
            ticketId: 't1',
            scannedAt: DateTime(2027, 1, 16, 21),
            deviceId: 'd',
            scanId: 's1',
            token: 'good',
          ),
        );
        await tester.pumpWidget(
          inApp(
            SplashScreen(
              authService: door.services.auth,
              services: door.services,
              minDisplay: Duration.zero,
            ),
          ),
        );
        await settle(tester, 12);

        expect(
          find.byType(signedIn ? EventPickerScreen : LoginScreen),
          findsOneWidget,
        );
        expect(await door.store.loadRawManifest(event), isNull);
        // Still to be sent, and still not let in twice.
        expect((await door.store.loadQueue(event)).single.token, 'good');
        expect(await door.store.eventsWithQueue(), {event});
        expect(await door.store.admittedTicketIds(event), {'t1'});
      });
    }

    testWidgets('in the middle of the night', (tester) async {
      usePhone(tester);
      final door = Door.make(tester, start: DateTime(2027, 1, 17, 2));
      door.server.offline = true;
      await keepList(door.store, until: DateTime(2027, 1, 17, 1));
      await tester.pumpWidget(
        inApp(
          SplashScreen(
            authService: door.services.auth,
            services: door.services,
            minDisplay: Duration.zero,
          ),
        ),
      );
      await settle(tester, 12);
      expect(await door.store.loadRawManifest(event), isNotNull);
    });
  });

  testWidgets('the app was never closed: looking at the events is enough', (
    tester,
  ) async {
    usePhone(tester);
    final door = Door.make(tester, start: DateTime(2027, 1, 17, 12));
    door.server.offline = true;
    await keepList(door.store, until: DateTime(2027, 1, 17, 8));
    await tester.pumpWidget(inApp(EventPickerScreen(services: door.services)));
    await settle(tester);
    expect(await door.store.loadRawManifest(event), isNull);
  });

  group('the list', () {
    final ranOut = DateTime(2027, 1, 16, 23);

    for (final (name, phone, until, offset, stays) in [
      (
        'has run out, and it is morning',
        DateTime(2027, 1, 17, 6),
        ranOut,
        null,
        false,
      ),
      (
        'has run out, but the night is not over',
        DateTime(2027, 1, 17, 5, 59),
        ranOut,
        null,
        true,
      ),
      (
        'still holds, and people dance on',
        DateTime(2027, 1, 17, 9),
        DateTime(2027, 1, 17, 12),
        null,
        true,
      ),
      (
        'says no end: twelve hours',
        DateTime(2027, 1, 17, 7),
        null,
        null,
        false,
      ),
      (
        'says no end, and the twelve hours run',
        DateTime(2027, 1, 17, 6, 30),
        null,
        null,
        true,
      ),
      (
        'on a phone that is a day ahead, as the server said',
        DateTime(2027, 1, 17, 21),
        ranOut,
        const Duration(days: -1),
        true,
      ),
      (
        'on a phone that was a day behind and has the right time now',
        DateTime(2027, 1, 16, 21),
        ranOut,
        const Duration(days: 1),
        true,
      ),
      (
        'on a phone that fell back by years',
        DateTime(2001),
        ranOut,
        null,
        true,
      ),
    ]) {
      test('$name: ${stays ? 'stays' : 'goes'}', () async {
        final store = OfflineStore(InMemoryKeyValueStore());
        await keepList(store, until: until);
        if (offset != null) await store.saveServerOffset(offset);
        await store.dropSpentLists(phone);
        expect(await store.loadRawManifest(event), stays ? isNotNull : isNull);
      });
    }

    test(
      'of an event whose start is not known counts from its own day',
      () async {
        final store = OfflineStore(InMemoryKeyValueStore());
        await keepList(store, until: ranOut, start: false);
        await store.dropSpentLists(DateTime(2027, 1, 17, 2));
        expect(await store.loadRawManifest(event), isNotNull);
        await store.dropSpentLists(DateTime(2027, 1, 17, 12));
        expect(await store.loadRawManifest(event), isNull);
      },
    );

    test('that cannot be read keeps no other from going', () async {
      final store = OfflineStore(InMemoryKeyValueStore());
      await store.saveRawManifest('another', 'not json');
      await keepList(store, until: ranOut);
      await store.dropSpentLists(DateTime(2027, 1, 17, 12));
      expect(await store.loadRawManifest(event), isNull);
    });
  });
}
