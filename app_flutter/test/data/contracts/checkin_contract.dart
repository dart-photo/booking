// test/data/contracts/checkin_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/fake_checkin_repository.dart';

import 'content_world_contract.dart';

/// Viet Nam and its seas: holds every seeded spot.
const _vietnam = GeoBounds(west: 102, south: 8, east: 110, north: 24);

/// be#64: the seeded check-ins are the photographer's posts at spots
/// (`content.posts[].spotId`): one at the pinned spot, one at the hidden one.
/// Hidden spots never reach the density map nor another user's timeline.
/// Reads only, so it runs again without a new seed.
void checkinRepositoryContract(
  String name,
  CheckinRepository Function(String uid) as,
) {
  group('$name CheckinRepository contract', () {
    final w = ContentWorld.load();
    final spotOf = {
      for (final s in w.spots) s['id'] as String: s,
    };
    final checkedIn = [
      for (final p in w.posts)
        if (p['spotId'] != null) p['spotId'] as String,
    ];
    final visible = [
      for (final id in checkedIn)
        if (spotOf[id]!['hidden'] != true && spotOf[id]!['status'] == 'active')
          id,
    ];

    test('the seed has a visible and a hidden check-in', () {
      expect(checkedIn, containsAll([w.pinnedSpotId, w.hiddenSpotId]));
      expect(visible, [w.pinnedSpotId]);
    });

    test('density below zoom 15: one geohash-5 cell per visible spot', () async {
      final page = await as('ctr_customer').density(bounds: _vietnam, zoom: 5.5);
      expect(page.precision, 5);
      expect(page.spots, isEmpty);
      final want = <String, int>{};
      for (final id in visible) {
        final s = spotOf[id]!;
        final cell = encodeGeohash(
          (s['lat'] as num).toDouble(),
          (s['lng'] as num).toDouble(),
          precision: 5,
        );
        want[cell] = (want[cell] ?? 0) + 1;
      }
      expect({for (final c in page.cells) c.cell: c.count}, want);
      for (final c in page.cells) {
        expect(encodeGeohash(c.lat, c.lng, precision: 5), c.cell);
      }
      final p7 = await as('ctr_customer').density(bounds: _vietnam, zoom: 13);
      expect(p7.precision, 7);
      expect(p7.cells.map((c) => c.cell.length).toSet(), {7});
    });

    test('density from zoom 15: the visible spots with their counts', () async {
      final page = await as('ctr_customer').density(bounds: _vietnam, zoom: 15);
      expect(page.precision, isNull);
      expect(page.cells, isEmpty);
      expect(page.spots.map((s) => (s.spotId, s.count)), [
        for (final id in visible) (id, 1),
      ]);
      expect(page.spots.single.name, spotOf[visible.single]!['name']);
    });

    test('a box with no spots is empty', () async {
      final sea = await as('ctr_customer').density(
        bounds: const GeoBounds(west: 0, south: -10, east: 10, north: 0),
        zoom: 6,
      );
      expect(sea.cells, isEmpty);
    });

    test('the photographer sees both check-ins, others only the visible one', () async {
      final mine = await as(w.photographerId).myCheckins();
      expect(mine.items.map((i) => i.spotId).toSet(), checkedIn.toSet());
      for (final i in mine.items) {
        expect(i.source, CheckinSource.post);
        expect(i.month, matches(RegExp(r'^\d{4}-\d{2}$')));
      }
      expect(await as(w.photographerId).timelinePublic(), isTrue);

      final theirs = await as('ctr_customer').userCheckins(w.photographerId);
      expect(theirs.items.map((i) => i.spotId), visible);
      expect(theirs.items.single.spotName, spotOf[visible.single]!['name']);
    });

    test('a private timeline is not_found to others', () async {
      expect(await as('ctr_customer').timelinePublic(), isFalse);
      await expectLater(
        as(w.photographerId).userCheckins('ctr_customer'),
        throwsA(isA<CheckinError>().having((e) => e.code, 'code', 'not_found')),
      );
    });
  });
}

/// The Fake seeded like the server seeds the world: each post at a spot is a
/// check-in of the photographer, a day apart, the last newest.
CheckinRepository Function(String uid) fakeCheckinRepos(ContentWorld w) {
  final now = DateTime.utc(2026, 12, 2, 3);
  final world = FakeCheckinWorld(now: () => now);
  for (final s in w.spots) {
    world.spots[s['id'] as String] = FakeCheckinSpot(
      id: s['id'] as String,
      name: s['name'] as String,
      city: s['city'] as String,
      lat: (s['lat'] as num).toDouble(),
      lng: (s['lng'] as num).toDouble(),
      hidden: s['hidden'] == true,
      archived: s['status'] == 'archived',
      seasonMonths: [
        for (final m in (s['seasonMonths'] as List?) ?? const []) m as int,
      ],
    );
  }
  for (final (i, p) in w.posts.indexed) {
    final spotId = p['spotId'] as String?;
    if (spotId == null) continue;
    world.checkins.add(
      FakeCheckin(
        id: 'chk_${p['id']}',
        userId: w.photographerId,
        spotId: spotId,
        takenAt: now.subtract(Duration(days: w.posts.length - i)),
        source: CheckinSource.post,
        postId: p['id'] as String,
      ),
    );
  }
  for (final s in (w.json['checkinSettings'] as List).cast<Map>()) {
    world.timelinePublic[s['userId'] as String] = s['timelinePublic'] == true;
  }
  return (uid) => FakeCheckinRepository(world: world, uid: uid);
}
