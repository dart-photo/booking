// test/features/explore/explore_screen_test.dart
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/discovery/explore_catalog.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/explore/explore_screen.dart';
import 'package:photobooking/features/explore/location_controller.dart';

import '../../support/explore_world.dart';
import '../../support/screen_host.dart';

Future<Widget> _app(
  ExploreWorld w, {
  double textScale = 1,
  GoRouter? router,
}) async {
  await w.init();
  return router == null
      ? screenApp(
          home: const ExploreScreen(),
          overrides: w.overrides,
          textScale: textScale,
        )
      : screenRouterApp(
          router: router,
          overrides: w.overrides,
          textScale: textScale,
        );
}

/// The lists are lazy: scroll the Explore list until [f] is built, then
/// bring it fully into view. (`scrollUntilVisible` cannot take a `.first`
/// finder while nothing matches yet.)
Future<void> _reveal(WidgetTester t, Finder f) async {
  final list = find
      .descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      )
      .first;
  for (var i = 0; i < 60 && f.evaluate().isEmpty; i++) {
    await t.drag(list, const Offset(0, -200));
    await t.pump();
  }
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
}

Future<void> _toTop(WidgetTester t) async {
  await t.drag(
    find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first,
    const Offset(0, 5000),
  );
  await t.pumpAndSettle();
}

double _top(WidgetTester t, String text) => t.getTopLeft(find.text(text)).dy;

