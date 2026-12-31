import 'package:flutter/foundation.dart';

/// Development only: run the app against a made-up server, with a made-up
/// camera that has one button per answer.
///
///     flutter run --dart-define=KADENZ_FAKE_SERVER=true
///
/// Only a debug build can have this constant `true`; in every other build the
/// compiler drops the fake altogether.
const bool kUseFakeServer =
    kDebugMode && bool.fromEnvironment('KADENZ_FAKE_SERVER');
