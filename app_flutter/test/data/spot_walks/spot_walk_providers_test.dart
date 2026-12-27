// test/data/spot_walks/spot_walk_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';

import '../../support/fake_spot_walks_repository.dart';

void main() {
  group('spotWalksEnabledProvider', () {
    final original = AppConfig.current;
    tearDown(() => AppConfig.use(original));

    bool enabledWith(Object? section) {
      AppConfig.use(
        AppConfig.fromJson({
          ...original.toJson()..remove('spotWalks'),
          'spotWalks': ?section,
        }),
      );
      return ProviderContainer.test().read(spotWalksEnabledProvider);
    }

    test('only an explicit true is on', () {
      expect(enabledWith({'enabled': true}), isTrue);
      for (final off in <Object?>[
        null,
        {'enabled': false},
        {'enabled': 'true'},
        <String, Object?>{},
        true,
        [true],
      ]) {
        expect(enabledWith(off), isFalse, reason: '$off');
      }
    });
  });

  test('the family providers follow the repository', () async {
    final repo = FakeSpotWalksRepository();
    final c = ProviderContainer.test(
      overrides: [spotWalksRepositoryProvider.overrideWithValue(repo)],
    );
    c.listen(mySpotWalksProvider('u1'), (_, _) {});
    c.listen(myFeeRewardsProvider('u1'), (_, _) {});
    expect((await c.read(mySpotWalksProvider('u1').future)).items, isEmpty);
    expect(
      (await c.read(myFeeRewardsProvider('u1').future)).enabled,
      isFalse,
    );

    // The same clientId twice is one walk, as on the server.
    final first = await repo.submit({'kind': 'new_spot'}, clientId: 'c1');
    final again = await repo.submit({'kind': 'new_spot'}, clientId: 'c1');
    expect(again, first);
    await c.pump();
    expect(c.read(mySpotWalksProvider('u1')).value!.items, [first]);

    await repo.delete(first.id);
    await c.pump();
    expect(c.read(mySpotWalksProvider('u1')).value!.items, isEmpty);
  });

  test('the fake answers the lookup it was given', () async {
    const hit = SpotLookupHit(
      spotId: 's1',
      name: 'S',
      walkNeeded: true,
      byBorder: true,
    );
    final repo = FakeSpotWalksRepository()..hits = [hit];
    const at = MapPoint(lat: 1, lng: 2);
    expect(await repo.lookup(at), [hit]);
    expect(repo.lookups, [at]);
  });
}
