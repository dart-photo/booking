// test/support/viewpoints_world.dart
//
// The S29 viewpoints on fakes: Bà Nà Hills (outdoors, five zones, eight
// approved viewpoints, one path with an elevation profile) and Aeon Mall Long
// Biên (floors). The tests of S29.02 .. S29.11 share it.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';

import 'fake_map_engine.dart';
import 'fake_viewpoints_repository.dart';

class ViewpointsWorld {
  ViewpointsWorld({this.enabled = true}) {
    repo.spots['s1'] = ViewpointsWorld.baNa();
    repo.spots['s2'] = ViewpointsWorld.aeon();
  }

  final bool enabled;
  final repo = FakeViewpointsRepository();
  final map = FakeMapEngine();
  final staff = FakeStaffViewpointsRepository();
  final location = FakeLocationRepository();

  List<Override> get overrides => [
    ...withoutLocation,
    locationRepositoryProvider.overrideWithValue(location),
  ];

  /// [overrides] without the location repository, for a host that already
  /// overrides it (`DiscoveryWorld`).
  List<Override> get withoutLocation => [
    viewpointsEnabledProvider.overrideWithValue(enabled),
    viewpointsRepositoryProvider.overrideWithValue(repo),
    staffViewpointsRepositoryProvider.overrideWithValue(staff),
    mapEngineProvider.overrideWithValue(map),
  ];

  static final fetched = DateTime.utc(2026, 10, 15, 7);

  static const zCauVang = SpotZone(
    id: 'z_cv',
    name: 'Cầu Vàng · Debay',
    color: Color(0xFFE8603C),
    area: [],
  );
  static const zTamLinh = SpotZone(
    id: 'z_tl',
    name: 'Tâm linh',
    color: Color(0xFF8B7CF6),
    area: [],
  );
  static const zLangPhap = SpotZone(
    id: 'z_lp',
    name: 'Làng Pháp',
    color: Color(0xFF2FBF8F),
    area: [],
  );
  static const zFantasy = SpotZone(
    id: 'z_fp',
    name: 'Fantasy Park',
    color: Color(0xFF3D9BE8),
    area: [],
  );
  static const zLinhPhong = SpotZone(
    id: 'z_dlp',
    name: 'Đỉnh Linh Phong',
    color: Color(0xFFE8A33D),
    area: [],
  );

  static List<PublicPhoto> _photos(String id, int n) => [
    for (var i = 0; i < n; i++)
      PublicPhoto(
        url: 'https://img.test/$id-$i.jpg',
        thumbUrl: 'https://img.test/$id-$i-t.jpg',
        headingDeg: 225,
      ),
  ];

  static PublicViewpoint _out(
    String id,
    String name,
    int elevation,
    String zone,
    List<BestTime> times, {
    String? shortName,
    int? pinnedRank,
    double dLat = 0,
    double dLng = 0,
  }) => PublicViewpoint(
    id: id,
    name: name,
    shortName: shortName,
    pinnedRank: pinnedRank,
    point: MapPoint(lat: 15.9979 + dLat, lng: 107.9877 + dLng),
    elevationM: elevation,
    zoneId: zone,
    bestTimes: times,
    photos: _photos(id, 1),
  );

  static const caoVangId = 'vp_cauvang';

