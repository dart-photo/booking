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
      await expectLater(repo.submit(a.id), _api(409, 'not_ready'));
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
