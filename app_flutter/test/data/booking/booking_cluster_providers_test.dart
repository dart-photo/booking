// test/data/booking/booking_cluster_providers_test.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/app_check/app_check_providers.dart';
import 'package:photobooking/data/app_check/app_check_token_source.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/collab/collab_providers.dart';
import 'package:photobooking/data/collab/http_collab_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/organizer/http_organizer_repository.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';
import 'package:photobooking/features/booking/booking_features.dart';

ProviderContainer _container({Stream<AuthUser?>? auth}) {
  final c = ProviderContainer(
    overrides: [
      backendConfigProvider.overrideWithValue(
        BackendConfig.parse(baseUrl: 'http://localhost:8787'),
      ),
      idTokenSourceProvider.overrideWithValue(const StaticIdTokenSource('t')),
      appCheckTokenSourceProvider.overrideWithValue(
        const NoAppCheckTokenSource(),
      ),
      authStateProvider.overrideWith((ref) => auth ?? Stream.value(null)),
      mediaUploaderProvider.overrideWithValue(FakeMediaUploader()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('collab and organizer repositories follow the signed-in uid', () async {
    final auth = StreamController<AuthUser?>();
    addTearDown(auth.close);
    final c = _container(auth: auth.stream);
    final keep = [
      c.listen(authStateProvider, (_, _) {}),
      c.listen(collabRepositoryProvider, (_, _) {}),
      c.listen(organizerRepositoryProvider, (_, _) {}),
    ];
    addTearDown(() {
      for (final s in keep) {
        s.close();
      }
    });

    String? collabUid() =>
        (c.read(collabRepositoryProvider) as HttpCollabRepository).uid;
    String? organizerUid() =>
        (c.read(organizerRepositoryProvider) as HttpOrganizerRepository).uid;

    auth.add(const AuthUser(uid: 'u1'));
    await pumpEventQueue();
    expect(collabUid(), 'u1');
    expect(organizerUid(), 'u1');

    auth.add(null);
    await pumpEventQueue();
    expect(collabUid(), isNull);
    expect(organizerUid(), isNull);

    auth.add(const AuthUser(uid: 'u2'));
    await pumpEventQueue();
    expect(collabUid(), 'u2');
    expect(organizerUid(), 'u2');
  });

  test('the late-delivery cancel is offered', () {
    expect(_container().read(bookingFeaturesProvider).lateCancel, isTrue);
  });
}
