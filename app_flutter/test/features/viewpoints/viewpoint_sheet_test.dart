import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_sheet.dart';

import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

Spot _spot({bool ticketed = false}) => Spot(
  id: 's1',
  name: 'Bà Nà Hills',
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
  access: ticketed ? const SpotAccess(type: SpotAccessType.ticket) : null,
);

/// `/spots/s1` (S29.02 stand-in) under `/spots/s1/map`, which has a button
/// opening the sheet of [pick] from `data`.
class _Host {
  _Host(this.tester);

  final WidgetTester tester;
  final launcher = FakeExternalLauncher();
  final world = ViewpointsWorld();
  late final GoRouter router;

  /// How many times the spot page was built from scratch: popping back to
  /// it keeps the one below, `go` would build a second.
  var spotInits = 0;

  /// How many times the sheet asked the map to guide to the viewpoint.
  var navigations = 0;

  Future<void> open({
    SpotViewpoints? data,
    String vpId = ViewpointsWorld.caoVangId,
    Spot? spot,
    bool spotBelow = true,
  }) async {
    final d = data ?? ViewpointsWorld.baNa();
    final vp = d.viewpoints.firstWhere((v) => v.id == vpId);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router = GoRouter(
      initialLocation: spotBelow ? '/spots/s1' : '/spots/s1/map',
      routes: [
        GoRoute(
          path: '/spots/:id',
          builder: (_, _) => _Probe(
            onInit: () => spotInits++,
            child: Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => router.push('/spots/s1/map'),
                  child: const Text('page-spot'),
                ),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: 'map',
              builder: (context, _) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showViewpointSheet(
                      context,
                      spot,
                      d,
                      vp,
                      onNavigate: () => navigations++,
                    ),
                    child: const Text('open-sheet'),
                  ),
                ),
              ),
              routes: [
                GoRoute(
                  path: 'route',
                  builder: (_, state) =>
                      Text('page-route-${state.uri.queryParameters['vp']}'),
                ),
              ],
            ),
            GoRoute(
              path: 'tickets',
              builder: (_, _) => const Text('page-tickets'),
            ),
          ],
        ),
      ],
    );
    final spots = FakeSpotRepository();
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: <Override>[
          ...world.overrides,
          externalLauncherProvider.overrideWithValue(launcher),
          spotRepositoryProvider.overrideWithValue(spots),
        ],
      ),
    );
    await tester.pump();
    if (spotBelow) {
      await tester.tap(find.text('page-spot'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('open-sheet'));
    await tester.pumpAndSettle();
  }
}

PublicViewpoint _fivePhotos() {
  final src = ViewpointsWorld.baNa().viewpoints.first;
  final more = [
    ...src.photos,
    for (var i = 3; i < 5; i++)
      PublicPhoto(
        url: 'https://img.test/x-$i.jpg',
        thumbUrl: 'https://img.test/x-$i-t.jpg',
      ),
  ];
  return PublicViewpoint(
    id: src.id,
    name: src.name,
    shortName: src.shortName,
    description: src.description,
    point: src.point,
    elevationM: src.elevationM,
    zoneId: src.zoneId,
    headingDeg: src.headingDeg,
    bestTimes: src.bestTimes,
    bestMonths: src.bestMonths,
    needsTicket: src.needsTicket,
    accessNote: src.accessNote,
    photos: more,
  );
}

SpotViewpoints _with(PublicViewpoint v) {
  final d = ViewpointsWorld.baNa();
  return SpotViewpoints(
    layout: d.layout,
    viewpoints: [v, ...d.viewpoints.skip(1)],
    fetchedAt: d.fetchedAt,
  );
}

class _Probe extends StatefulWidget {
  const _Probe({required this.onInit, required this.child});

