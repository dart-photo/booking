// test/data/viewpoints/review_queue_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/review_queue.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

import '../../support/fake_viewpoints_repository.dart';

/// Pages of two rows; remembers the sort and cursor of every request.
class _Recording extends FakeStaffViewpointsRepository {
  _Recording() : super(uid: 'u-admin');

  final listed = <({ListSort sort, String? after})>[];

  @override
  Future<ViewpointPage<StaffViewpoint>> list({
    ViewpointStatus? status,
    bool mine = false,
    ListSort sort = ListSort.newest,
    String? after,
    int limit = 20,
  }) {
    listed.add((sort: sort, after: after));
    return super.list(
      status: status,
      mine: mine,
      sort: sort,
      after: after,
      limit: 2,
    );
  }
}

StaffViewpoint _row(String id, int minute, {String by = 'u-x'}) {
  final at = DateTime.utc(2026, 11, 1, 8, minute);
  return StaffViewpoint(
    id: id,
    spotId: 's1',
    name: id,
    point: const MapPoint(lat: 16, lng: 108),
    status: ViewpointStatus.submitted,
    source: 'app',
    createdBy: by,
    capturedAt: at,
    version: 1,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  late _Recording api;
  setUp(() {
    api = _Recording()
      ..myRole = const MyStaffRole(
        role: 'admin',
        mfaEnrolled: true,
        stepUpRequired: false,
      );
    for (var i = 1; i <= 5; i++) {
      api.seed(_row('r$i', i));
    }
  });

  test('pages oldest first with sort=oldest on every request', () async {
    final q = await loadReviewQueue(api, myUid: 'u-admin');
    expect(
      [for (final r in q.reviewable) r.id],
      ['r1', 'r2', 'r3', 'r4', 'r5'],
    );
    expect(api.listed, hasLength(3));
    expect(api.listed.map((r) => r.sort), everyElement(ListSort.oldest));
    expect(api.listed.map((r) => r.after), [null, '2', '4']);
  });

  test('own blocked rows are split out', () async {
    api.seed(_row('own', 0, by: 'u-admin'));
    final q = await loadReviewQueue(api, myUid: 'u-admin');
    expect([for (final r in q.ownBlocked) r.id], ['own']);
    expect(q.reviewable.map((r) => r.id), isNot(contains('own')));
    expect(q.reviewable, hasLength(5));
  });

  test('reviewableByMe absent counts as reviewable', () async {
    // The row built above never sets the flag: it defaults to true (D23).
    expect(_row('x', 1).reviewableByMe, isTrue);
    api.otherAdmins = 0;
    api.seed(_row('own', 0, by: 'u-admin'));
    final q = await loadReviewQueue(api, myUid: 'u-admin');
    expect(q.ownBlocked, isEmpty);
    expect(q.reviewable.first.id, 'own');
  });
}
