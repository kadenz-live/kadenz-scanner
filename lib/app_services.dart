import 'camera/mobile_scan_camera.dart';
import 'camera/scan_camera.dart';
import 'feedback/door_feedback.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/offline_store.dart';

/// What the screens work with, in one place so that tests and the development
/// fake can swap any of it.
class AppServices {
  AppServices({
    required this.auth,
    ApiService? api,
    ScanCamera Function()? cameraFactory,
    DoorFeedback? feedback,
    OfflineStore? store,
    this.extraSources = const [],
    this.clock = DateTime.now,
  }) : api = api ?? ApiService(auth),
       cameraFactory = cameraFactory ?? MobileScanCamera.new,
       feedback = feedback ?? DoorFeedback(),
       store = store ?? OfflineStore(PrefsKeyValueStore());

  final AuthService auth;
  final ApiService api;
  final ScanCamera Function() cameraFactory;
  final DoorFeedback feedback;
  final OfflineStore store;

  /// Sources of ticket codes beside the camera.
  final List<ScanSource> extraSources;

  final DateTime Function() clock;

  /// Forgets what belongs to the session, then ends it.
  Future<void> signOut() async {
    try {
      await store.forgetSession();
    } catch (_) {
      // The session ends all the same.
    }
    await auth.signOut();
  }
}