  final VoidCallback onInit;
  final Widget child;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  testWidgets('mock parity S29.08', (tester) async {
    final h = _Host(tester);
    await h.open(data: _with(_fivePhotos()));
    expect(find.byKey(const Key('vp-sheet')), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('Cầu Vàng · đầu cầu phía tây'), findsOneWidget);
    expect(find.text('Cầu Vàng · Debay'), findsOneWidget);
    for (final t in [
      'Độ cao',
      '1.411 m',
      'Hướng chụp',
      'Tây nam',
      'Giờ đẹp',
      'Bình minh',
      'Tháng 1–4',
      'Cần vé vào cổng',
      'Lối đi bộ 9 phút từ ga cáp',
      'Đường đi',
      'Tìm thợ chụp ở đây',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.textContaining('Đứng sát lan can phía tây'), findsOneWidget);
    expect(find.byType(AppButton), findsNWidgets(2));
    // One primary (gradient-filled) button: the providers one.
    expect(find.byType(CtaSurface), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Tìm thợ chụp ở đây'),
        matching: find.byType(CtaSurface),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a viewpoint with three photos shows no badge', (tester) async {
    await _Host(tester).open();
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('null heading hides that tile', (tester) async {
    final src = ViewpointsWorld.baNa().viewpoints.first;
    final v = PublicViewpoint(
      id: src.id,
      name: src.name,
      point: src.point,
      elevationM: 1411,
      bestTimes: const [BestTime.sunrise],
    );
    await _Host(tester).open(data: _with(v));
    expect(find.text('Hướng chụp'), findsNothing);
    expect(find.text('Độ cao'), findsOneWidget);
    expect(find.text('Giờ đẹp'), findsOneWidget);
  });

  testWidgets('indoor shows Tầng instead of Độ cao', (tester) async {
    final h = _Host(tester);
    await h.open(data: ViewpointsWorld.aeon(), vpId: 'vp_kinh3');
    expect(find.text('Độ cao'), findsNothing);
    expect(find.text('Tầng'), findsOneWidget);
    // Floor name as the value and as the chip.
    expect(find.text('Tầng 3'), findsNWidgets(2));
  });

  testWidgets('Đường đi with a matching path pushes the route', (tester) async {
    final h = _Host(tester);
    await h.open();
    await tester.tap(find.text('Đường đi'));
    await tester.pumpAndSettle();
    expect(find.text('page-route-vp_cauvang'), findsOneWidget);
    expect(h.launcher.opened, isEmpty);
  });

  testWidgets('without a path: the two ways, the app guides on the map below', (
    tester,
  ) async {
    final h = _Host(tester);
    await h.open(vpId: 'vp_debay');
    await tester.tap(find.text('Đường đi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('directions-sheet')), findsOneWidget);
    expect(h.launcher.opened, isEmpty);
    await tester.tap(find.byKey(const Key('directions-in-app')));
    await tester.pumpAndSettle();
    expect(h.navigations, 1);
    expect(h.launcher.opened, isEmpty);
    expect(find.byKey(const Key('vp-sheet')), findsNothing);
  });

  testWidgets('without a path, Google Maps', (tester) async {
    final h = _Host(tester);
    await h.open(vpId: 'vp_debay');
    await tester.tap(find.text('Đường đi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('directions-maps')));
    await tester.pumpAndSettle();
    expect(h.navigations, 0);
    expect(
      h.launcher.opened.single.toString(),
      startsWith(
        'https://www.google.com/maps/dir/?api=1&destination=15.9983,107.9887',
      ),
    );
    expect(find.byKey(const Key('vp-sheet')), findsNothing);
  });

  testWidgets('Tìm thợ chụp ở đây returns to the spot below', (tester) async {
    final h = _Host(tester);
    await h.open();
    await tester.tap(find.text('Tìm thợ chụp ở đây'));
    await tester.pumpAndSettle();
    expect(find.text('page-spot'), findsOneWidget);
    expect(find.text('open-sheet'), findsNothing);
    expect(h.router.routerDelegate.currentConfiguration.uri.path, '/spots/s1');
  });

  testWidgets('Tìm thợ chụp ở đây goes to the spot when none is below', (
    tester,
  ) async {
    final h = _Host(tester);
    await h.open(spotBelow: false);
    await tester.tap(find.text('Tìm thợ chụp ở đây'));
    await tester.pumpAndSettle();
    expect(find.text('page-spot'), findsOneWidget);
    expect(h.spotInits, 1);
  });

  testWidgets('Cần vé vào cổng opens tickets only on a ticketed spot', (
    tester,
  ) async {
    final plain = _Host(tester);
    await plain.open(spot: _spot());
    await tester.tap(find.text('Cần vé vào cổng'));
    await tester.pumpAndSettle();
    expect(find.text('page-tickets'), findsNothing);
    expect(find.byKey(const Key('vp-sheet')), findsOneWidget);

    final h = _Host(tester);
    await h.open(spot: _spot(ticketed: true));
    await tester.tap(find.text('Cần vé vào cổng'));
    await tester.pumpAndSettle();
    expect(find.text('page-tickets'), findsOneWidget);
  });

  testWidgets('photos open a full-screen pager', (tester) async {
    await _Host(tester).open(data: _with(_fivePhotos()));
    await tester.tap(find.byKey(const Key('vp-photo-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-photo-pager')), findsOneWidget);
    expect(find.text('Ảnh 1/5'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('vp-photo-pager')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ảnh 2/5'), findsOneWidget);
    await tester.tap(find.byKey(const Key('vp-photo-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vp-photo-pager')), findsNothing);
  });

  testWidgets('share copies the viewpoint link', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _Host(tester).open();
    await tester.tap(find.byKey(const Key('vp-share')));
    await tester.pump();
    expect(copied, ['/spots/s1/map?vp=vp_cauvang']);
    expect(find.text('Đã sao chép liên kết điểm chụp'), findsOneWidget);
  });
}
