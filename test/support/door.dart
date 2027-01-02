// The app's parts wired to the made-up server, for widget tests.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';
import 'package:kadenz_scanner/app_services.dart';
import 'package:kadenz_scanner/dev/fake_chip_reader.dart';
import 'package:kadenz_scanner/dev/fake_server.dart';
import 'package:kadenz_scanner/feedback/door_feedback.dart';
import 'package:kadenz_scanner/l10n/app_localizations.dart';
import 'package:kadenz_scanner/models/scanner_event.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/services/api_service.dart';
import 'package:kadenz_scanner/services/auth_service.dart';
import 'package:kadenz_scanner/services/offline_store.dart';
import 'package:kadenz_scanner/theme/brand.dart';

import '../fakes/fake_scan_camera.dart';

/// Records instead of making a sound or vibrating.
class RecordingFeedback extends DoorFeedback {
  final List<Tone> played = [];

  @override
  Future<void> play(Tone tone) async => played.add(tone);
}

class Door {
  Door._(
    this.server,
    this.camera,
    this.feedback,
    this.services,
    this.store,
    this.chips,
  );

  /// Without a radio unless the test gives it one.
  final FakeChipReader chips;

  final FakeServer server;
  final FakeScanCamera camera;
  final RecordingFeedback feedback;
  final AppServices services;
  final OfflineStore store;

  /// An evening at twenty to nine, on the test's own clock.
  static Door make(
    WidgetTester tester, {
    bool signedIn = true,
    DateTime? start,
    http.Client Function(DateTime Function() clock)? client,
    bool exits = false,
    bool passes = false,
    FakeChipReader? chips,
  }) {
    final radio = chips ?? FakeChipReader(state: ChipRadio.none);
    FlutterSecureStorage.setMockInitialValues({
      'device_id': 'dev-test',
      if (signedIn) ...{
        'auth_token': 'fake-token',
        'auth_user': '{"id":"u1","email":"senta@example.org","role":"einlass"}',
      },
    });
    final origin = start ?? DateTime(2027, 1, 16, 20, 40);
    final binding = tester.binding;
    final began = binding.clock.now();
    DateTime clock() => origin.add(binding.clock.now().difference(began));

    final server = FakeServer(clock: clock, exits: exits, passes: passes);
    final http.Client transport = client?.call(clock) ?? server.client;
    final camera = FakeScanCamera();
    final feedback = RecordingFeedback();
    final store = OfflineStore(InMemoryKeyValueStore());
    final auth = AuthService(httpClient: transport)..clock = clock;
    final services = AppServices(
      auth: auth,
      api: ApiService(auth, client: transport)..clock = clock,
      cameraFactory: () => camera,
      feedback: feedback,
      store: store,
      chips: radio,
      clock: clock,
    );
    return Door._(server, camera, feedback, services, store, radio);
  }

  ScannerEvent get event => ScannerEvent(
    id: FakeServer.eventId,
    title: FakeServer.eventTitle,
    startsAt: DateTime(2027, 1, 16, 20),
    venue: 'Zeche Nord',
    ticketsTotal: 240,
    ticketsUsed: 137,
    names: true,
  );
}

/// [home] as the app shows it.
Widget inApp(Widget home, {String language = 'de', double textScale = 1}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: KadenzBrand.theme(),
      locale: Locale(language),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('de'), Locale('en')],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

/// The phone of the design: 390 x 844.
void usePhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
}

/// Lets requests and storage finish. Not `pumpAndSettle`: the scanner has
/// timers that never end.
Future<void> settle(WidgetTester tester, [int rounds = 8]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The bundled fonts, so that widths in tests are the widths on a phone.
Future<void> loadAppFonts() async {
  for (final (family, file) in const [
    ('Antonio', 'Antonio-latin-wght.ttf'),
    ('AntonioExt', 'Antonio-latin-ext-wght.ttf'),
    ('Inter', 'Inter-latin-wght.ttf'),
    ('InterExt', 'Inter-latin-ext-wght.ttf'),
  ]) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

/// No word on screen is split over two lines, clipped or wider than its box.
/// Text being typed into a field scrolls and is left out.
void expectNoCutWords(WidgetTester tester) {
  final paragraphs = tester.allRenderObjects.whereType<RenderParagraph>();
  for (final paragraph in paragraphs) {
    final text = paragraph.text.toPlainText(includeSemanticsLabels: false);
    expect(paragraph.didExceedMaxLines, isFalse, reason: 'cut off: $text');
    if (!paragraph.softWrap) {
      expect(
        paragraph.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 1),
        reason: 'too wide: $text',
      );
    }
    for (final word in RegExp(r'[^\s-]+').allMatches(text)) {
      final tops = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          )
          .map((box) => box.top.round())
          .toSet();
      expect(
        tops.length,
        lessThanOrEqualTo(1),
        reason: 'split: "${word[0]}" in "$text"',
      );
    }
  }
}
