// test/data/viewpoints/viewpoint_fixtures.dart

/// Maps shaped like the be#77/#81/#83 schemas (SpotViewpoints, StaffViewpoint).
Map<String, Object?> latLng(double lat, double lng) => {'lat': lat, 'lng': lng};

Map<String, Object?> pathJson({int samples = 60, String? viewpointId}) => {
  'id': 'p1',
  'name': 'Lối đi bộ',
  'line': [latLng(16.0, 108.0), latLng(16.001, 108.001)],
  'viewpointId': viewpointId,
  'profile': {
    'samples': [
      for (var i = 0; i < samples; i++)
        {
          'distanceM': i * 2.5,
          'lat': 16.0 + i * 0.00001,
          'lng': 108.0 + i * 0.00001,
          'elevationM': i.isEven ? 6.0 : null,
        },
    ],
    'stats': {
      'lengthM': 147.5,
      'ascentM': 3.0,
      'descentM': 1.5,
      'minM': 6.0,
      'maxM': 9.0,
    },
  },
};

Map<String, Object?> publicViewpointJson(
  String id, {
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'name': 'Hoàng hôn $id',
  'shortName': null,
  'pinnedRank': null,
  'description': null,
  'point': latLng(16.0005, 108.0005),
  'elevationM': 6,
  'groundElevationM': 6,
  'floorCode': null,
  'zoneId': 'z1',
  'headingDeg': 90.4,
  'bestTimes': ['sunset'],
  'bestMonths': [11, 12],
  'needsTicket': false,
  'accessNote': null,
  'photos': [
    {
      'url': 'https://cdn.test/$id.jpg',
      'thumbUrl': 'https://cdn.test/$id-t.jpg',
      'width': 1600,
      'height': 1200,
      'blurhash': null,
      'headingDeg': 90,
    },
  ],
  ...extra,
};

Map<String, Object?> spotViewpointsJson({
  List<Map<String, Object?>>? viewpoints,
  bool withPath = true,
}) => {
  'spotId': 's1',
  'zones': [
    {
      'id': 'z1',
      'name': 'Quảng trường',
      'color': '#E8603C',
      'area': [latLng(16, 108), latLng(16, 108.001), latLng(16.001, 108.001)],
    },
    {
      'id': 'z2',
      'name': 'Công viên',
      'color': '#2E86AB',
      'area': [latLng(16, 108), latLng(16, 108.002), latLng(16.002, 108.002)],
    },
  ],
  'floors': [
    {'code': 'G', 'name': 'Tầng trệt', 'heightM': 0},
    {'code': 'L1', 'name': 'Tầng 1', 'heightM': 4.5},
  ],
  'paths': [if (withPath) pathJson()],
  'viewpoints':
      viewpoints ?? [publicViewpointJson('v1'), publicViewpointJson('v2')],
  'attribution': 'Dữ liệu độ cao: test',
};

Map<String, Object?> staffPhotoJson({String? url = 'https://s.test/p.jpg'}) => {
  'fileId': 'f1',
  'position': 0,
  'headingDeg': 12.0,
  'capturedAt': '2026-12-01T05:00:00.000Z',
  'url': url,
  'thumbUrl': url,
  'expiresAt': url == null ? null : '2026-12-01T06:00:00.000Z',
  'publishedAt': null,
};

Map<String, Object?> staffViewpointJson({
  String id = 'v1',
  Map<String, Object?> extra = const {},
  List<Map<String, Object?>>? photos,
}) => {
  'id': id,
  'spotId': 's1',
  'name': 'Chỗ đứng',
  'shortName': null,
  'pinnedRank': null,
  'description': null,
  'point': latLng(16.0005, 108.0005),
  'accuracyM': 4.2,
  'elevationM': null,
  'groundElevationM': 6,
  'floorCode': null,
  'zoneId': null,
  'headingDeg': 90,
  'bestTimes': ['morning'],
  'bestMonths': [],
  'needsTicket': false,
  'accessNote': null,
  'status': 'draft',
  'source': 'app',
  'clientId': 'c1',
  'createdBy': 'u1',
  'reviewedBy': null,
  'reviewedAt': null,
  'rejectReason': 'Ảnh mờ',
  'capturedAt': '2026-12-01T05:00:00.000Z',
  'version': 3,
  'createdAt': '2026-12-01T05:00:00.000Z',
  'updatedAt': '2026-12-01T05:10:00.000Z',
  'photos': photos ?? [staffPhotoJson()],
  'reviewableByMe': true,
  ...extra,
};
