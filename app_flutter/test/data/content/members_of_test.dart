import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/cached_photographer_repository.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/photographer_summary.dart';

import '../../support/content_fixtures.dart';

void main() {
  group('membersOf', () {

    test('the fake and the cache answer membersOf too', () async {
      final fake = FakePhotographerRepository([
        fixturePhotographer('m1').copyWithStudio(studioId: 'cuc'),
        fixturePhotographer('m2').copyWithStudio(studioId: 'may'),
        fixturePhotographer('m3').copyWithStudio(studioId: 'cuc'),
      ]);
      expect((await fake.membersOf('cuc')).map((p) => p.id), ['m1', 'm3']);
      expect(await fake.membersOf('cuc', limit: 1), hasLength(1));
      final cached = CachedPhotographerRepository(
        fake,
        clock: () => DateTime.utc(2026, 10, 21),
      );
      expect((await cached.membersOf('cuc')).map((p) => p.id), ['m1', 'm3']);
    });
  });
}

extension on PhotographerSummary {
  PhotographerSummary copyWithStudio({required String studioId}) =>
      PhotographerSummary(
        id: id,
        displayName: displayName,
        acceptingOrders: acceptingOrders,
        studioId: studioId,
      );
}
