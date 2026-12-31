import 'package:flutter/foundation.dart';

/// Development only: run the app against a made-up server, with a made-up
/// camera that has one button per answer.
///
///     flutter run --dart-define=KADENZ_FAKE_SERVER=true
///
/// A release build has this constant `false` whatever is defined, and the
/// compiler then drops the fake altogether.
const bool kUseFakeServer =
    !kReleaseMode && bool.fromEnvironment('KADENZ_FAKE_SERVER');