void main() {
  group('S02.03 before any location choice', () {
    testWidgets('asks nothing at start: only the card with Cho phép / Để sau', (
      tester,
    ) async {
      final w = ExploreWorld();
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('location-allow')));
      expect(find.text('Sự kiện gần bạn'), findsOneWidget);
      expect(find.text('Cho phép'), findsOneWidget);
      expect(w.location.requestCalls, 0);
      expect(find.text('Quanh bạn · vị trí gần đúng'), findsNothing);
    });

    testWidgets('Cho phép asks the OS once and switches to the nearby layout', (
      tester,
    ) async {
      // A phone width: from 600dp the rows are in two columns.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final w = ExploreWorld();
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('location-allow')));
      await tester.tap(find.byKey(const Key('location-allow')));
      await tester.pumpAndSettle();
      await _toTop(tester);
      expect(w.location.requestCalls, 1);
      expect(find.text('Quanh bạn · vị trí gần đúng'), findsOneWidget);
      expect(find.byType(EventCard), findsNWidgets(3), reason: 'default 25 km');
      expect(
        _top(tester, 'Photo walk phố cổ'),
        lessThan(_top(tester, 'Mini session mùa thu')),
      );
      expect(
        _top(tester, 'Mini session mùa thu'),
        lessThan(_top(tester, 'Workshop ánh sáng')),
      );
      expect(
        find.text('1,1 km · Quốc Bảo · Công viên Bạch Đằng'),
        findsOneWidget,
      );
    });

    testWidgets('Để sau turns the card into a chip and it stays away', (
      tester,
    ) async {
      final w = ExploreWorld();
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('location-later')));
      await tester.tap(find.byKey(const Key('location-later')));
      await tester.pumpAndSettle();
      expect(find.text('Cho phép'), findsNothing);
      expect(find.byKey(const Key('location-choose-area')), findsOneWidget);
      expect(w.location.requestCalls, 0);
    });

    testWidgets('picking an area from the chip shows its events', (
      tester,
    ) async {
      final w = ExploreWorld();
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('location-later')));
      await tester.tap(find.byKey(const Key('location-later')));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('location-choose-area')));
      await tester.tap(find.byKey(const Key('location-choose-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('area-hcm-q1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('area-use')));
      await tester.pumpAndSettle();
      await _toTop(tester);
      expect(
        find.text('Quanh Quận 1, TP.HCM · vị trí gần đúng'),
        findsOneWidget,
      );
      expect(find.byType(EventCard), findsWidgets);
    });

    testWidgets('upcoming events are listed when there is no location', (
      tester,
    ) async {
      final w = ExploreWorld(status: LocationPermissionStatus.denied);
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byType(EventCard));
      expect(find.text('Sự kiện chụp ảnh'), findsOneWidget);
      expect(find.byType(EventCard), findsWidgets);
      expect(w.repo.upcomingCalls, 1);
    });

    testWidgets('the events section disappears when there are none', (
      tester,
    ) async {
      final w = ExploreWorld(
        status: LocationPermissionStatus.denied,
        events: [],
      );
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      // The list is lazy and off-screen items are skipped by default, so
      // look past the viewport and make sure the fetch really happened.
      expect(w.repo.upcomingCalls, 1);
      expect(find.text('Sự kiện chụp ảnh', skipOffstage: false), findsNothing);
      expect(find.byType(EventCard, skipOffstage: false), findsNothing);
    });
  });

  group('resume refreshes location only when Explore is the active tab', () {
    Future<void> background(WidgetTester t) async {
      for (final st in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(st);
      }
      await t.pumpAndSettle();
    }

    testWidgets('active: refreshes, also while the S02.05 sheet is open', (
      tester,
    ) async {
      final w = ExploreWorld(status: LocationPermissionStatus.denied);
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      final before = w.location.statusCalls;
      await background(tester);
      expect(w.location.statusCalls, before + 1);

      await _reveal(tester, find.byKey(const Key('location-choose-area')));
      await tester.tap(find.byKey(const Key('location-choose-area')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('area-use')), findsOneWidget);
      final open = w.location.statusCalls;
      await background(tester);
      expect(w.location.statusCalls, open + 1);
    });

    testWidgets('inactive branch: no refresh', (tester) async {
      final w = ExploreWorld(status: LocationPermissionStatus.denied);
      await w.init();
      await tester.pumpWidget(
        screenApp(
          home: const TickerMode(enabled: false, child: ExploreScreen()),
          overrides: w.overrides,
        ),
      );
      await tester.pumpAndSettle();
      final before = w.location.statusCalls;
      await background(tester);
      expect(w.location.statusCalls, before);
    });
  });

  group('S02.05 from denied-forever', () {
    testWidgets('the picker offers the Settings shortcut', (tester) async {
      final w = ExploreWorld(status: LocationPermissionStatus.deniedForever);
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('location-choose-area')));
      await tester.tap(find.byKey(const Key('location-choose-area')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('area-open-settings')), findsOneWidget);
    });
  });

  group('S02.04 nearby', () {
    Future<ExploreWorld> nearby(
      WidgetTester tester, {
      double textScale = 1,
    }) async {
      final w = ExploreWorld(
        status: LocationPermissionStatus.granted,
        prefsValues: {
          LocationController.areaKey: jsonEncode(
            configAreas.first.toSaved().toJson(),
          ),
        },
      );
      await tester.pumpWidget(await _app(w, textScale: textScale));
      await tester.pumpAndSettle();
      return w;
    }

    testWidgets(
      'radius chips filter, and the empty state offers a wider radius',
      (tester) async {
        await nearby(tester);
        expect(find.byType(EventCard), findsNWidgets(3));
        await tester.tap(find.byKey(const Key('filter-radius-10')));
        await tester.pumpAndSettle();
        expect(find.byType(EventCard), findsNWidgets(2));
        await tester.tap(find.byKey(const Key('filter-free')));
        await tester.pumpAndSettle();
        expect(find.text('Chưa có sự kiện gần bạn'), findsOneWidget);
        await tester.tap(find.byKey(const Key('explore-widen')));
        await tester.pumpAndSettle();
        expect(
          find.byType(EventCard),
          findsNWidgets(1),
          reason: '25 km, free only',
        );
      },
    );

    testWidgets('weekend and this-week chips narrow the list', (tester) async {
      await nearby(tester);
      await tester.tap(find.byKey(const Key('filter-weekend')));
      await tester.pumpAndSettle();
      expect(find.byType(EventCard), findsNWidgets(1));
      expect(find.text('Photo walk phố cổ'), findsOneWidget);
    });

    testWidgets('free events carry the tag, paid ones the short price', (
      tester,
    ) async {
      await nearby(tester);
      final free = find.descendant(
        of: find.byKey(const Key('event-tile-free')),
        matching: find.text('Không thu phí'),
      );
      expect(free, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('event-tile-mid')),
          matching: find.text('600K'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('"Đổi" opens the area picker', (tester) async {
      await nearby(tester);
      await tester.tap(find.byKey(const Key('explore-change')));
      await tester.pumpAndSettle();
      expect(find.text('Chọn khu vực của bạn'), findsOneWidget);
    });

    testWidgets('fits 320x640 at 1.3x', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await nearby(tester, textScale: 1.3);
      expect(tester.takeException(), isNull);
    });

    testWidgets('two columns from 600dp', (tester) async {
      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await nearby(tester);
      final a = tester.getTopLeft(find.byKey(const Key('event-tile-near')));
      final b = tester.getTopLeft(find.byKey(const Key('event-tile-mid')));
      expect(a.dy, b.dy);
      expect(b.dx, greaterThan(a.dx));
    });
  });

  group('navigation', () {
    testWidgets(
      'event rows and "Xem tất cả" stay inert while the event routes are off',
      (tester) async {
        await tester.pumpWidget(
          await _app(
            ExploreWorld(
              status: LocationPermissionStatus.denied,
              routesReady: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('explore-see-all')), findsNothing);
        await _reveal(tester, find.byType(EventCard));
        final tile = tester.widget<EventCard>(find.byType(EventCard).first);
        expect(tile.onTap, isNull);
      },
    );

    testWidgets('"Xem tất cả" opens /events and an event card opens /e/:id', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ExploreScreen()),
          GoRoute(
            path: '/events',
            builder: (_, _) => const Text('events-list'),
          ),
          GoRoute(
            path: '/e/:id',
            builder: (_, s) => Text('event-${s.pathParameters['id']}'),
          ),
        ],
      );
      await tester.pumpWidget(
        await _app(
          ExploreWorld(status: LocationPermissionStatus.denied),
          router: router,
        ),
      );
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('explore-see-all')));
      await tester.tap(find.byKey(const Key('explore-see-all')));
      await tester.pumpAndSettle();
      expect(find.text('events-list'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const Key('event-tile-near')));
      await tester.tap(find.byKey(const Key('event-tile-near')));
      await tester.pumpAndSettle();
      expect(find.text('event-near'), findsOneWidget);
    });

    testWidgets(
      'a customer taps a service tile and lands on Find with the filter',
      (tester) async {
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const ExploreScreen()),
            GoRoute(
              path: '/action',
              builder: (_, s) => Text('find ${s.uri.query}'),
            ),
          ],
        );
        await tester.pumpWidget(
          await _app(
            ExploreWorld(status: LocationPermissionStatus.denied),
            router: router,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('category-services-portrait')));
        await tester.pumpAndSettle();
        expect(find.text('find specialty=portrait'), findsOneWidget);
      },
    );

    testWidgets('a photographer sees the tiles but they do not navigate', (
      tester,
    ) async {
      final w = ExploreWorld(
        status: LocationPermissionStatus.denied,
        role: UserRole.photographer,
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ExploreScreen()),
          GoRoute(path: '/action', builder: (_, _) => const Text('find')),
        ],
      );
      await tester.pumpWidget(await _app(w, router: router));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-services-portrait')));
      await tester.pumpAndSettle();
      expect(find.text('find'), findsNothing);
      final tile = tester.widget<InkWell>(
        find.descendant(
          of: find.byKey(const Key('category-services-portrait')),
          matching: find.byType(InkWell),
        ),
      );
      expect(tile.onTap, isNull);
    });

    testWidgets('the four category tabs switch the tiles', (tester) async {
      await tester.pumpWidget(
        await _app(ExploreWorld(status: LocationPermissionStatus.denied)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Địa điểm'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('spot-tile-cau-dat')), findsOneWidget);
      await tester.tap(find.text('Phong cách'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-styles-film')), findsOneWidget);
      await tester.tap(find.text('Thợ ảnh'));
      await tester.pumpAndSettle();
      expect(find.text('Xem tất cả nhiếp ảnh gia'), findsOneWidget);
    });

    testWidgets('the search row opens /explore/search', (tester) async {
      String? routedTo;
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ExploreScreen()),
          GoRoute(
            path: '/explore/search',
            builder: (_, state) {
              routedTo = state.uri.toString();
              return const Scaffold(body: Text('Search Screen'));
            },
          ),
        ],
      );
      await tester.pumpWidget(
        await _app(
          ExploreWorld(status: LocationPermissionStatus.denied),
          router: router,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tìm dịch vụ, địa điểm, tên thợ ảnh'));
      await tester.pumpAndSettle();
      expect(routedTo, '/explore/search');
    });

    testWidgets('service tiles show "{n} gói" from the catalog', (tester) async {
      final w = ExploreWorld(
        status: LocationPermissionStatus.denied,
        catalog: const ExploreCatalog({
          'portrait': ExploreCategoryStat(serviceCount: 128),
        }),
      );
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      expect(find.text('128 gói'), findsOneWidget);
    });

    testWidgets('a zero count hides the caption', (tester) async {
      final w = ExploreWorld(
        status: LocationPermissionStatus.denied,
        catalog: const ExploreCatalog({
          'portrait': ExploreCategoryStat(serviceCount: 0),
        }),
      );
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      expect(find.textContaining('gói'), findsNothing);
    });

    testWidgets('a failing catalog still shows the tiles without counts', (
      tester,
    ) async {
      final w = ExploreWorld(status: LocationPermissionStatus.denied);
      w.catalogRepo.failWith = StateError('network error');
      await tester.pumpWidget(await _app(w));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-services-portrait')), findsOneWidget);
      expect(find.textContaining('gói'), findsNothing);
    });
  });

  testWidgets('a failing events source shows the error state with retry', (
    tester,
  ) async {
    final w = ExploreWorld(status: LocationPermissionStatus.denied);
    w.repo.failWith = StateError('offline');
    await tester.pumpWidget(await _app(w));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('error-retry')));
    expect(
      find.text('Không tải được sự kiện. Kiểm tra mạng rồi thử lại.'),
      findsOneWidget,
    );
    w.repo.failWith = null;
    await _reveal(tester, find.byKey(const Key('error-retry')));
    await tester.tap(find.byKey(const Key('error-retry')));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byType(EventCard));
    expect(find.byType(EventCard), findsWidgets);
  });

  for (final status in [
    LocationPermissionStatus.notAsked,
    LocationPermissionStatus.denied,
  ]) {
    testWidgets('S02.03 (${status.name}) fits 320x640 at 1.3x end to end', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final w = ExploreWorld(status: status);
      await tester.pumpWidget(await _app(w, textScale: 1.3));
      await tester.pumpAndSettle();
      final list = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      for (var i = 0; i < 30; i++) {
        await tester.drag(list, const Offset(0, -300));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(EventCard), findsWidgets);
    });
  }
}
