import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/spots/spot_screen.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/features/viewpoints/viewpoints_block.dart';

import '../../support/discovery_world.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

Spot _spot(String id) => Spot(
  id: id,
  name: 'Điểm $id',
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
  tips: const ['Lên chuyến cáp đầu tiên.'],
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

class _Host {
  _Host(this.world, {this.spotId = 's1'});
  final ViewpointsWorld world;
  final String spotId;
  final visited = <String>[];

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ViewpointsBlock(
                spot: _spot(spotId),
                fallback: const Text('STATIC-ROW'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/spots/:id/map',
          builder: (_, state) {
            visited.add(state.uri.toString());
            return const Text('MAP-SCREEN');
          },
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(router: router, overrides: world.overrides),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('with approved viewpoints the block replaces the static map', (
    tester,
  ) async {
    final h = _Host(ViewpointsWorld());
    await h.pump(tester);
    expect(find.text('Chỗ đứng chụp đẹp'), findsOneWidget);
    expect(find.text('8 chỗ'), findsOneWidget);
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
    expect(find.text('© OpenStreetMap'), findsOneWidget);
    expect(find.text('Xem bản đồ'), findsOneWidget);
    expect(find.text('STATIC-ROW'), findsNothing);
    expect(
      find.byKey(const Key('vp-card-${ViewpointsWorld.caoVangId}')),
      findsOneWidget,
    );
    expect(find.text('1.411 m · Bình minh'), findsOneWidget);
    expect(find.text('Cầu Vàng · đầu cầu phía tây'), findsOneWidget);
    expect(h.world.map.sceneInteractive, isFalse);
    expect(h.world.map.lastScene.pins, hasLength(8));
  });

  testWidgets('cards follow D13 order', (tester) async {
    final h = _Host(ViewpointsWorld());
    await h.pump(tester);
    final all = ViewpointsWorld.baNa();
    final ordered = orderViewpoints(all.viewpoints, const []);
    expect(ordered.first.id, ViewpointsWorld.caoVangId);
    expect(ordered[1].id, 'vp_linhphong');
    expect(ordered[2].id, 'vp_saintdenis');
    double left(String id) =>
        tester.getTopLeft(find.byKey(Key('vp-card-$id'))).dx;
    expect(left(ordered[0].id), lessThan(left(ordered[1].id)));
    expect(left(ordered[1].id), lessThan(left(ordered[2].id)));
  });

  testWidgets(
    'without pinnedRank in the payload the cards fall back to elevation order',
    (tester) async {
      final w = ViewpointsWorld();
      final base = ViewpointsWorld.baNa();
      w.repo.spots['s1'] = SpotViewpoints(
        layout: base.layout,
        fetchedAt: base.fetchedAt,
        viewpoints: [
          for (final v in base.viewpoints)
            PublicViewpoint(
              id: v.id,
              name: v.name,
              shortName: v.shortName,
              point: v.point,
              elevationM: v.elevationM,
              zoneId: v.zoneId,
              bestTimes: v.bestTimes,
              photos: v.photos,
            ),
        ],
      );
      final h = _Host(w);
      await h.pump(tester);
      double left(String id) =>
          tester.getTopLeft(find.byKey(Key('vp-card-$id'))).dx;
      expect(left('vp_linhphong'), lessThan(left('vp_saintdenis')));
      expect(left('vp_saintdenis'), lessThan(left('vp_phap')));
      expect(
        find.byKey(const Key('vp-card-${ViewpointsWorld.caoVangId}')),
        findsNothing,
      );
    },
  );

  testWidgets('indoor card shows "Tầng 3 · Chiều"', (tester) async {
    final h = _Host(ViewpointsWorld(), spotId: 's2');
    await h.pump(tester);
    expect(find.text('Tầng 3 · Chiều'), findsOneWidget);
  });

  testWidgets('zero viewpoints keeps the static row and Chỉ đường', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.bare();
    final h = _Host(w);
    await h.pump(tester);
    expect(find.text('STATIC-ROW'), findsOneWidget);
    expect(find.text('Chỗ đứng chụp đẹp'), findsNothing);
    expect(find.text('Bản đồ địa điểm'), findsNothing);
    expect(find.byKey(const Key('fake-map')), findsNothing);
  });

  testWidgets('a spot with a border and no viewpoints shows the map, without '
      'a count or cards, and keeps the Chỉ đường row', (tester) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.withBorders(ViewpointsWorld.bare());
    final h = _Host(w);
    await h.pump(tester);
    expect(find.text('Bản đồ địa điểm'), findsOneWidget);
    expect(find.text('Chỗ đứng chụp đẹp'), findsNothing);
    expect(find.byKey(const Key('vp-count')), findsNothing);
    expect(find.text('STATIC-ROW'), findsOneWidget);
    expect(w.map.lastScene.pins, isEmpty);
    expect(w.map.lastScene.areas.map((a) => a.id), [
      'border:s1:0',
      'border:s1:1',
    ]);
    await tester.tap(find.bySemanticsLabel('Mở bản đồ địa điểm'));
    await tester.pumpAndSettle();
    expect(h.visited, ['/spots/s1/map']);
  });

  testWidgets('the mini map draws borders and paths with the viewpoints', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = ViewpointsWorld.withBorders(ViewpointsWorld.baNa());
    await _Host(w).pump(tester);
    expect(find.text('8 chỗ'), findsOneWidget);
    expect(find.text('STATIC-ROW'), findsNothing);
    expect(w.map.lastScene.areas, hasLength(2));
    expect(w.map.lastScene.lines, isNotEmpty);
    expect(w.map.lastScene.pins, hasLength(8));
  });

  testWidgets('a spot the server does not know keeps the static row', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.repo.spots['s1'] = null;
    final h = _Host(w);
    await h.pump(tester);
    expect(find.text('STATIC-ROW'), findsOneWidget);
  });

  testWidgets(
    'disabled slice keeps the static row and makes no repository call',
    (tester) async {
      final w = ViewpointsWorld(enabled: false);
      final h = _Host(w);
      await h.pump(tester);
      expect(find.text('STATIC-ROW'), findsOneWidget);
      expect(w.repo.watchCalls, 0);
    },
  );

  testWidgets('tapping a card pushes /spots/s1/map?vp=<id>', (tester) async {
    final h = _Host(ViewpointsWorld());
    await h.pump(tester);
    await tester.tap(
      find.byKey(const Key('vp-card-${ViewpointsWorld.caoVangId}')),
    );
    await tester.pumpAndSettle();
    expect(h.visited, ['/spots/s1/map?vp=${ViewpointsWorld.caoVangId}']);
  });

  for (final (name, finder) in <(String, Finder Function())>[
    ('the count', () => find.byKey(const Key('vp-count'))),
    ('the map', () => find.bySemanticsLabel('Mở bản đồ chỗ đứng')),
    ('Xem bản đồ', () => find.text('Xem bản đồ')),
  ]) {
    testWidgets('tapping $name pushes /spots/s1/map', (tester) async {
      final h = _Host(ViewpointsWorld());
      await h.pump(tester);
      await tester.tap(finder());
      await tester.pumpAndSettle();
      expect(h.visited, ['/spots/s1/map']);
    });
  }

  testWidgets('a realtime push updates the count', (tester) async {
    final h = _Host(ViewpointsWorld());
    await h.pump(tester);
    final base = ViewpointsWorld.baNa();
    h.world.repo.push(
      's1',
      SpotViewpoints(
        layout: base.layout,
        fetchedAt: base.fetchedAt,
        viewpoints: [
          ...base.viewpoints,
          PublicViewpoint(
            id: 'vp_new',
            name: 'Mới',
            point: base.viewpoints.first.point,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('9 chỗ'), findsOneWidget);
  });

  testWidgets('addAction shows next to the count', (tester) async {
    final w = ViewpointsWorld();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      screenApp(
        overrides: w.overrides,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ViewpointsBlock(
              spot: _spot('s1'),
              fallback: const SizedBox(),
              addAction: const Text('ADD'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ADD'), findsOneWidget);
  });

  testWidgets(
    'mock parity: after Mẹo chụp, before Thợ nhận chụp ở đây; map is 132 high',
    (tester) async {
      final dw = DiscoveryWorld(clock: () => DateTime.utc(2026, 10, 15, 7));
      await dw.init();
      final spots = FakeSpotRepository()..seedSpot(_spot('s1'));
      final w = ViewpointsWorld();
      final router = GoRouter(
        initialLocation: '/spots/s1',
        routes: [
          GoRoute(
            path: '/spots/:spotId',
            builder: (_, s) => SpotScreen(spotId: s.pathParameters['spotId']!),
          ),
        ],
      );
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        screenRouterApp(
          router: router,
          overrides: [
            ...dw.overrides,
            spotRepositoryProvider.overrideWithValue(spots),
            ...w.withoutLocation,
          ],
        ),
      );
      await tester.pumpAndSettle();
      final tips = tester.getTopLeft(find.text('Mẹo chụp')).dy;
      final block = tester.getTopLeft(find.text('Chỗ đứng chụp đẹp')).dy;
      final providers = tester.getTopLeft(find.text('Thợ nhận chụp ở đây')).dy;
      expect(tips, lessThan(block));
      expect(block, lessThan(providers));
      expect(
        tester.getSize(find.byKey(const Key('fake-map'))).height,
        closeTo(132, 1),
      );
      expect(find.text('Chỉ đường'), findsNothing);
    },
  );
}
