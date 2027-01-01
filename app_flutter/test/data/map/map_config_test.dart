import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/map_config.dart';

void main() {
  test('empty defines give the defaults', () {
    final c = MapConfig.parse(releaseMode: true);
    expect(c.styleUrl, 'assets/map/style.json');
    expect(c.offlineStyleUrl, 'https://tiles.openfreemap.org/styles/liberty');
    expect(
      c.demTileUrl,
      'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png',
    );
  });

  test('offline regions follow a style given at build time', () {
    final c = MapConfig.parse(style: 'https://x/style.json', releaseMode: true);
    expect(c.offlineStyleUrl, 'https://x/style.json');
  });

  test('release mode refuses http', () {
    expect(
      () => MapConfig.parse(style: 'http://x', releaseMode: true),
      throwsArgumentError,
    );
    expect(
      () => MapConfig.parse(dem: 'http://x/{z}/{x}/{y}.png', releaseMode: true),
      throwsArgumentError,
    );
    expect(
      MapConfig.parse(style: 'http://x', releaseMode: false).styleUrl,
      'http://x',
    );
  });

  test('the DEM template needs {z}/{x}/{y}', () {
    expect(
      () => MapConfig.parse(dem: 'https://x/{z}/{x}.png', releaseMode: false),
      throwsArgumentError,
    );
  });

  test('3D buildings are off until a build names their folder', () {
    expect(MapConfig.parse(releaseMode: true).buildingsUrl, isEmpty);
    final c = MapConfig.parse(buildings: 'https://x/map3d/', releaseMode: true);
    expect(c.buildingsUrl, 'https://x/map3d');
    expect(c.offlineStyleUrl, 'https://x/map3d/offline-style.json');
    expect(
      () => MapConfig.parse(buildings: 'http://x', releaseMode: true),
      throwsArgumentError,
    );
  });
}
