import '../support/app_smoke.dart';

/// The integration smoke test (integration_test/app_smoke_test.dart) on the
/// test host, so every CI run covers it without a device.
void main() => appSmokeTests();
