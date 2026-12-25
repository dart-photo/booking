import 'package:integration_test/integration_test.dart';

import '../test/support/app_smoke.dart';

/// Launches the whole app on fakes (no network, no Firebase) on a real target:
/// `flutter test integration_test -d "iPhone 16"` on the iOS Simulator, or an
/// Android device. The same body runs on the test host in
/// test/app/app_smoke_test.dart.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  appSmokeTests();
}
