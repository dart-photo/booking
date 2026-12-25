// test/data/contracts/viewpoints_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

import 'contract_world.dart';

/// be#77/#81/#82/#83 against the compose stack (`MFA_DEV_BYPASS=1`), reading
/// the `viewpoints` block of the world. The seed has no pinned rank, short
/// name or path link yet, so the public order is by id and those read null.
/// The create case adds drafts: seed again for a clean run.
void viewpointsContract(
  String name, {
  required ViewpointsRepository Function(String uid) publicAs,
  required StaffViewpointsRepository Function(String uid) staffAs,
  required String customer,
}) {
  group('$name viewpoints contract', () {
    final w = ViewpointWorld.load();
    final approved = w.idsWith('approved');

    ViewpointFields fields(String n) => ViewpointFields(
      name: n,
      point: const MapPoint(lat: 10.7802, lng: 106.6988),
      capturedAt: DateTime.utc(2026, 12, 1, 5),
    );

    test(
      'a customer sees exactly the approved viewpoints with the layout',
      () async {
        final v = (await publicAs(customer).watchSpot(w.spotId).first)!;
        expect(
          v.viewpoints.map((p) => p.id).toList()..sort(),
          [...approved]..sort(),
        );
        expect(v.layout.zones, hasLength(w.zoneCount));
        expect(v.layout.floors, hasLength(w.floorCount));
        expect(v.layout.paths, hasLength(w.pathCount));
        expect(v.layout.paths.single.profile, isNotNull);
        expect(v.viewpoints.first.photos, isNotEmpty);
      },
    );

    test('an unknown spot is null', () async {
      expect(await publicAs(customer).watchSpot('ctr_no_spot').first, isNull);
    });

    test('myStaffRole: creator, admin, and a customer with none', () async {
      final c = await staffAs(w.creator).myStaffRole();
      expect(c.collectorRole, CollectorRole.creator);
      expect(c.stepUpRequired, isFalse);
      final a = await staffAs(w.reviewer).myStaffRole();
      expect(a.collectorRole, CollectorRole.admin);
      final none = await staffAs(customer).myStaffRole();
      expect(
        (none.role, none.mfaEnrolled, none.stepUpRequired),
        (null, false, false),
      );
    });

    test('the admin lists submitted rows oldest first', () async {
      final page = await staffAs(w.reviewer)
          .list(status: ViewpointStatus.submitted, sort: ListSort.oldest);
      expect(
        page.items.map((v) => v.id).toSet(),
        containsAll(w.idsWith('submitted')),
      );
      final times = [for (final v in page.items) v.updatedAt];
      expect(times, [...times]..sort());
    });

    test('the creator sees the layout and own drafts under mine', () async {
      final repo = staffAs(w.creator);
      expect((await repo.layout(w.spotId)).zones, hasLength(w.zoneCount));
      final mine = await repo.list(mine: true);
      expect(mine.items.map((v) => v.id), containsAll(w.idsWith('draft')));
    });

    test('create twice with one clientId returns one id', () async {
      final repo = staffAs(w.creator);
      final draft = (await repo.list(mine: true)).items
          .firstWhere((v) => v.status == ViewpointStatus.draft);
      final photos = [
        PhotoRef(
          fileId: draft.photos.first.fileId,
          capturedAt: DateTime.utc(2026, 12, 1, 5),
        ),
      ];
      final id = 'ctr_dedup_${DateTime.now().microsecondsSinceEpoch}';
      final a = await repo.create(w.spotId, fields('A'), photos, clientId: id);
      final b = await repo.create(w.spotId, fields('B'), photos, clientId: id);
      expect(b.id, a.id);
    });

    test('the creator updates a draft without sending a pinnedRank', () async {
      final repo = staffAs(w.creator);
      final draft = (await repo.list(mine: true)).items
          .firstWhere((v) => v.status == ViewpointStatus.draft);
      final out = await repo.update(draft.id, fields(draft.name), [
        for (final p in draft.photos)
          PhotoRef(fileId: p.fileId, capturedAt: p.capturedAt),
      ], version: draft.version);
      expect(out.version, draft.version + 1);
    });
  });
}
