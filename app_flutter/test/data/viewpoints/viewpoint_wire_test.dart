// test/data/viewpoints/viewpoint_wire_test.dart
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';

import 'viewpoint_fixtures.dart';

final _now = DateTime.utc(2026, 12, 19, 3);

Set<String> _keys(Object? node) => {
  if (node is Map)
    for (final e in node.entries) ...{e.key as String, ..._keys(e.value)},
  if (node is List)
    for (final v in node) ..._keys(v),
};

Matcher get _malformed => throwsA(
  isA<ApiException>()
      .having((e) => e.status, 'status', 200)
      .having((e) => e.code, 'code', 'malformed'),
);

ViewpointFields _minimal() => ViewpointFields(
  name: 'Chỗ đứng',
  point: const MapPoint(lat: 16, lng: 108),
  capturedAt: DateTime.utc(2026, 12, 1, 5),
);

void main() {
  test('borders parse; a body without them (old disk copy) gives an empty '
      'list; a broken one is malformed', () {
    final now = DateTime.utc(2026, 12, 1);
    final ring = [latLng(16, 108), latLng(16, 108.001), latLng(16.001, 108)];
    final v = spotViewpointsFromJson({
      ...spotViewpointsJson(),
      'borders': [ring, ring],
    }, now);
    expect(v.borders, hasLength(2));
    expect(v.borders.first.first, const MapPoint(lat: 16, lng: 108));
    expect(v.copyWith(fromDisk: true).borders, v.borders);
    expect(spotViewpointsFromJson(spotViewpointsJson(), now).borders, isEmpty);
    expect(
      () => spotViewpointsFromJson({
        ...spotViewpointsJson(),
        'borders': ['x'],
      }, now),
      throwsA(isA<ApiException>()),
    );
  });

  test('architecture borders parse; an API without them gives none', () {
    final now = DateTime.utc(2026, 12, 1);
    final ring = [latLng(16, 108), latLng(16, 108.001), latLng(16.001, 108)];
    final v = spotViewpointsFromJson({
      ...spotViewpointsJson(),
      'architectureBorders': [ring],
    }, now);
    expect(v.architecture.single, hasLength(3));
    expect(v.copyWith(fromDisk: true).architecture, v.architecture);
    expect(
      spotViewpointsFromJson(spotViewpointsJson(), now).architecture,
      isEmpty,
    );
  });

  test('walkNeeded is read and kept by copyWith; absent is false', () {
    final now = DateTime.utc(2026, 12, 1);
    final v = spotViewpointsFromJson({
      ...spotViewpointsJson(),
      'walkNeeded': true,
    }, now);
    expect(v.walkNeeded, isTrue);
    expect(v.copyWith(fromDisk: true).walkNeeded, isTrue);
    final old = spotViewpointsFromJson(spotViewpointsJson(), now);
    expect(old.walkNeeded, isFalse);
    expect(old, isNot(v));
  });

  group('spotViewpointsFromJson', () {
    test('reads zones, floors, a profiled path and viewpoints with photos', () {
      final v = spotViewpointsFromJson(spotViewpointsJson(), _now);
      expect(v.fetchedAt, _now);
      expect(v.fromDisk, isFalse);
      expect(v.layout.spotId, 's1');
      expect(v.layout.zones, hasLength(2));
      expect(v.layout.zones.first.color, const Color(0xFFE8603C));
      expect(
        v.layout.zones.first.area.first,
        const MapPoint(lat: 16, lng: 108),
      );
      expect(v.layout.floors[1].heightM, 4.5);
      final path = v.layout.paths.single;
      expect(path.profile!.samples, hasLength(60));
      expect(path.profile!.lengthM, 147.5);
      expect(path.profile!.ascentM, 3);
      expect(path.profile!.minM, 6);
      expect(path.profile!.samples[1].elevationM, isNull);
      expect(v.viewpoints.map((p) => p.id), ['v1', 'v2']);
      final first = v.viewpoints.first;
      expect(first.photos.single.thumbUrl, 'https://cdn.test/v1-t.jpg');
      expect(first.headingDeg, 90);
      expect(first.bestTimes, [BestTime.sunset]);
      expect(first.elevationM, 6);
    });

    test('a missing viewpoints key is malformed', () {
      final json = spotViewpointsJson()..remove('viewpoints');
      expect(() => spotViewpointsFromJson(json, _now), _malformed);
    });

    test('a heading of 359.9 reads 0, never 360', () {
      final json = spotViewpointsJson(
        viewpoints: [
          publicViewpointJson('v1', extra: {'headingDeg': 359.9}),
        ],
      );
      expect(
        spotViewpointsFromJson(json, _now).viewpoints.single.headingDeg,
        0,
      );
    });

    test('a bad zone colour is malformed', () {
      final json = spotViewpointsJson();
      ((json['zones']! as List).first as Map)['color'] = 'red';
      expect(() => spotViewpointsFromJson(json, _now), _malformed);
    });

    test('a path without a profile reads null', () {
      final json = spotViewpointsJson();
      ((json['paths']! as List).first as Map)['profile'] = null;
      final v = spotViewpointsFromJson(json, _now);
      expect(v.layout.paths.single.profile, isNull);
    });

    test('missing be#81 fields take their defaults', () {
      final vp = publicViewpointJson('v1')
        ..remove('shortName')
        ..remove('pinnedRank');
      final json = spotViewpointsJson(viewpoints: [vp]);
      (json['paths']! as List).first.remove('viewpointId');
      final v = spotViewpointsFromJson(json, _now);
      expect(v.viewpoints.single.shortName, isNull);
      expect(v.viewpoints.single.pinnedRank, isNull);
      expect(v.layout.paths.single.viewpointId, isNull);
    });

    test('present be#81 fields are read', () {
      final json = spotViewpointsJson(
        viewpoints: [
          publicViewpointJson(
            'v1',
            extra: {'shortName': 'Linh Phong', 'pinnedRank': 1},
          ),
        ],
      );
      ((json['paths']! as List).first as Map)['viewpointId'] = 'v1';
      final v = spotViewpointsFromJson(json, _now);
      expect(v.viewpoints.single.shortName, 'Linh Phong');
      expect(v.viewpoints.single.pinnedRank, 1);
      expect(v.layout.paths.single.viewpointId, 'v1');
    });

    test('value equality compares lists by content', () {
      final a = spotViewpointsFromJson(spotViewpointsJson(), _now);
      final b = spotViewpointsFromJson(spotViewpointsJson(), _now);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.copyWith(fromDisk: true), isNot(a));
    });
  });

  group('staffViewpointFromJson', () {
    test('keeps clientId, version, rejectReason and photo state', () {
      final v = staffViewpointFromJson(
        staffViewpointJson(photos: [staffPhotoJson(url: null)]),
      );
      expect(v.clientId, 'c1');
      expect(v.version, 3);
      expect(v.rejectReason, 'Ảnh mờ');
      expect(v.status, ViewpointStatus.draft);
      expect(v.photosReady, isFalse);
      expect(v.photos.single.expiresAt, isNull);
      expect(v.capturedAt, DateTime.utc(2026, 12, 1, 5));
    });

    test('a ready photo makes photosReady true', () {
      expect(staffViewpointFromJson(staffViewpointJson()).photosReady, isTrue);
    });

    test('reviewableByMe absent defaults to true, present is read', () {
      final absent = staffViewpointJson()..remove('reviewableByMe');
      expect(staffViewpointFromJson(absent).reviewableByMe, isTrue);
      final no = staffViewpointJson(extra: {'reviewableByMe': false});
      expect(staffViewpointFromJson(no).reviewableByMe, isFalse);
    });

    test('reviewableByMe of the wrong type is malformed', () {
      final bad = staffViewpointJson(extra: {'reviewableByMe': 'yes'});
      expect(() => staffViewpointFromJson(bad), _malformed);
    });

    test('shortName and pinnedRank are read, absent is null', () {
      final v = staffViewpointFromJson(
        staffViewpointJson(extra: {'shortName': 'Đầu cầu', 'pinnedRank': 2}),
      );
      expect(v.shortName, 'Đầu cầu');
      expect(v.pinnedRank, 2);
      final bare = staffViewpointJson()
        ..remove('shortName')
        ..remove('pinnedRank');
      expect(staffViewpointFromJson(bare).pinnedRank, isNull);
    });

    test('an unknown status is malformed', () {
      final bad = staffViewpointJson(extra: {'status': 'weird'});
      expect(() => staffViewpointFromJson(bad), _malformed);
    });

    test('staffPageFromJson keeps the cursor', () {
      final page = staffPageFromJson({
        'items': [staffViewpointJson()],
        'next': 'c2',
      });
      expect(page.items, hasLength(1));
      expect(page.next, 'c2');
    });
  });

  group('bodies', () {
    final photo = PhotoRef(
      fileId: 'f1',
      capturedAt: DateTime.utc(2026, 12, 1, 5),
    );

    test('createViewpointBody of a minimal draft has exactly the keys', () {
      final body = createViewpointBody(_minimal(), [photo], clientId: 'c1');
      expect(body.keys.toSet(), {
        'clientId',
        'source',
        'name',
        'point',
        'bestTimes',
        'bestMonths',
        'needsTicket',
        'capturedAt',
        'photos',
      });
      expect(body['source'], 'app');
      expect(body['point'], {'lat': 16.0, 'lng': 108.0});
      expect(body['capturedAt'], '2026-12-01T05:00:00.000Z');
      expect(_keys(body), isNot(contains('accuracyM')));
    });

    test('no elevation key is ever written', () {
      final f = ViewpointFields(
        name: 'x',
        point: const MapPoint(lat: 1, lng: 2),
        capturedAt: DateTime.utc(2026),
        accuracyM: 5,
        floorCode: 'L1',
        zoneId: 'z1',
        headingDeg: 10,
        bestTimes: const [BestTime.night],
        bestMonths: const [1],
        accessNote: 'n',
        description: 'd',
      );
      final all = _keys([
        createViewpointBody(f, [photo], clientId: 'c'),
        updateViewpointBody(f, [photo], version: 2),
      ]);
      expect(all, isNot(contains('elevationM')));
      expect(all, isNot(contains('groundElevationM')));
      expect(all, containsAll(['accuracyM', 'floorCode', 'headingDeg']));
    });

    test('updateViewpointBody has version, no clientId or source', () {
      final body = updateViewpointBody(_minimal(), [photo], version: 4);
      expect(body['version'], 4);
      expect(body.keys, isNot(contains('clientId')));
      expect(body.keys, isNot(contains('source')));
    });

    test('updateViewpointBody never writes pinnedRank or shortName', () {
      final stored = staffViewpointFromJson(
        staffViewpointJson(extra: {'shortName': 'Đầu cầu', 'pinnedRank': 1}),
      );
      expect(stored.pinnedRank, 1);
      final body = updateViewpointBody(_minimal(), [photo], version: 4);
      expect(_keys(body), isNot(contains('pinnedRank')));
      expect(_keys(body), isNot(contains('shortName')));
    });

    test('updateViewpointBody sends explicit null for cleared optionals', () {
      final body = updateViewpointBody(_minimal(), [photo], version: 4);
      for (final k in [
        'description',
        'accuracyM',
        'floorCode',
        'zoneId',
        'headingDeg',
        'accessNote',
      ]) {
        expect(body.containsKey(k), isTrue, reason: k);
        expect(body[k], isNull, reason: k);
      }
      final filled = updateViewpointBody(
        ViewpointFields(
          name: 'x',
          point: const MapPoint(lat: 1, lng: 2),
          capturedAt: DateTime.utc(2026),
          floorCode: 'L1',
        ),
        [photo],
        version: 4,
      );
      expect(filled['floorCode'], 'L1');
      // create stays minimal: absent means no value.
      expect(
        createViewpointBody(_minimal(), [photo], clientId: 'c').keys,
        isNot(contains('floorCode')),
      );
    });

    test('reviewBody keeps the text and approve carries no reason', () {
      expect(reviewBody(false, '  Ảnh mờ  '), {
        'decision': 'reject',
        'reason': '  Ảnh mờ  ',
      });
      expect(reviewBody(true, null), {'decision': 'approve'});
    });

    test('ViewpointFields round-trips through toJson', () {
      final f = ViewpointFields(
        name: 'x',
        description: 'd',
        point: const MapPoint(lat: 1.5, lng: 2.5),
        capturedAt: DateTime.utc(2026, 1, 2, 3),
        accuracyM: 7,
        zoneId: 'z',
        headingDeg: 300,
        bestTimes: const [BestTime.sunrise, BestTime.night],
        bestMonths: const [3, 4],
        needsTicket: true,
        accessNote: 'n',
      );
      expect(ViewpointFields.fromJson(f.toJson()), f);
    });
  });

  group('small payloads', () {
    test('myStaffRoleFromJson maps roles to the collector role', () {
      MyStaffRole role(String? r) => myStaffRoleFromJson({
        'role': r,
        'mfaEnrolled': false,
        'stepUpRequired': false,
      });
      expect(role(null).collectorRole, isNull);
      expect(role('finance').collectorRole, isNull);
      expect(role('creator').collectorRole, CollectorRole.creator);
      expect(role('admin').collectorRole, CollectorRole.admin);
      expect(role('admin').collectorRole!.canReview, isTrue);
      expect(role('creator').collectorRole!.canReview, isFalse);
    });

    test('myStaffRoleFromJson needs both flags', () {
      expect(
        () => myStaffRoleFromJson({'role': null, 'mfaEnrolled': false}),
        _malformed,
      );
    });

    test('elevationsFromJson keeps nulls', () {
      expect(
        elevationsFromJson({
          'items': [
            {'lat': 1, 'lng': 2, 'elevationM': 6.5},
            {'lat': 1, 'lng': 2, 'elevationM': null},
          ],
          'attribution': 'x',
        }),
        [6.5, null],
      );
    });

    test('spotHitsFromJson and staffMembersFromJson', () {
      final hits = spotHitsFromJson({
        'items': [
          {
            'id': 's1',
            'name': 'Nhà thờ',
            'city': 'HCM',
            'areaCode': 'VN-SG',
            'point': latLng(10.78, 106.7),
            'radiusM': 120,
            'distanceM': null,
          },
        ],
        'next': null,
      });
      expect(hits.single.radiusM, 120);
      expect(hits.single.distanceM, isNull);
      final team = staffMembersFromJson({
        'items': [
          {'uid': 'u1', 'name': 'An', 'email': null, 'role': 'creator'},
        ],
        'next': null,
      });
      expect(
        team.single,
        const StaffMember(uid: 'u1', name: 'An', role: 'creator'),
      );
    });

    test('fileTicketFromJson and fileStateFromJson', () {
      final t = fileTicketFromJson({
        'fileId': 'f1',
        'upload': {
          'url': 'https://store.test/up',
          'fields': {'key': 'k', 'policy': 'p'},
        },
      });
      expect(t.url, Uri.parse('https://store.test/up'));
      expect(t.fields, {'key': 'k', 'policy': 'p'});
      expect(
        fileStateFromJson({'id': 'f1', 'status': 'processing'}),
        FileState.processing,
      );
      expect(() => fileStateFromJson({'id': 'f1', 'status': 'x'}), _malformed);
    });

    test('ViewpointStatus.parse refuses unknown codes', () {
      expect(ViewpointStatus.parse('approved'), ViewpointStatus.approved);
      expect(() => ViewpointStatus.parse('x'), throwsFormatException);
    });
  });
}
