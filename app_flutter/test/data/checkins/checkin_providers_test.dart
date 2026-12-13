// test/data/checkins/checkin_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';

bool _available(BackendConfig config) {
  final c = ProviderContainer(
    overrides: [backendConfigProvider.overrideWithValue(config)],
  );
  addTearDown(c.dispose);
  return c.read(checkinsAvailableProvider);
}

void main() {
  test('check-ins exist only when content is self-hosted', () {
    expect(_available(const BackendConfig.firebase()), isFalse);
    expect(
      _available(
        BackendConfig.parse(
          backend: 'selfhosted',
          baseUrl: 'http://api.test',
          repos: 'users',
        ),
      ),
      isFalse,
    );
    expect(
      _available(
        BackendConfig.parse(
          backend: 'selfhosted',
          baseUrl: 'http://api.test',
          repos: 'content',
        ),
      ),
      isTrue,
    );
  });
}
