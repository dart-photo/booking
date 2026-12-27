import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_screen.dart';

import '../../support/fake_consent_repository.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/fake_walk_collector.dart';
import '../../support/nav_world.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

Spot _spot(String id, String name) => Spot(
  id: id,
  name: name,
  city: 'Đà Nẵng',
  areaCode: 'dn',
  lat: 15.9979,
  lng: 107.9877,
  radiusM: 1000,
  cover: null,
  pinned: false,
  hidden: false,
  archived: false,
  description: 'Mô tả.',
  tips: const [],
  seasonMonths: const [],
  stats: const SpotStats(
    posts14d: 0,
    events: 0,
    bookings14d: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
  ),
);

class _Stream implements ViewpointsRepository {
  final c = StreamController<SpotViewpoints?>();
  @override
  Stream<SpotViewpoints?> watchSpot(String spotId) => c.stream;
  @override
  Future<String?> spotAt(MapPoint at) async => null;
}

Future<ViewpointsWorld> _pump(
  WidgetTester tester, {
  String spotId = 's1',
  String? vp,
  bool navigate = false,
  bool spotFound = true,
  FakeCompass? compass,
  FakeExternalLauncher? launcher,
  ViewpointsWorld? world,
  ViewpointsRepository? repo,
  bool settle = true,
  Size size = const Size(390, 844),
  double textScale = 1.0,
  Brightness brightness = Brightness.dark,
  List<Override> extra = const [],
}) async {
  final w = world ?? ViewpointsWorld();
  final spots = FakeSpotRepository();
  if (spotFound) {
    spots
      ..seedSpot(_spot('s1', 'Bà Nà Hills'))
      ..seedSpot(_spot('s2', 'Aeon Mall Long Biên'));
  }
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ViewpointMapScreen(
          spotId: spotId,
          focusViewpointId: vp,
          navigate: navigate,
        ),
      ),
      GoRoute(
        path: '/settings/privacy',
        builder: (_, _) => const Scaffold(body: Text('privacy')),
      ),
    ],
  );
  await tester.pumpWidget(
    screenRouterApp(
      router: router,
      textScale: textScale,
      brightness: brightness,
      overrides: [
        // ViewpointsWorld already overrides the repository; a second override
        // of the same provider makes ProviderScope throw.
        ...(repo == null
            ? w.overrides
            : <Override>[
                viewpointsEnabledProvider.overrideWithValue(w.enabled),
                viewpointsRepositoryProvider.overrideWithValue(repo),
                mapEngineProvider.overrideWithValue(w.map),
                locationRepositoryProvider.overrideWithValue(w.location),
              ]),
        spotRepositoryProvider.overrideWithValue(spots),
        compassProvider.overrideWithValue(compass ?? FakeCompass()),
        externalLauncherProvider.overrideWithValue(
          launcher ?? FakeExternalLauncher(),
        ),
        ...extra,
      ],
    ),
  );
  // The loading skeleton shimmers forever, so a screen still waiting for
  // its stream must not be settled.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return w;
}

bool _selected(WidgetTester tester, String label) =>
    tester.widget<AppChip>(find.widgetWithText(AppChip, label)).selected;

ViewpointsWorld _granted() =>
    ViewpointsWorld()..location.status = LocationPermissionStatus.granted;

/// The next position, shown (the screen takes one a second).
Future<void> _walk(
  WidgetTester tester,
  ViewpointsWorld w,
  MapPoint at, {
  double accuracyM = 5,
}) async {
  w.location.emit(navFix(at, accuracyM: accuracyM));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

ScenePin? _mePin(ViewpointsWorld w) => w.map.lastScene.gpsPins.firstOrNull;

bool _followed(WidgetTester tester) => tester
    .widget<MapRoundButton>(find.byKey(const Key('vp-my-location')))
    .selected;

List<String> _rowIds(WidgetTester tester) => [
  for (final w in tester.widgetList(
    find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('vp-row-'),
    ),
  ))
    (w.key! as ValueKey<String>).value,
];

