import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../app_services.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/offline_store.dart';
import 'fake_camera.dart';
import 'fake_chip_reader.dart';
import 'fake_server.dart';

/// The app wired to the made-up server and camera.
AppServices fakeServices() {
  // Why: the made-up session must not touch the phone's real secure storage,
  // and the plugin's only store in memory is the one meant for tests.
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});
  final server = FakeServer();
  final auth = AuthService(httpClient: server.client);
  final chips = FakeChipReader();
  return AppServices(
    auth: auth,
    api: ApiService(auth, client: server.client),
    chips: chips,
    cameraFactory: () => FakeCamera(server, chips: chips),
    store: OfflineStore(InMemoryKeyValueStore()),
  );
}
