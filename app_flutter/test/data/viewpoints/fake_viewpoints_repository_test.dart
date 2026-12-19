// test/support/fake_viewpoints_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

import '../../support/fake_viewpoints_repository.dart';

ViewpointFields _f([String name = 'A']) => ViewpointFields(
  name: name,
  point: const MapPoint(lat: 1, lng: 2),
  capturedAt: DateTime.utc(2026, 12, 1),
);

final _p = [PhotoRef(fileId: 'f1', capturedAt: DateTime.utc(2026, 12, 1))];

Matcher _api(int status, String code) => throwsA(
  isA<ApiException>()
      .having((e) => e.status, 'status', status)
      .having((e) => e.code, 'code', code),
);

void main() {
  test('create dedups by clientId', () async {
    final repo = FakeStaffViewpointsRepository();
    final a = await repo.create('s1', _f(), _p, clientId: 'c1');
    final b = await repo.create('s1', _f('B'), _p, clientId: 'c1');
    expect(b.id, a.id);
    expect(repo.createCount, 1);
    expect(repo.calls, hasLength(2));
  });

  test('update checks the version and bumps it', () async {
    final repo = FakeStaffViewpointsRepository();
    final a = await repo.create('s1', _f(), _p, clientId: 'c1');
    final b = await repo.update(a.id, _f('B'), _p, version: a.version);
    expect(b.version, a.version + 1);
    expect(b.name, 'B');
    await expectLater(
      repo.update(a.id, _f(), _p, version: a.version),
      _api(409, 'conflict'),
    );
  });

  test('sort works both ways and mine filters', () async {
    var t = DateTime.utc(2026, 12, 1);
    final repo = FakeStaffViewpointsRepository(
      now: () => t = t.add(const Duration(minutes: 1)),
    );
    final a = await repo.create('s1', _f(), _p, clientId: 'a');
    final b = await repo.create('s1', _f(), _p, clientId: 'b');
    await repo.submit(a.id);
    await repo.submit(b.id);
    final oldest = await repo.list(sort: ListSort.oldest);
    expect(oldest.items.map((v) => v.id), [a.id, b.id]);
    final newest = await repo.list();
    expect(newest.items.map((v) => v.id), [b.id, a.id]);
    repo.seed(
      (await repo.create(
        's1',
        _f(),
        _p,
        clientId: 'x',
      )).copyForOther('u-other'),
    );
    expect((await repo.list(mine: true)).items, hasLength(3));
  });

  test('same_person with another admin; allowed when the only admin', () async {
    final repo = FakeStaffViewpointsRepository(
      myRole: const MyStaffRole(
        role: 'admin',
        mfaEnrolled: true,
        stepUpRequired: false,
      ),
    );
    final a = await repo.create('s1', _f(), _p, clientId: 'a');
    await repo.submit(a.id);
    expect((await repo.list()).items.single.reviewableByMe, isFalse);
    await expectLater(
      repo.review(a.id, approve: true),
      _api(409, 'same_person'),
    );
    repo.otherAdmins = 0;
    expect((await repo.list()).items.single.reviewableByMe, isTrue);
    final done = await repo.review(a.id, approve: true);
    expect(done.status, ViewpointStatus.approved);
  });

  test(
    'not_ready until readyAfter; failNext afterCommit keeps the effect',
    () async {
      var t = DateTime.utc(2026, 12, 1);
      final repo = FakeStaffViewpointsRepository(now: () => t)
        ..readyAfter = DateTime.utc(2026, 12, 1, 0, 5);
      final a = await repo.create('s1', _f(), _p, clientId: 'a');
      await expectLater(repo.submit(a.id), _api(422, 'not_ready'));
      t = DateTime.utc(2026, 12, 1, 0, 6);
      repo.failNext(
        'submit',
        const ApiException(0, 'network'),
        afterCommit: true,
      );
      await expectLater(repo.submit(a.id), _api(0, 'network'));
      expect(repo.rows[a.id]!.status, ViewpointStatus.submitted);
    },
  );

  test(
    'submit is allowed only from draft (rejected is 409 conflict)',
    () async {
      final repo = FakeStaffViewpointsRepository();
      final a = await repo.create('s1', _f(), _p, clientId: 'a');
      repo.seed(
        StaffViewpoint(
          id: a.id,
          spotId: 's1',
          name: 'A',
          point: a.point,
          status: ViewpointStatus.rejected,
          source: 'app',
          createdBy: 'u-me',
          capturedAt: a.capturedAt,
          version: 2,
          createdAt: a.createdAt,
          updatedAt: a.updatedAt,
          rejectReason: 'Ảnh mờ',
        ),
      );
      await expectLater(repo.submit(a.id), _api(409, 'conflict'));
    },
  );

  test(
    'a creator edit returns the row to draft and clears the reason',
    () async {
      final repo = FakeStaffViewpointsRepository();
      final a = await repo.create('s1', _f(), _p, clientId: 'a');
      final sub = await repo.submit(a.id);
      final edited = await repo.update(a.id, _f('B'), _p, version: sub.version);
      expect(edited.status, ViewpointStatus.draft);
      repo.seed(
        StaffViewpoint(
          id: a.id,
          spotId: 's1',
          name: 'B',
          point: a.point,
          status: ViewpointStatus.rejected,
          source: 'app',
          createdBy: 'u-me',
          capturedAt: a.capturedAt,
          version: 5,
          createdAt: a.createdAt,
          updatedAt: a.updatedAt,
          rejectReason: 'Ảnh mờ',
        ),
      );
      final again = await repo.update(a.id, _f('C'), _p, version: 5);
      expect(again.status, ViewpointStatus.draft);
      expect(again.rejectReason, isNull);
    },
  );

  test('a reviewer edit keeps the status', () async {
    final repo = FakeStaffViewpointsRepository(
      myRole: const MyStaffRole(
        role: 'admin',
        mfaEnrolled: true,
        stepUpRequired: false,
      ),
    )..otherAdmins = 0;
    final a = await repo.create('s1', _f(), _p, clientId: 'a');
    final sub = await repo.submit(a.id);
    final edited = await repo.update(a.id, _f('B'), _p, version: sub.version);
    expect(edited.status, ViewpointStatus.submitted);
    expect(edited.name, 'B');
  });

  test('approve after a rejection clears the reject reason', () async {
    final repo = FakeStaffViewpointsRepository(
      myRole: const MyStaffRole(
        role: 'admin',
        mfaEnrolled: true,
        stepUpRequired: false,
      ),
    )..otherAdmins = 0;
    final a = await repo.create('s1', _f(), _p, clientId: 'a');
    await repo.submit(a.id);
    final rejected = await repo.review(a.id, approve: false, reason: 'Ảnh mờ');
    expect(rejected.rejectReason, 'Ảnh mờ');
    // back to draft by an edit of the creator, then submitted again
    repo.myRole = const MyStaffRole(
      role: 'creator',
      mfaEnrolled: true,
      stepUpRequired: false,
    );
    final draft = await repo.update(a.id, _f(), _p, version: rejected.version);
    expect(draft.rejectReason, isNull);
    repo.myRole = const MyStaffRole(
      role: 'admin',
      mfaEnrolled: true,
      stepUpRequired: false,
    );
    // a stale reason on a submitted row is wiped by approve
    repo.seed(
      StaffViewpoint(
        id: a.id,
        spotId: 's1',
        name: 'A',
        point: a.point,
        status: ViewpointStatus.submitted,
        source: 'app',
        createdBy: 'u-me',
        capturedAt: a.capturedAt,
        version: 9,
        createdAt: a.createdAt,
        updatedAt: a.updatedAt,
        rejectReason: 'old',
      ),
    );
    final ok = await repo.review(a.id, approve: true);
    expect(ok.rejectReason, isNull);
    expect(ok.status, ViewpointStatus.approved);
  });

  test('PATCH keeps absent keys and clears explicit nulls', () async {
    final repo = FakeStaffViewpointsRepository();
    final full = ViewpointFields(
      name: 'A',
      description: 'd',
      point: const MapPoint(lat: 1, lng: 2),
      capturedAt: DateTime.utc(2026, 12, 1),
      floorCode: 'L1',
      headingDeg: 90,
      accessNote: 'n',
    );
    final a = await repo.create('s1', full, _p, clientId: 'a');
    expect(a.floorCode, 'L1');
    final cleared = await repo.update(a.id, _f(), _p, version: a.version);
    expect(cleared.floorCode, isNull);
    expect(cleared.description, isNull);
    expect(cleared.headingDeg, isNull);
    expect(cleared.accessNote, isNull);
  });
}

extension on StaffViewpoint {
  StaffViewpoint copyForOther(String uid) => StaffViewpoint(
    id: '${id}_o',
    spotId: spotId,
    name: name,
    point: point,
    status: status,
    source: source,
    createdBy: uid,
    capturedAt: capturedAt,
    version: version,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}
