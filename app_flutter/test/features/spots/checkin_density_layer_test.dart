// test/features/spots/checkin_density_layer_test.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/spots/spot_repository.dart';
import 'package:photobooking/data/spots/spot_shape.dart';
import 'package:photobooking/data/spots/spot_shape_tiles.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart' show SpotPath;
import 'package:photobooking/features/spots/checkin_density_analytics.dart';
import 'package:photobooking/features/spots/checkin_density_layer.dart';

import '../../support/fake_map_engine.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';

typedef _Call = ({GeoBounds bounds, double zoom, int days, bool inSeason});

/// Records every density call and answers with [answer].
class _SpyCheckins implements CheckinRepository {
  _SpyCheckins(this.answer);
  FutureOr<DensityPage> Function(_Call call) answer;
  final calls = <_Call>[];

  @override
  Future<DensityPage> density({
    required GeoBounds bounds,
    required double zoom,
    int days = 90,
    bool inSeason = false,
  }) async {
    final call = (bounds: bounds, zoom: zoom, days: days, inSeason: inSeason);
    calls.add(call);
    return answer(call);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DensityPage _cells(List<int> counts) => DensityPage(
  precision: 5,
  cells: [
    for (final (i, n) in counts.indexed)
      DensityCell(cell: 'w7uz$i', lat: 11 + i * .1, lng: 108, count: n),
  ],
  spots: const [],
);

SpotShape _shape(String id) => SpotShape(
  spotId: id,
  name: 'Nhà thờ Đức Bà',
  point: const MapPoint(lat: 10.7798, lng: 106.699),
  borders: const [
    [
      MapPoint(lat: 10.7795, lng: 106.6985),
      MapPoint(lat: 10.7795, lng: 106.6995),
      MapPoint(lat: 10.78, lng: 106.699),
    ],
  ],
  paths: [
    SpotPath(
      id: 'path-$id',
      name: 'Lối vào',
      line: const [
        MapPoint(lat: 10.779, lng: 106.698),
        MapPoint(lat: 10.7795, lng: 106.6985),
      ],
    ),
  ],
);

const _hn = GeoBounds(west: 105.7, south: 20.9, east: 106, north: 21.2);
const _hcm = GeoBounds(west: 106.6, south: 10.7, east: 106.8, north: 10.9);

void main() {
  late FakeMapEngine engine;
  late FakeSpotRepository spots;
  late List<(String, Map<String, Object>)> events;
  setUp(() {
    engine = FakeMapEngine();
    spots = FakeSpotRepository();
    events = [];
  });

  Future<GoRouter> pump(WidgetTester tester, _SpyCheckins repo) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: CheckinDensityLayer()),
        ),
        GoRoute(
          path: '/spots/:id',
          builder: (_, s) => Text('spot ${s.pathParameters['id']}'),
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          checkinRepositoryProvider.overrideWithValue(repo),
          mapEngineProvider.overrideWithValue(engine),
          spotRepositoryProvider.overrideWithValue(spots),
          checkinDensityAnalyticsProvider.overrideWithValue(
            (name, params) => events.add((name, params)),
          ),
        ],
      ),
    );
    await tester.pump();
    return router;
  }

  Future<void> settleDebounce(WidgetTester tester) async {
    await tester.pump(checkinDensityDebounce);
    await tester.pump();
  }

  testWidgets('moves within 300 ms of each other make one request, for the last viewport', (tester) async {
    final repo = _SpyCheckins((_) => _cells([3]));
    await pump(tester, repo);
    engine.idle(const MapViewport(bounds: _hn, zoom: 9));
    await tester.pump(const Duration(milliseconds: 300));
    engine.idle(const MapViewport(bounds: _hcm, zoom: 14.2));
    await tester.pump(const Duration(milliseconds: 300));
    engine.idle(const MapViewport(bounds: _hcm, zoom: 15));
    await tester.pump(const Duration(milliseconds: 300));
    expect(repo.calls, isEmpty);
    await settleDebounce(tester);
    expect(repo.calls, hasLength(1));
    expect(repo.calls.single.bounds, _hcm);
    expect(repo.calls.single.zoom, 15);
    expect((repo.calls.single.days, repo.calls.single.inSeason), (90, false));
  });

  testWidgets('counts become log(1 + n) weights; the scale is the page maximum, so the top stays full at any zoom', (tester) async {
    final repo = _SpyCheckins(
      (c) => c.zoom < 10 ? _cells([37, 3]) : _cells([5, 1]),
    );
    await pump(tester, repo);

    engine.idle(const MapViewport(bounds: _hn, zoom: 8));
    await settleDebounce(tester);
    expect(
      engine.points.map((p) => p.weight),
      [math.log(1 + 37), math.log(1 + 3)],
    );
    expect(engine.style!.maxWeight, math.log(1 + 37));

    engine.idle(const MapViewport(bounds: _hn, zoom: 12));
    await settleDebounce(tester);
    expect(
      engine.points.map((p) => p.weight),
      [math.log(1 + 5), math.log(1 + 1)],
    );
    // Not a constant: the scale follows the page, so the busiest cell is
    // always the full accent.
    expect(engine.style!.maxWeight, math.log(1 + 5));
    expect(
      engine.points.first.weight / engine.style!.maxWeight,
      1.0,
    );
  });

  testWidgets('the ramp goes from transparent to the accent token', (tester) async {
    final repo = _SpyCheckins((_) => _cells([2]));
    await pump(tester, repo);
    expect(engine.style!.color, AppColorsDark.accent);
    expect(engine.style!.alphaStops, [0, .25, .55, 1.0]);
  });

  testWidgets('a spot with count 0 is dropped; spots become pins with the cover and count', (tester) async {
    final repo = _SpyCheckins(
      (_) => const DensityPage(
        precision: null,
        cells: [],
        spots: [
          DensitySpot(spotId: 'a', name: 'Đồi chè Cầu Đất', lat: 11.86, lng: 108.57, count: 12, coverUrl: 'https://x.test/a.jpg'),
          DensitySpot(spotId: 'b', name: 'Hồ Xuân Hương', lat: 11.94, lng: 108.44, count: 0, coverUrl: null),
        ],
      ),
    );
    await pump(tester, repo);
    engine.idle(const MapViewport(bounds: _hn, zoom: 15.5));
    await settleDebounce(tester);
    expect(engine.markers.map((m) => m.id), ['a']);
    expect(engine.points.map((p) => p.weight), [math.log(1 + 12)]);
    expect(engine.style!.opacity, lessThan(1));
    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.byKey(const Key('marker-a')));
    await tester.pumpAndSettle();
    expect(find.text('Đồi chè Cầu Đất'), findsOneWidget);
    expect(find.text('12 lần chụp trong 90 ngày'), findsOneWidget);
    await tester.tap(find.text('Xem điểm'));
    await tester.pumpAndSettle();
    expect(find.text('spot a'), findsOneWidget);
  });

  testWidgets('changing a chip asks again at once with the same viewport', (tester) async {
    final repo = _SpyCheckins((_) => _cells([4]));
    await pump(tester, repo);
    engine.idle(const MapViewport(bounds: _hn, zoom: 9));
    await settleDebounce(tester);
    await tester.tap(find.text('30 ngày'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Đúng mùa'));
    await tester.pump();
    await tester.pump();
    expect(
      repo.calls.map((c) => (c.bounds, c.days, c.inSeason)),
      [(_hn, 90, false), (_hn, 30, false), (_hn, 30, true)],
    );
  });

  testWidgets('legend, attribution and the empty card', (tester) async {
    final repo = _SpyCheckins((_) => _cells([]));
    await pump(tester, repo);
    expect(find.text('Ít'), findsOneWidget);
    expect(find.text('Nhiều'), findsOneWidget);
    expect(
      find.text('© OpenFreeMap © OpenMapTiles © OpenStreetMap'),
      findsOneWidget,
    );
    engine.idle(const MapViewport(bounds: _hn, zoom: 9));
    await settleDebounce(tester);
    expect(
      find.text('Chưa có ai chụp ở khu vực này trong khoảng thời gian đã chọn'),
      findsOneWidget,
    );
  });

  testWidgets('an error shows a retry card and the map stays', (tester) async {
    var fail = true;
    final repo = _SpyCheckins((_) {
      if (fail) throw const CheckinError('network');
      return _cells([6]);
    });
    await pump(tester, repo);
    engine.idle(const MapViewport(bounds: _hn, zoom: 9));
    await settleDebounce(tester);
    expect(find.text('Không tải được bản đồ mật độ'), findsOneWidget);
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Không tải được bản đồ mật độ'), findsNothing);
    expect(engine.points, hasLength(1));
    expect(repo.calls, hasLength(2));
  });

  testWidgets('an older answer that arrives late does not replace the newer one', (tester) async {
    final slow = Completer<DensityPage>();
    final repo = _SpyCheckins(
      (c) => c.days == 90 ? slow.future : _cells([1, 1, 1]),
    );
    await pump(tester, repo);
    engine.idle(const MapViewport(bounds: _hn, zoom: 9));
    await settleDebounce(tester);
    await tester.tap(find.text('1 năm'));
    await tester.pump();
    await tester.pump();
    expect(engine.points, hasLength(3));
    slow.complete(_cells([9]));
    await tester.pump();
    expect(engine.points, hasLength(3));
  });

  testWidgets('analytics: a view per request with its zoom bucket, a spot open per pin', (tester) async {
    final repo = _SpyCheckins(
      (c) => c.zoom >= 15
          ? const DensityPage(
              precision: null,
              cells: [],
              spots: [
                DensitySpot(spotId: 'a', name: 'A', lat: 11, lng: 108, count: 2, coverUrl: null),
              ],
            )
          : _cells([1]),
    );
    await pump(tester, repo);
    engine.idle(const MapViewport(bounds: _hn, zoom: 9.7));
    await settleDebounce(tester);
    engine.idle(const MapViewport(bounds: _hn, zoom: 12));
    await settleDebounce(tester);
    engine.idle(const MapViewport(bounds: _hn, zoom: 13.5));
    await settleDebounce(tester);
    await tester.tap(find.text('Đúng mùa'));
    await tester.pump();
    await tester.pump();
    engine.idle(const MapViewport(bounds: _hn, zoom: 16));
    await settleDebounce(tester);
    expect(events.where((e) => e.$1 == 'checkin_density_view').map((e) => e.$2), [
      {'zoomBucket': '0-9', 'days': 90, 'inSeason': false},
      {'zoomBucket': '10-12', 'days': 90, 'inSeason': false},
      {'zoomBucket': '13-14', 'days': 90, 'inSeason': false},
      {'zoomBucket': '13-14', 'days': 90, 'inSeason': true},
      {'zoomBucket': '15+', 'days': 90, 'inSeason': true},
    ]);
    await tester.tap(find.byKey(const Key('marker-a')));
    await tester.pumpAndSettle();
    expect(events.last.$1, 'checkin_density_spot_open');
    expect(events.last.$2, {'spotId': 'a'});
  });

  testWidgets('when the map cannot load, the counts come as a list of spots for the start area', (tester) async {
    final repo = _SpyCheckins(
      (_) => const DensityPage(
        precision: null,
        cells: [],
        spots: [
          DensitySpot(spotId: 'a', name: 'Nhà thờ Đức Bà', lat: 10.78, lng: 106.7, count: 4, coverUrl: null),
          DensitySpot(spotId: 'b', name: 'Hồ Gươm', lat: 21.03, lng: 105.85, count: 2, coverUrl: null),
        ],
      ),
    );
    await pump(tester, repo);
    engine.failMap();
    await tester.pump();
    await tester.pump();
    // No camera idle ever came: the layer asks for the start area itself,
    // at spot level so each row has a name.
    expect(repo.calls, hasLength(1));
    final b = repo.calls.single.bounds;
    expect(b.west < 106.5 && b.east > 106.5, isTrue);
    expect(b.south < 16.05 && b.north > 16.05, isTrue);
    expect(repo.calls.single.zoom, greaterThanOrEqualTo(15));
    expect(find.byKey(const Key('density-offline')), findsOneWidget);
    expect(find.text('© OpenFreeMap © OpenMapTiles © OpenStreetMap'), findsNothing);
    expect(find.text('Nhà thờ Đức Bà'), findsOneWidget);
    expect(find.text('4 lần chụp trong 90 ngày'), findsOneWidget);
    expect(find.text('2 lần chụp trong 90 ngày'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('1 năm'));
    await tester.pump();
    await tester.pump();
    expect(repo.calls.last.days, 365);
    expect(repo.calls.last.bounds, b);

    await tester.tap(find.text('Hồ Gươm'));
    await tester.pumpAndSettle();
    expect(find.text('spot b'), findsOneWidget);
  });

  group('spot shapes (be#175)', () {
    testWidgets('below zoom 14 no shape is asked for; from 14 the engine gets '
        'borders and paths, a spot in two tiles once', (tester) async {
      spots.shapesOf = (_) => [_shape('s1')];
      await pump(tester, _SpyCheckins((_) => _cells([3])));
      engine.idle(const MapViewport(bounds: _hcm, zoom: 13.9));
      await settleDebounce(tester);
      expect(spots.shapeTileCalls, isEmpty);
      expect(engine.areas, isEmpty);

      engine.idle(const MapViewport(bounds: _hcm, zoom: 14));
      await settleDebounce(tester);
      expect(spots.shapeTileCalls, shapeTiles(_hcm));
      expect(spots.shapeTileCalls.length, greaterThan(1));
      expect(engine.areas.map((a) => a.id), ['border:s1:0']);
      expect(engine.lines.map((l) => (l.id, l.dashed)), [
        ('path:path-s1', true),
      ]);

      engine.idle(const MapViewport(bounds: _hcm, zoom: 12));
      await settleDebounce(tester);
      expect(engine.areas, isEmpty);
      expect(engine.lines, isEmpty);
    });

    testWidgets('a failed tile leaves the heat, the pins and the other tiles', (
      tester,
    ) async {
      final bad = shapeTiles(_hcm).first;
      spots.shapesOf = (t) => t == bad
          ? throw const SpotError(SpotErrorCode.network)
          : [_shape('s1')];
      await pump(
        tester,
        _SpyCheckins(
          (_) => const DensityPage(
            precision: null,
            cells: [],
            spots: [
              DensitySpot(
                spotId: 'a',
                name: 'A',
                lat: 10.78,
                lng: 106.7,
                count: 2,
                coverUrl: null,
              ),
            ],
          ),
        ),
      );
      engine.idle(const MapViewport(bounds: _hcm, zoom: 15));
      await settleDebounce(tester);
      expect(engine.areas, hasLength(1));
      expect(engine.points, hasLength(1));
      expect(engine.markers.map((m) => m.id), ['a']);
      expect(find.byKey(const Key('density-error')), findsNothing);
    });

    testWidgets('changing a chip does not ask for the shapes again', (
      tester,
    ) async {
      spots.shapesOf = (_) => [_shape('s1')];
      await pump(tester, _SpyCheckins((_) => _cells([3])));
      engine.idle(const MapViewport(bounds: _hcm, zoom: 14));
      await settleDebounce(tester);
      final asked = spots.shapeTileCalls.length;
      await tester.tap(find.text('30 ngày'));
      await tester.pump();
      await tester.pump();
      expect(spots.shapeTileCalls, hasLength(asked));
      expect(engine.areas, hasLength(1));
    });
  });
}
