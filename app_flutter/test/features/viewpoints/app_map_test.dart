import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/map/map_config.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';

import '../../support/fake_map_engine.dart';
import '../../support/screen_host.dart';

const _initial = GeoBounds(west: 108, south: 16, east: 108.01, north: 16.01);

Widget _host(FakeMapEngine engine, AppMap map) => screenApp(
  overrides: [mapEngineProvider.overrideWithValue(engine)],
  home: Scaffold(body: SizedBox(width: 390, height: 844, child: map)),
);

void main() {
  for (final (credit, text) in [
    (MapCredit.short, '© OpenStreetMap'),
    (MapCredit.base, '© OpenStreetMap · OpenFreeMap'),
    (MapCredit.terrain, '© OpenStreetMap · OpenFreeMap · độ cao Terrarium'),
  ]) {
    testWidgets('every AppMap shows its attribution line: $credit', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        _host(
          FakeMapEngine(),
          AppMap(scene: const MapScene(), initial: _initial, credit: credit),
        ),
      );
      final line = find.byKey(const Key('map-attribution'));
      expect(
        find.descendant(of: line, matching: find.text(text)),
        findsOneWidget,
      );
      final map = t.getRect(find.byKey(const Key('fake-map')));
      expect(map.overlaps(t.getRect(line)), isTrue);
    });
  }

  testWidgets('tapping the credit opens the full credits', (t) async {
    await t.pumpWidget(
      _host(
        FakeMapEngine(),
        const AppMap(
          scene: MapScene(),
          initial: _initial,
          credit: MapCredit.base,
          fullCredit: 'Độ cao: AWS Terrain Tiles',
        ),
      ),
    );
    await t.tap(find.byKey(const Key('map-attribution')));
    await t.pumpAndSettle();
    expect(
      find.text('Bản đồ © OpenStreetMap contributors, nền OpenFreeMap'),
      findsOneWidget,
    );
    expect(find.text('Độ cao: AWS Terrain Tiles'), findsOneWidget);
  });

  testWidgets('the full credits name the 3D sources only when they are drawn', (
    t,
  ) async {
    Finder sources() => find.textContaining('Google Open Buildings');
    const map = AppMap(
      scene: MapScene(),
      initial: _initial,
      credit: MapCredit.base,
    );
    await t.pumpWidget(_host(FakeMapEngine(), map));
    await t.tap(find.byKey(const Key('map-attribution')));
    await t.pumpAndSettle();
    expect(sources(), findsNothing);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      screenApp(
        overrides: [
          mapEngineProvider.overrideWithValue(FakeMapEngine()),
          mapConfigProvider.overrideWithValue(
            MapConfig.parse(buildings: 'https://x', releaseMode: true),
          ),
        ],
        home: const Scaffold(
          body: SizedBox(width: 390, height: 844, child: map),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('map-attribution')));
    await t.pumpAndSettle();
    expect(sources(), findsOneWidget);
  });

  testWidgets('the scene and initial bounds reach the engine unchanged', (
    t,
  ) async {
    final engine = FakeMapEngine();
    const scene = MapScene(clusterPins: true, tilted: true);
    await t.pumpWidget(
      _host(
        engine,
        const AppMap(scene: scene, initial: _initial, credit: MapCredit.short),
      ),
    );
    expect(identical(engine.lastScene, scene), isTrue);
    expect(engine.sceneInitial, _initial);
  });

  testWidgets('onTap receives PinTapped from the engine', (t) async {
    final engine = FakeMapEngine();
    MapTap? got;
    await t.pumpWidget(
      _host(
        engine,
        AppMap(
          scene: const MapScene(),
          initial: _initial,
          credit: MapCredit.short,
          onTap: (tap) => got = tap,
        ),
      ),
    );
    engine.tapScene(const PinTapped('vp1'));
    expect(got, isA<PinTapped>().having((p) => p.pinId, 'pinId', 'vp1'));
  });
}
