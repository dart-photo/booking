import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_paths.dart';

SpotPath _path(String id, String? vp, {String name = 'A → B'}) => SpotPath(
  id: id,
  name: name,
  line: const [MapPoint(lat: 1, lng: 1), MapPoint(lat: 1, lng: 1.0001)],
  viewpointId: vp,
);

const _vp = PublicViewpoint(
  id: 'v1',
  name: 'V',
  point: MapPoint(lat: 1, lng: 1.0001),
);

void main() {
  test('pathTo picks the first path linked to the viewpoint', () {
    final paths = [_path('p0', 'other'), _path('p1', 'v1'), _path('p2', 'v1')];
    expect(pathTo(_vp, paths)?.id, 'p1');
  });

  test('pathTo ignores a path that only ends near the viewpoint', () {
    expect(pathTo(_vp, [_path('p0', null)]), isNull);
    expect(pathTo(_vp, [_path('p0', 'other')]), isNull);
    expect(pathTo(_vp, const []), isNull);
  });

  test('walkMinutes follows D15: 517 m up 95 m is 17 minutes', () {
    const p = PathProfile(samples: [], lengthM: 517, ascentM: 95, descentM: 14);
    expect(walkMinutes(p), 17);
  });

  test('deviceMapsUri names the destination', () {
    expect(
      deviceMapsUri(const MapPoint(lat: 16, lng: 108)).toString(),
      'https://www.google.com/maps/dir/?api=1&destination=16.0,108.0',
    );
  });

  test('pathStartName is the text before the arrow', () {
    expect(
      pathStartName(_path('p', null, name: 'Ga cáp treo → Cầu Vàng')),
      'Ga cáp treo',
    );
    expect(pathStartName(_path('p', null, name: 'Lối vào')), 'Lối vào');
  });
}
