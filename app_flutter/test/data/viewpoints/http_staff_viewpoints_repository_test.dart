// test/data/viewpoints/http_staff_viewpoints_repository_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/http_staff_viewpoints_repository.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

import '../http/mock_api.dart';
import 'viewpoint_fixtures.dart';

ViewpointFields _fields() => ViewpointFields(
  name: 'Chỗ đứng',
  point: const MapPoint(lat: 16, lng: 108),
  capturedAt: DateTime.utc(2026, 12, 1, 5),
);

final _photos = [
  PhotoRef(fileId: 'f1', capturedAt: DateTime.utc(2026, 12, 1, 5)),
];

void main() {
  test(
    'create sends clientId in the body and the Idempotency-Key header',
    () async {
      final mock = MockApi({
        'POST /v1/staff/spots/s1/viewpoints': (_) =>
            (201, staffViewpointJson()),
      });
      final v = await HttpStaffViewpointsRepository(api: mock.api())
          .create('s1', _fields(), _photos, clientId: 'c1');
      expect(v.id, 'v1');
      final req = mock.requests.single;
      expect(req.headers['idempotency-key'], 'c1');
      final body = jsonDecode(req.body) as Map;
      expect(body['clientId'], 'c1');
      expect(body['source'], 'app');
    },
  );

  test('create 200 repeat parses the stored row', () async {
    final mock = MockApi({
      'POST /v1/staff/spots/s1/viewpoints': (_) =>
          (200, staffViewpointJson(id: 'stored')),
    });
    final v = await HttpStaffViewpointsRepository(api: mock.api())
        .create('s1', _fields(), _photos, clientId: 'c1');
    expect(v.id, 'stored');
  });

  test('update sends version and PATCHes the row', () async {
    final mock = MockApi({
      'PATCH /v1/staff/viewpoints/v1': (_) => (200, staffViewpointJson()),
    });
    await HttpStaffViewpointsRepository(api: mock.api())
        .update('v1', _fields(), _photos, version: 3);
    final body = jsonDecode(mock.requests.single.body) as Map;
    expect(body['version'], 3);
    expect(body.keys, isNot(contains('clientId')));
  });

  test(
    'list builds mine=true&status=submitted&sort=oldest&after=c1&limit=20',
    () async {
      final mock = MockApi({
        'GET /v1/staff/viewpoints': (_) => (200, {'items': [], 'next': null}),
      });
      final repo = HttpStaffViewpointsRepository(api: mock.api());
      await repo.list(
        status: ViewpointStatus.submitted,
        mine: true,
        sort: ListSort.oldest,
        after: 'c1',
      );
      expect(mock.requests.last.url.queryParameters, {
        'mine': 'true',
        'status': 'submitted',
        'sort': 'oldest',
        'after': 'c1',
        'limit': '20',
      });
      await repo.list();
      expect(mock.requests.last.url.queryParameters, {'limit': '20'});
    },
  );

  test('listSpot filters by status and pages', () async {
    final mock = MockApi({
      'GET /v1/staff/spots/s1/viewpoints': (_) => (
        200,
        {
          'items': [staffViewpointJson()],
          'next': 'n',
        },
      ),
    });
    final page = await HttpStaffViewpointsRepository(api: mock.api())
        .listSpot('s1', status: ViewpointStatus.approved);
    expect(page.next, 'n');
    expect(mock.requests.single.url.queryParameters, {
      'status': 'approved',
      'limit': '50',
    });
  });

  test('searchSpots formats near as "16.00000,108.00000"', () async {
    final mock = MockApi({
      'GET /v1/staff/spots/search': (_) => (200, {'items': [], 'next': null}),
    });
    await HttpStaffViewpointsRepository(api: mock.api())
        .searchSpots(q: 'nhà', near: const MapPoint(lat: 16, lng: 108));
    expect(mock.requests.single.url.queryParameters, {
      'q': 'nhà',
      'near': '16.00000,108.00000',
    });
  });

  test('elevation joins points with ";" and returns nulls as null', () async {
    final mock = MockApi({
      'GET /v1/staff/elevation': (_) => (
        200,
        {
          'items': [
            {'lat': 16, 'lng': 108, 'elevationM': 12.5},
            {'lat': 17, 'lng': 109, 'elevationM': null},
          ],
          'attribution': 'x',
        },
      ),
    });
    final out = await HttpStaffViewpointsRepository(api: mock.api()).elevation(
      const [MapPoint(lat: 16, lng: 108), MapPoint(lat: 17, lng: 109)],
    );
    expect(out, [12.5, null]);
    expect(
      mock.requests.single.url.queryParameters['points'],
      '16.000000,108.000000;17.000000,109.000000',
    );
  });

  test('422 outside_spot surfaces code and field', () async {
    final mock = MockApi({
      'POST /v1/staff/spots/s1/viewpoints': (_) => (
        422,
        {
          'code': 'outside_spot',
          'message': 'x',
          'requestId': 'r',
          'details': {'field': 'point'},
        },
      ),
    });
    await expectLater(
      HttpStaffViewpointsRepository(api: mock.api())
          .create('s1', _fields(), _photos, clientId: 'c1'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'outside_spot')
            .having((e) => e.field, 'field', 'point'),
      ),
    );
  });

  test('myStaffRole calls GET /v1/me/staff-role with no query', () async {
    final mock = MockApi({
      'GET /v1/me/staff-role': (_) => (
        200,
        {'role': 'creator', 'mfaEnrolled': true, 'stepUpRequired': false},
      ),
    });
    final role = await HttpStaffViewpointsRepository(api: mock.api())
        .myStaffRole();
    expect(role.collectorRole, CollectorRole.creator);
    expect(role.mfaEnrolled, isTrue);
    expect(role.stepUpRequired, isFalse);
    expect(mock.requests.single.url.query, isEmpty);
  });

  test('ensureProfile sends PUT /v1/me', () async {
    final mock = MockApi({
      'PUT /v1/me': (_) => (200, {'id': 'u1', 'displayName': 'An'}),
    });
    await HttpStaffViewpointsRepository(api: mock.api())
        .ensureProfile(const AuthUser(uid: 'u1', displayName: 'An'));
    expect(mock.calls, ['PUT /v1/me']);
  });

  test('review sends the decision', () async {
    final mock = MockApi({
      'POST /v1/staff/viewpoints/v1/review': (_) =>
          (200, staffViewpointJson(extra: {'status': 'rejected'})),
    });
    final v = await HttpStaffViewpointsRepository(api: mock.api())
        .review('v1', approve: false, reason: 'Ảnh mờ');
    expect(v.status, ViewpointStatus.rejected);
    expect(jsonDecode(mock.requests.single.body), {
      'decision': 'reject',
      'reason': 'Ảnh mờ',
    });
  });

  test(
    'createPhotoFile posts the viewpoint_photo purpose with the key',
    () async {
      final mock = MockApi({
        'POST /v1/files': (_) => (
          201,
          {
            'fileId': 'f1',
            'upload': {
              'url': 'https://store.test/up',
              'fields': {'key': 'k'},
            },
          },
        ),
      });
      final t = await HttpStaffViewpointsRepository(api: mock.api())
          .createPhotoFile(sizeBytes: 1234, idempotencyKey: 'k1');
      expect(t.fileId, 'f1');
      expect(mock.requests.single.headers['idempotency-key'], 'k1');
      expect(jsonDecode(mock.requests.single.body), {
        'purpose': 'viewpoint_photo',
        'contentType': 'image/jpeg',
        'size': 1234,
      });
    },
  );

  test('postToStore puts fields before file and returns 204', () async {
    late http.BaseRequest seen;
    late String body;
    final store = MockClient.streaming((request, stream) async {
      seen = request;
      body = utf8.decode(
        await stream.expand((c) => c).toList(),
        allowMalformed: true,
      );
      return http.StreamedResponse(const Stream.empty(), 204);
    });
    final dir = Directory.systemTemp.createTempSync('vp_store_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final jpeg = File('${dir.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);
    final status =
        await HttpStaffViewpointsRepository(
          api: MockApi().api(),
          storeClient: store,
        ).postToStore(
          FileTicket(
            fileId: 'f1',
            url: Uri.parse('https://store.test/up'),
            fields: const {'key': 'k', 'policy': 'p'},
          ),
          jpeg,
        );
    expect(status, 204);
    expect(seen.url.toString(), 'https://store.test/up');
    expect(seen.headers['content-type'], startsWith('multipart/form-data'));
    expect(body.indexOf('name="key"'), lessThan(body.indexOf('name="file"')));
    expect(
      body.indexOf('name="policy"'),
      lessThan(body.indexOf('name="file"')),
    );
  });

  test('completeFile returns processing', () async {
    final mock = MockApi({
      'POST /v1/files/f1/complete': (_) =>
          (200, {'id': 'f1', 'status': 'processing'}),
    });
    expect(
      await HttpStaffViewpointsRepository(api: mock.api()).completeFile('f1'),
      FileState.processing,
    );
  });

  test('deleteFile tolerates not_found', () async {
    final mock = MockApi();
    await HttpStaffViewpointsRepository(api: mock.api()).deleteFile('f1');
    expect(mock.calls, ['DELETE /v1/files/f1']);
  });
}
