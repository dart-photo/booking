// test/data/jobs/job_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/jobs/http_job_repository.dart';
import 'package:photobooking/data/jobs/job_providers.dart';
import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import '../http/mock_api.dart';

ProviderContainer _container() {
  final mock = MockApi();
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith(
        (ref) => Stream.value(const AuthUser(uid: 'u1')),
      ),
      apiClientProvider.overrideWithValue(mock.api()),
      realtimeChannelProvider.overrideWithValue(FakeRealtimeChannel()),
      mediaUploaderProvider.overrideWithValue(FakeMediaUploader()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Listens to the auth stream (a plain read does not start it) until the user
/// is in.
Future<void> _signedIn(ProviderContainer container) async {
  container.listen(authStateProvider, (_, _) {});
  await pumpEventQueue();
}

void main() {
  test('the job repository is the HTTP one, for the signed-in user', () async {
    final container = _container();
    await _signedIn(container);
    expect(container.read(jobRepositoryProvider), isA<HttpJobRepository>());
    expect(
      (container.read(jobRepositoryProvider) as HttpJobRepository).uid,
      'u1',
    );
  });

  test('the repository follows the signed-in user', () async {
    final container = _container();
    expect(container.read(authStateProvider).value, isNull);
    final signedOut = container.read(jobRepositoryProvider);
    expect((signedOut as HttpJobRepository).uid, isNull);
    await _signedIn(container);
    final signedIn = container.read(jobRepositoryProvider);
    expect((signedIn as HttpJobRepository).uid, 'u1');
  });

  group('openJobsRetry', () {
    test('never retries permission_denied', () {
      expect(openJobsRetry(0, const JobError('permission_denied')), isNull);
    });
    test('retries other job errors like the default', () {
      expect(
        openJobsRetry(0, const JobError('network')),
        ProviderContainer.defaultRetry(0, const JobError('network')),
      );
      expect(openJobsRetry(0, const JobError('network')), isNotNull);
    });
  });
}
