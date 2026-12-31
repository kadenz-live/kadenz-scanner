import '../app_services.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/offline_store.dart';
import 'fake_camera.dart';
import 'fake_server.dart';

/// The app wired to the made-up server and camera.
AppServices fakeServices() {
  final server = FakeServer();
  final auth = AuthService(httpClient: server.client);
  return AppServices(
    auth: auth,
    api: ApiService(auth, client: server.client),
    cameraFactory: () => FakeCamera(server),
    store: OfflineStore(InMemoryKeyValueStore()),
  );
}