void main() {
  testWidgets('mock parity S29.07', (tester) async {
    final w = await _pump(tester);
    expect(find.text('Bà Nà Hills'), findsOneWidget);
    expect(find.text('· 8 chỗ đứng'), findsOneWidget);
    for (final z in [
      'Tất cả',
      'Cầu Vàng · Debay',
      'Tâm linh',
      'Làng Pháp',
      'Fantasy Park',
      'Đỉnh Linh Phong',
    ]) {
      expect(find.widgetWithText(AppChip, z), findsOneWidget, reason: z);
    }
    expect(
      find.text('© OpenStreetMap · OpenFreeMap · độ cao Terrarium'),
      findsOneWidget,
    );
    expect(find.text('8 chỗ đứng'), findsOneWidget);
    expect(find.text('1.387–1.488 m'), findsOneWidget);
    expect(_selected(tester, 'Cao nhất'), isTrue);
    expect(_selected(tester, 'Gần tôi'), isFalse);
    expect(find.widgetWithText(AppChip, 'Đẹp lúc này'), findsOneWidget);
    expect(w.map.lastScene.clusterPins, isTrue);
    expect(find.byKey(const Key('vp-floor-rail')), findsNothing);
  });

  testWidgets('the first row is the highest', (tester) async {
    await _pump(tester);
    expect(find.text('Linh Phong Bảo Tháp'), findsOneWidget);
    expect(find.text('Đỉnh Linh Phong · Hoàng hôn'), findsOneWidget);
    expect(find.text('1.488 m'), findsOneWidget);
    double top(String id) =>
        tester.getTopLeft(find.byKey(Key('vp-row-$id'))).dy;
    expect(top('vp_linhphong'), lessThan(top('vp_saintdenis')));
  });

  testWidgets('tapping a zone chip filters the engine scene', (tester) async {
    final w = await _pump(tester);
    expect(w.map.lastScene.pins, hasLength(8));
    // The zone chips scroll sideways; "Tâm linh" starts past the edge.
    await tester.ensureVisible(find.widgetWithText(AppChip, 'Tâm linh'));
    await tester.tap(find.widgetWithText(AppChip, 'Tâm linh'));
    await tester.pumpAndSettle();
    expect(w.map.lastScene.pins, hasLength(2));
    expect(find.text('2 chỗ đứng'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(AppChip, 'Tất cả'));
    await tester.tap(find.widgetWithText(AppChip, 'Tất cả'));
    await tester.pumpAndSettle();
    expect(w.map.lastScene.pins, hasLength(8));
  });

  testWidgets('PinTapped opens the S29.08 sheet', (tester) async {
    final w = await _pump(tester);
    w.map.tapScene(const PinTapped('vp_linhphong'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-sheet')), findsOneWidget);
  });

  testWidgets('tapping a row opens the sheet', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('vp-row-vp_linhphong')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-sheet')), findsOneWidget);
  });

  testWidgets('ClusterTapped zooms in', (tester) async {
    final w = await _pump(tester);
    w.map.tapScene(const ClusterTapped(MapPoint(lat: 1, lng: 2)));
    await tester.pump();
    expect(w.map.controllerCalls, contains('zoomIn:1.0,2.0'));
  });

  testWidgets('the 3D button tilts', (tester) async {
    final w = await _pump(tester);
    expect(find.byTooltip('Xem 3D'), findsOneWidget);
    await tester.tap(find.byKey(const Key('vp-tilt')));
    await tester.pumpAndSettle();
    expect(w.map.controllerCalls, contains('setTilted:true'));
    expect(w.map.lastScene.tilted, isTrue);
    await tester.tap(find.byKey(const Key('vp-tilt')));
    await tester.pumpAndSettle();
    expect(w.map.controllerCalls.last, 'setTilted:false');
    expect(w.map.lastScene.tilted, isFalse);
  });

  testWidgets('?vp=<id> opens its sheet', (tester) async {
    await _pump(tester, vp: 'vp_saintdenis');
    expect(find.byKey(const Key('vp-sheet')), findsOneWidget);
  });

  testWidgets('mock parity S29.07-floors', (tester) async {
    final w = await _pump(tester, spotId: 's2');
    expect(find.text('Aeon Mall Long Biên'), findsOneWidget);
    expect(find.text('· Tầng 3'), findsOneWidget);
    final rail = find.byKey(const Key('vp-floor-rail'));
    expect(rail, findsOneWidget);
    final labels = tester
        .widgetList<Text>(
          find.descendant(of: rail, matching: find.byType(Text)),
        )
        .map((t) => t.data)
        .toList();
    expect(labels, ['ST', 'T3', 'T2', 'T1', 'B1', 'Tất cả']);
    expect(
      tester
          .widget<Semantics>(
            find.descendant(
              of: find.byKey(const Key('floor-T3')),
              matching: find.byWidgetPredicate(
                (w) => w is Semantics && w.properties.button == true,
              ),
            ),
          )
          .properties
          .selected,
      isTrue,
    );
    expect(find.text('Tầng 3 · 1 chỗ đứng'), findsOneWidget);
    expect(find.text('3 chỗ ở cả toà'), findsOneWidget);
    expect(find.text('Cầu kính nhìn giếng trời'), findsOneWidget);
    expect(find.text('Gần thang cuốn · Chiều'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('vp-row-vp_kinh3')),
        matching: find.text('T3'),
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(AppChip, 'Tất cả'), findsNothing);
    expect(w.map.lastScene.areas, isEmpty);
  });

  testWidgets('tapping a dimmed pin switches floor', (tester) async {
    final w = await _pump(tester, spotId: 's2');
    w.map.tapScene(const PinTapped('vp_t1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-sheet')), findsNothing);
    expect(find.text('· Tầng 1'), findsOneWidget);
    expect(find.text('Tầng 1 · 1 chỗ đứng'), findsOneWidget);
    final t1 = w.map.lastScene.pins.firstWhere((p) => p.id == 'vp_t1');
    expect(t1.style, PinStyle.normal);
  });

  testWidgets('the rail switches floor and shows all', (tester) async {
    final w = await _pump(tester, spotId: 's2');
    await tester.tap(find.byKey(const Key('floor-all')));
    await tester.pumpAndSettle();
    expect(find.text('3 chỗ đứng'), findsOneWidget);
    expect(
      w.map.lastScene.pins.every((p) => p.style == PinStyle.normal),
      isTrue,
    );
  });

  testWidgets('"Gần tôi" without permission shows the location prompt card', (
    tester,
  ) async {
    final w = await _pump(tester);
    expect(find.byType(LocationPromptCard), findsNothing);
    await tester.tap(find.widgetWithText(AppChip, 'Gần tôi'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPromptCard), findsOneWidget);
    expect(w.location.requestCalls, 0);
  });

  testWidgets('allowing the location sorts by distance', (tester) async {
    final w = ViewpointsWorld();
    w.location.position = (lat: 15.9949, lng: 107.9867); // by Saint Denis
    await _pump(tester, world: w);
    await tester.tap(find.widgetWithText(AppChip, 'Gần tôi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('location-allow')));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPromptCard), findsNothing);
    expect(_selected(tester, 'Gần tôi'), isTrue);
    // The far rows are below the collapsed sheet and not built; the nearest
    // one leads the list.
    expect(_rowIds(tester).first, 'vp-row-vp_saintdenis');
  });

  testWidgets('"Gần tôi" with permission sorts at once', (tester) async {
    final w = ViewpointsWorld();
    w.location
      ..status = LocationPermissionStatus.granted
      ..position = (lat: 15.9949, lng: 107.9867);
    await _pump(tester, world: w);
    await tester.tap(find.widgetWithText(AppChip, 'Gần tôi'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPromptCard), findsNothing);
    expect(_selected(tester, 'Gần tôi'), isTrue);
  });

  testWidgets('"Vị trí của tôi" follows the user until they move the map', (
    tester,
  ) async {
    final w = _granted();
    await _pump(tester, world: w);
    expect(find.byTooltip('Vị trí của tôi'), findsOneWidget);
    expect(_followed(tester), isFalse);
    expect(w.location.watchCalls, 0);
    await tester.tap(find.byKey(const Key('vp-my-location')));
    await tester.pumpAndSettle();
    expect(w.location.watchCalls, 1);
    expect(_followed(tester), isTrue);

    // The first position is framed, the next ones only pan: the zoom stays.
    await _walk(tester, w, navPoint(east: 10));
    expect(w.map.moves, hasLength(1));
    expect(w.map.pans, isEmpty);
    expect(_mePin(w)!.at, navPoint(east: 10));
    await _walk(tester, w, navPoint(east: 30));
    expect(w.map.moves, hasLength(1));
    expect(w.map.pans, [navPoint(east: 30)]);

    w.map.dragScene();
    await tester.pumpAndSettle();
    expect(_followed(tester), isFalse);
    await _walk(tester, w, navPoint(east: 60));
    expect(w.map.pans, hasLength(1));
    expect(_mePin(w)!.at, navPoint(east: 60));

    await tester.tap(find.byKey(const Key('vp-my-location')));
    await tester.pumpAndSettle();
    expect(_followed(tester), isTrue);
    expect(w.map.moves, hasLength(2));
    expect(w.location.watchCalls, 1);
    // The list keeps its order: only "Gần tôi" sorts.
    expect(_selected(tester, 'Cao nhất'), isTrue);
  });

  testWidgets('"Vị trí của tôi" without permission asks first', (tester) async {
    final w = await _pump(tester);
    await tester.tap(find.byKey(const Key('vp-my-location')));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPromptCard), findsOneWidget);
    expect(w.map.controllerCalls, isNot(contains('move')));
  });

  testWidgets('offline shows the last list and Đang ngoại tuyến', (
    tester,
  ) async {
    final repo = _Stream();
    // close() completes only once a listener takes the done event; awaiting
    // it in a tear-down hangs the run when nothing is listening.
    addTearDown(() => unawaited(repo.c.close()));
    await _pump(tester, repo: repo, settle: false);
    repo.c.add(ViewpointsWorld.baNa().copyWith(fromDisk: true));
    await tester.pumpAndSettle();
    expect(find.text('Đang ngoại tuyến'), findsNothing);
    repo.c.addError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Đang ngoại tuyến'), findsOneWidget);
    expect(find.text('8 chỗ đứng'), findsOneWidget);
    expect(find.text('Linh Phong Bảo Tháp'), findsOneWidget);
  });

  testWidgets('the offline strip leaves the attribution line visible', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.baNa().copyWith(fromDisk: true);
    await _pump(tester, world: w);
    await tester.pump(const Duration(seconds: 3));
    final strip = tester.getRect(find.byKey(const Key('vp-offline')));
    final credit = tester.getRect(find.byKey(const Key('map-attribution')));
    expect(strip.overlaps(credit), isFalse);
  });

  testWidgets('the location prompt leaves the attribution line visible', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.widgetWithText(AppChip, 'Gần tôi'));
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(LocationPromptCard));
    final credit = tester.getRect(find.byKey(const Key('map-attribution')));
    expect(card.overlaps(credit), isFalse);
  });

  testWidgets('?vp= missing from the disk copy opens once the fresh copy has '
      'it', (tester) async {
    final repo = _Stream();
    addTearDown(() => unawaited(repo.c.close()));
    await _pump(tester, repo: repo, vp: 'vp_saintdenis', settle: false);
    final full = ViewpointsWorld.baNa();
    repo.c.add(
      SpotViewpoints(
        layout: full.layout,
        viewpoints: [
          for (final v in full.viewpoints)
            if (v.id != 'vp_saintdenis') v,
        ],
        fetchedAt: full.fetchedAt,
        fromDisk: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-sheet')), findsNothing);
    repo.c.add(full);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-sheet')), findsOneWidget);
  });

  testWidgets('a disk copy that stays shows Đang ngoại tuyến after a while', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.baNa().copyWith(fromDisk: true);
    await _pump(tester, world: w);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Đang ngoại tuyến'), findsOneWidget);
  });

  testWidgets('a fresh copy shows no offline strip', (tester) async {
    await _pump(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Đang ngoại tuyến'), findsNothing);
  });

  testWidgets('opens on the border bounds with no viewpoints and says there '
      'are none yet', (tester) async {
    final w = ViewpointsWorld();
    final data = ViewpointsWorld.withBorders(ViewpointsWorld.bare());
    w.repo.spots['s1'] = data;
    await _pump(tester, world: w);
    expect(w.map.sceneInitial, shapeBounds(data));
    expect(w.map.lastScene.areas.take(2).map((a) => a.id), [
      'border:s1:0',
      'border:s1:1',
    ]);
    expect(find.text('Điểm này chưa có chỗ đứng nào'), findsOneWidget);
    expect(find.text('· 0 chỗ đứng'), findsNothing);
    expect(find.widgetWithText(AppChip, 'Cao nhất'), findsNothing);
    expect(find.byKey(const Key('vp-paths')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mock parity S29.07-bare: the map still opens', (tester) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.bare();
    await _pump(tester, world: w);
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
    expect(w.map.sceneInitial, GeoBounds.around(navCenter, 1000));
    expect(w.map.lastScene.circles.single.radiusM, 1000);
    expect(w.map.lastScene.circles.single.center, navCenter);
    expect(w.map.lastScene.pins.single.at, navCenter);
    expect(find.text('Bà Nà Hills'), findsWidgets);
    expect(find.byKey(const Key('vp-navigate')), findsOneWidget);
    expect(w.location.watchCalls, 0);
    expect(w.location.requestCalls, 0);
  });

  testWidgets('nothing to draw and no spot either: the empty text, no map', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.bare();
    await _pump(tester, world: w, spotFound: false);
    expect(find.text('Điểm này chưa có chỗ đứng nào'), findsOneWidget);
    expect(find.byKey(const Key('fake-map')), findsNothing);
  });

  testWidgets('"Đường đi bộ" hides and shows the paths', (tester) async {
    final w = await _pump(tester);
    expect(_selected(tester, 'Đường đi bộ'), isTrue);
    expect(w.map.lastScene.lines, isNotEmpty);
    await tester.tap(find.byKey(const Key('vp-paths')));
    await tester.pumpAndSettle();
    expect(w.map.lastScene.lines, isEmpty);
    expect(w.map.lastScene.pins, hasLength(8));
    await tester.tap(find.byKey(const Key('vp-paths')));
    await tester.pumpAndSettle();
    expect(w.map.lastScene.lines, isNotEmpty);
  });

  testWidgets('the overview button frames the whole spot again', (
    tester,
  ) async {
    final w = await _pump(tester);
    w.map.controllerCalls.clear();
    await tester.tap(find.byTooltip('Về toàn cảnh địa điểm'));
    await tester.pumpAndSettle();
    expect(w.map.controllerCalls, ['fit']);
  });

  testWidgets('a collector still sees borders and paths', (tester) async {
    final w = ViewpointsWorld()..asCreator();
    w.repo.spots['s1'] = ViewpointsWorld.withBorders(ViewpointsWorld.baNa());
    await _pump(tester, world: w);
    expect(w.map.lastScene.areas.first.id, 'border:s1:0');
    expect(w.map.lastScene.lines, isNotEmpty);
  });

  testWidgets('borders and paths fit 320 dp at text scale 1.3, light', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s2'] = ViewpointsWorld.withBorders(ViewpointsWorld.aeon());
    await _pump(
      tester,
      world: w,
      spotId: 's2',
      size: const Size(320, 640),
      textScale: 1.3,
      brightness: Brightness.light,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('vp-recenter')), findsOneWidget);
  });

  testWidgets('customer sees no internal element', (tester) async {
    await _pump(tester);
    expect(find.text('Nội bộ'), findsNothing);
    expect(find.byKey(const Key('vp-add')), findsNothing);
    expect(find.byIcon(AppIcons.listAlt), findsNothing);
  });

  group('guiding', () {
    testWidgets('to a bare spot: from the button to arriving', (tester) async {
      final w = _granted();
      w.repo.spots['s1'] = ViewpointsWorld.bare();
      final compass = FakeCompass();
      await _pump(tester, world: w, compass: compass);
      await tester.tap(find.byKey(const Key('vp-navigate')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nav-panel')), findsOneWidget);
      expect(find.byKey(const Key('vp-list-empty')), findsNothing);

      await _walk(tester, w, navPoint(north: -1500));
      expect(find.text('1,5 km'), findsOneWidget);
      expect(find.text('Hướng bắc · theo đường chim bay'), findsOneWidget);
      compass.emit(90);
      await tester.pump(const Duration(seconds: 1));
      expect(_mePin(w)!.headingDeg, 90);

      await _walk(tester, w, navPoint(north: -900));
      expect(find.text('Bạn đã đến Bà Nà Hills'), findsOneWidget);
      await tester.tap(find.text('Xong'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nav-panel')), findsNothing);
      expect(_mePin(w), isNotNull);
      expect(w.location.watched, isTrue);
    });

    testWidgets('?nav=1&vp= guides to the viewpoint along its path', (
      tester,
    ) async {
      final w = _granted();
      await _pump(tester, world: w, vp: 'vp_cauvang', navigate: true);
      expect(find.byKey(const Key('vp-sheet')), findsNothing);
      expect(find.byKey(const Key('nav-panel')), findsOneWidget);
      expect(find.text('Cầu Vàng · đầu cầu phía tây'), findsOneWidget);
      final start = ViewpointsWorld.baNa().layout.paths
          .firstWhere((p) => p.line.length >= 2)
          .line
          .first;
      await _walk(tester, w, start);
      expect(find.textContaining('theo đường đi bộ'), findsOneWidget);
    });

    testWidgets('?nav=1 without permission: the card first, nothing asked', (
      tester,
    ) async {
      final w = await _pump(tester, navigate: true);
      expect(find.byType(LocationPromptCard), findsOneWidget);
      expect(w.location.requestCalls, 0);
      expect(w.location.watchCalls, 0);
      await tester.tap(find.byKey(const Key('location-allow')));
      await tester.pumpAndSettle();
      expect(find.byType(LocationPromptCard), findsNothing);
      expect(w.location.watchCalls, 1);
    });

    testWidgets('Dừng dẫn đường stops the position and the compass', (
      tester,
    ) async {
      final w = _granted();
      final compass = FakeCompass();
      await _pump(tester, world: w, compass: compass, navigate: true);
      await _walk(tester, w, navPoint(north: -1500));
      expect(w.location.watched, isTrue);
      expect(compass.listened, isTrue);
      await tester.tap(find.text('Dừng dẫn đường'));
      await tester.pumpAndSettle();
      expect(w.location.watched, isFalse);
      expect(compass.listened, isFalse);
      expect(_mePin(w), isNull);
      expect(find.byKey(const Key('vp-row-vp_linhphong')), findsOneWidget);
    });

    testWidgets('Google Maps from the panel', (tester) async {
      final launcher = FakeExternalLauncher();
      final w = _granted();
      await _pump(tester, world: w, launcher: launcher, navigate: true);
      await _walk(tester, w, navPoint(north: -18000));
      // Far away both ends are framed.
      expect(w.map.controllerCalls, contains('fit'));
      await tester.tap(find.text('Mở Google Maps'));
      await tester.pumpAndSettle();
      expect(
        launcher.opened.single.toString(),
        'https://www.google.com/maps/dir/?api=1&destination=15.9979,107.9877',
      );
    });

    testWidgets('only an approximate position: the distance, no direction', (
      tester,
    ) async {
      final w = _granted();
      w.location
        ..preciseNow = false
        ..preciseAfterAsk = false;
      await _pump(tester, world: w, navigate: true);
      await _walk(tester, w, navPoint(north: -1500), accuracyM: 3000);
      expect(find.textContaining('Vị trí gần đúng'), findsOneWidget);
      expect(find.byKey(const Key('nav-arrow')), findsNothing);
    });

    testWidgets('a collector is not guided', (tester) async {
      final w = _granted()..asCreator();
      await _pump(tester, world: w, navigate: true);
      expect(find.byKey(const Key('nav-panel')), findsNothing);
      expect(w.location.watched, isFalse);
    });

    for (final brightness in Brightness.values) {
      for (final spotId in ['s1', 's2']) {
        testWidgets('$spotId fits 320 dp at 1.3, ${brightness.name}', (
          tester,
        ) async {
          final w = _granted();
          w.repo.spots['s1'] = ViewpointsWorld.bare();
          await _pump(
            tester,
            world: w,
            spotId: spotId,
            size: const Size(320, 640),
            textScale: 1.3,
            brightness: brightness,
          );
          expect(tester.takeException(), isNull);
          await tester.tap(find.byKey(const Key('vp-my-location')));
          await tester.pumpAndSettle();
          await _walk(tester, w, navPoint(north: -1500));
          expect(tester.takeException(), isNull);
        });
      }
      testWidgets('the panel fits 320 dp at 1.3, ${brightness.name}', (
        tester,
      ) async {
        final w = _granted();
        await _pump(
          tester,
          world: w,
          navigate: true,
          size: const Size(320, 640),
          textScale: 1.3,
          brightness: brightness,
        );
        for (final north in [-18000.0, -1500.0, 0.0]) {
          await _walk(tester, w, navPoint(north: north));
          expect(tester.takeException(), isNull, reason: '$north');
        }
        expect(find.textContaining('Bạn đã đến'), findsOneWidget);
      });
    }
  });

  group('keeping the walk (be#226)', () {
    const title = 'Góp đường đi khi dùng bản đồ?';
    final chip = find.byKey(const Key('walk-collect'));
    final locate = find.byKey(const Key('vp-my-location'));
    late FakeWalks walks;

    setUp(() => walks = FakeWalks());

    Future<ViewpointsWorld> pump(
      WidgetTester tester, {
      bool enabled = true,
      bool navigate = false,
      ViewpointsWorld? world,
    }) => _pump(
      tester,
      world: world,
      navigate: navigate,
      extra: [
        spotWalksEnabledProvider.overrideWithValue(enabled),
        consentRepositoryProvider.overrideWithValue(FakeConsentRepository()),
        walks.collectorOverride,
      ],
    );

    Future<void> tap(WidgetTester tester, Finder at) async {
      await tester.tap(at);
      await tester.pumpAndSettle();
    }

    testWidgets('the consent comes before the position is asked for; agreed, '
        'the walk is kept and the chip leads to the switch', (tester) async {
      final w = await pump(tester);
      await tap(tester, locate);
      expect(find.text(title), findsOneWidget);
      expect(w.location.statusCalls, 0);
      expect(w.location.requestCalls, 0);

      await tap(tester, find.byKey(const Key('walk-consent-yes')));
      expect(find.text(title), findsNothing);
      // Not allowed yet by the OS: its card, no chip.
      expect(chip, findsNothing);
      await tap(tester, find.text('Cho phép'));
      expect(w.location.watchCalls, 1);
      expect(walks.collector.feed.session, 'spot:s1');
      expect(walks.collector.feed.target?.id, 's1');
      expect(find.text('Đang góp đường đi'), findsOneWidget);
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));

      await tap(tester, chip);
      expect(find.text('privacy'), findsOneWidget);
    });

    testWidgets('refused: guided all the same, nothing kept, not asked again', (
      tester,
    ) async {
      final w = await pump(tester, navigate: true, world: _granted());
      expect(find.text(title), findsOneWidget);
      expect(w.location.watchCalls, 0);
      await tap(tester, find.byKey(const Key('walk-consent-no')));
      expect(find.text('Dừng dẫn đường'), findsOneWidget);
      expect(w.location.watchCalls, 1);
      expect(walks.collector.feeds, isEmpty);
      expect(chip, findsNothing);

      await tap(tester, find.text('Dừng dẫn đường'));
      await tap(tester, locate);
      expect(find.text(title), findsNothing);
      expect(w.location.watched, isTrue);
    });

    testWidgets('left without an answer: nothing starts, the next try asks', (
      tester,
    ) async {
      final w = await pump(tester, navigate: true, world: _granted());
      await tap(tester, find.byTooltip('Quay lại, chưa chọn'));
      expect(find.text('Dừng dẫn đường'), findsNothing);
      expect(w.location.watchCalls, 0);
      await tap(tester, locate);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('walks off: guided without a question', (tester) async {
      final w = await pump(
        tester,
        enabled: false,
        navigate: true,
        world: _granted(),
      );
      expect(find.text('Dừng dẫn đường'), findsOneWidget);
      expect(w.location.watchCalls, 1);
    });

    testWidgets('nobody signed in: guided without a question', (tester) async {
      final w = _granted();
      await w.auth.signOut();
      await pump(tester, navigate: true, world: w);
      expect(find.text('Dừng dẫn đường'), findsOneWidget);
      expect(w.location.watchCalls, 1);
      expect(walks.collector.feeds, isEmpty);
    });

    for (final brightness in Brightness.values) {
      testWidgets('the chip covers neither buttons nor the attribution at '
          '320 dp and 1.3, ${brightness.name}; off, it is gone', (
        tester,
      ) async {
        await _pump(
          tester,
          world: _granted(),
          size: const Size(320, 640),
          textScale: 1.3,
          brightness: brightness,
          extra: walks.overrides,
        );
        await tap(tester, locate);
        expect(tester.takeException(), isNull);
        final at = tester.getRect(chip);
        expect(at.right, lessThanOrEqualTo(320));
        for (final other in [
          'map-attribution',
          'vp-my-location',
          'vp-recenter',
          'vp-tilt',
        ]) {
          expect(
            at.overlaps(tester.getRect(find.byKey(Key(other)))),
            isFalse,
            reason: other,
          );
        }
        ProviderScope.containerOf(tester.element(chip))
            .read(walks.allowed.notifier)
            .set(false);
        await tester.pumpAndSettle();
        expect(find.text('Đang góp đường đi'), findsNothing);
      });
    }
  });
}