  static SpotViewpoints baNa() {
    final profile = PathProfile(
      samples: [
        for (var i = 0; i < 60; i++)
          ProfileSample(
            distanceM: i * 517 / 59,
            at: MapPoint(lat: 15.9970 + i * 0.00002, lng: 107.9870 + i * 0.00002),
            elevationM: 1330 + (1411 - 1330) * i / 59 + (i == 40 ? 8 : 0),
          ),
      ],
      lengthM: 517,
      ascentM: 95,
      descentM: 14,
      minM: 1330,
      maxM: 1419,
    );
    return SpotViewpoints(
      layout: SpotLayout(
        spotId: 's1',
        zones: const [zCauVang, zTamLinh, zLangPhap, zFantasy, zLinhPhong],
        floors: const [],
        paths: [
          SpotPath(
            id: 'p1',
            name: 'Ga cáp treo → Cầu Vàng',
            line: [for (final s in profile.samples) s.at],
            profile: profile,
            viewpointId: caoVangId,
          ),
        ],
        attribution: '© OpenStreetMap',
      ),
      viewpoints: [
        PublicViewpoint(
          id: caoVangId,
          name: 'Cầu Vàng · đầu cầu phía tây',
          shortName: 'Cầu Vàng',
          pinnedRank: 1,
          description:
              'Đứng sát lan can phía tây, lấy cả hai bàn tay đá. '
              'Trước 8:00 gần như không có khách.',
          point: const MapPoint(lat: 15.9983, lng: 107.9881),
          elevationM: 1411,
          zoneId: 'z_cv',
          headingDeg: 225,
          bestTimes: const [BestTime.sunrise],
          bestMonths: const [1, 2, 3, 4],
          needsTicket: true,
          accessNote: 'Lối đi bộ 9 phút từ ga cáp',
          photos: _photos(caoVangId, 3),
        ),
        _out('vp_linhphong', 'Linh Phong Bảo Tháp', 1488, 'z_dlp',
            const [BestTime.sunset],
            shortName: 'Linh Phong', dLat: 0.002, dLng: -0.002),
        _out('vp_saintdenis', 'Nhà thờ Saint Denis', 1460, 'z_lp',
            const [BestTime.night],
            shortName: 'Saint Denis', dLat: -0.003, dLng: -0.001),
        _out('vp_linhung', 'Sân chùa Linh Ứng', 1387, 'z_tl',
            const [BestTime.morning, BestTime.sunrise],
            dLat: 0.001, dLng: -0.003),
        _out('vp_debay', 'Cổng Debay', 1405, 'z_cv', const [BestTime.morning],
            dLat: 0.0004, dLng: 0.001),
        _out('vp_chuong', 'Tháp chuông chùa', 1440, 'z_tl',
            const [BestTime.afternoon],
            dLat: 0.0012, dLng: -0.0028),
        _out('vp_kinh', 'Cầu kính Fantasy', 1439, 'z_fp',
            const [BestTime.afternoon],
            dLat: -0.001, dLng: 0.003),
        _out('vp_phap', 'Quảng trường Pháp', 1452, 'z_lp',
            const [BestTime.sunset],
            dLat: -0.0025, dLng: 0.0004),
      ],
      fetchedAt: fetched,
    );
  }

  static SpotViewpoints aeon() => SpotViewpoints(
    layout: const SpotLayout(
      spotId: 's2',
      zones: [],
      floors: [
        SpotFloor(code: 'ST', name: 'Sân thượng', heightM: 18),
        SpotFloor(code: 'T3', name: 'Tầng 3', heightM: 13.5),
        SpotFloor(code: 'T2', name: 'Tầng 2', heightM: 9),
        SpotFloor(code: 'T1', name: 'Tầng 1', heightM: 4.5),
        SpotFloor(code: 'B1', name: 'Tầng hầm 1', heightM: -4),
      ],
      paths: [],
      attribution: '© OpenStreetMap',
    ),
    viewpoints: const [
      PublicViewpoint(
        id: 'vp_t1',
        name: 'Sảnh trung tâm',
        point: MapPoint(lat: 21.0285, lng: 105.8542),
        floorCode: 'T1',
        bestTimes: [BestTime.morning],
      ),
      PublicViewpoint(
        id: 'vp_kinh3',
        name: 'Cầu kính nhìn giếng trời',
        point: MapPoint(lat: 21.0286, lng: 105.8543),
        floorCode: 'T3',
        bestTimes: [BestTime.afternoon],
        accessNote: 'Gần thang cuốn',
      ),
      PublicViewpoint(
        id: 'vp_nofloor',
        name: 'Cổng chính',
        point: MapPoint(lat: 21.0284, lng: 105.8541),
        bestTimes: [BestTime.sunset],
      ),
    ],
    fetchedAt: fetched,
  );
}
