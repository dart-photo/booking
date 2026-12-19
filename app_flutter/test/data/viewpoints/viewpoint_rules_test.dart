import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';

const _center = MapPoint(lat: 15.9977, lng: 107.9881);
const _spot = ViewpointSpotRef(
  id: 's1',
  name: 'Bà Nà Hills',
  center: _center,
  radiusM: 1000,
);

MapPoint _north(MapPoint p, double m) =>
    MapPoint(lat: p.lat + m / GeoBounds.metersPerDegree, lng: p.lng);

SpotLayout _layout({List<String> floors = const []}) => SpotLayout(
  spotId: 's1',
  zones: const [
    SpotZone(id: 'z1', name: 'Cầu Vàng', color: Color(0xFF000000), area: []),
  ],
  floors: [for (final f in floors) SpotFloor(code: f, name: f, heightM: 3)],
  paths: const [],
  attribution: '',
);

ViewpointFields _fields({
  String name = 'Góc lan can',
  String? description,
  String? accessNote,
  MapPoint point = _center,
  String? floor,
  String? zone,
}) => ViewpointFields(
  name: name,
  description: description,
  accessNote: accessNote,
  point: point,
  floorCode: floor,
  zoneId: zone,
  capturedAt: DateTime.utc(2026, 12, 1),
);

List<DraftIssue> _check(
  ViewpointFields f, {
  int photos = 1,
  bool submit = true,
  List<String> floors = const [],
}) => validateDraft(
  f,
  spot: _spot,
  layout: _layout(floors: floors),
  photoCount: photos,
  forSubmit: submit,
);

void main() {
  group('validateDraft', () {
    test('a clean draft has no issue', () {
      expect(_check(_fields()), isEmpty);
    });

    test('1 m inside radius + 300 passes', () {
      expect(_check(_fields(point: _north(_center, 1299))), isEmpty);
    });

    test('1 m outside radius + 300 is outsideSpot', () {
      expect(_check(_fields(point: _north(_center, 1301))), [
        DraftIssue.outsideSpot,
      ]);
    });

    test('name length 2 to 80, trimmed', () {
      expect(_check(_fields(name: 'A')), [DraftIssue.nameLength]);
      expect(_check(_fields(name: '  A  ')), [DraftIssue.nameLength]);
      expect(_check(_fields(name: 'a' * 81)), [DraftIssue.nameLength]);
      expect(_check(_fields(name: 'a' * 80)), isEmpty);
    });

    test('a short name only blocks a submit, a too long one always', () {
      expect(_check(_fields(name: 'A'), submit: false), isEmpty);
      expect(_check(_fields(name: 'a' * 81), submit: false), [
        DraftIssue.nameLength,
      ]);
    });

    test('description at most 500 and access note at most 200', () {
      expect(_check(_fields(description: 'a' * 501)), [
        DraftIssue.descriptionLength,
      ]);
      expect(_check(_fields(description: 'a' * 500)), isEmpty);
      expect(_check(_fields(accessNote: 'a' * 201)), [
        DraftIssue.accessNoteLength,
      ]);
    });

    test('phone, link in the three text fields', () {
      expect(_check(_fields(name: 'Gọi 0903123456')), [
        DraftIssue.contactInName,
      ]);
      expect(_check(_fields(description: 'xem https://x.vn')), [
        DraftIssue.contactInDescription,
      ]);
      expect(_check(_fields(accessNote: 'zalo cho mình')), [
        DraftIssue.contactInAccessNote,
      ]);
    });

    test('photos: at least 1 on submit, at most 6', () {
      expect(_check(_fields(), photos: 0), [DraftIssue.photosMin]);
      expect(_check(_fields(), photos: 0, submit: false), isEmpty);
      expect(_check(_fields(), photos: 7), [DraftIssue.photosMax]);
      expect(_check(_fields(), photos: 6), isEmpty);
    });

    test('floors follow R8', () {
      expect(_check(_fields(floor: 'L1')), [DraftIssue.floorNotAllowed]);
      expect(_check(_fields(floor: 'L2'), floors: ['B1', 'L1']), [
        DraftIssue.floorUnknown,
      ]);
      expect(_check(_fields(floor: 'L1'), floors: ['B1', 'L1']), isEmpty);
      expect(_check(_fields(), floors: ['B1', 'L1']), isEmpty);
    });

    test('a zone must belong to the spot', () {
      expect(_check(_fields(zone: 'zX')), [DraftIssue.zoneUnknown]);
      expect(_check(_fields(zone: 'z1')), isEmpty);
    });
  });

  group('issueFromApi', () {
    test('outside_spot', () {
      expect(
        issueFromApi(const ApiException(422, 'outside_spot')),
        DraftIssue.outsideSpot,
      );
    });

    test('invalid_argument names the field', () {
      ApiException e(String code, String field) =>
          ApiException(400, code, {'field': field});
      expect(
        issueFromApi(e('invalid_argument', 'name')),
        DraftIssue.nameLength,
      );
      expect(
        issueFromApi(e('invalid_argument', 'photos')),
        DraftIssue.photosMin,
      );
      expect(
        issueFromApi(e('invalid_argument', 'floorCode')),
        DraftIssue.floorUnknown,
      );
      expect(
        issueFromApi(e('invalid_argument', 'zoneId')),
        DraftIssue.zoneUnknown,
      );
      expect(issueFromApi(e('invalid_argument', 'other')), isNull);
    });

    test('contact_leak names the field', () {
      expect(
        issueFromApi(
          const ApiException(422, 'contact_leak', {'field': 'accessNote'}),
        ),
        DraftIssue.contactInAccessNote,
      );
    });

    test('anything else is null', () {
      expect(issueFromApi(const ApiException(500, 'internal')), isNull);
    });
  });

  group('validateRejectReason', () {
    test('trims', () {
      expect(validateRejectReason('  ảnh mờ quá  '), 'ảnh mờ quá');
    });

    test('too short or too long throws', () {
      expect(() => validateRejectReason('  ok  '), throwsArgumentError);
      expect(() => validateRejectReason('a' * 301), throwsArgumentError);
      expect(validateRejectReason('a' * 300), hasLength(300));
    });
  });
}
