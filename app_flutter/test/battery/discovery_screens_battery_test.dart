// test/battery/discovery_screens_battery_test.dart
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/features/ads/unlock_more.dart';
import 'package:photobooking/features/find/find_screen.dart';
import 'package:photobooking/features/home/home_screen.dart';
import 'package:photobooking/features/photo/photo_detail_screen.dart';

import '../support/ads_world.dart';
import '../support/blur.dart';
import '../support/content_fixtures.dart';
import '../support/discovery_world.dart';
import '../support/idle.dart';
import '../support/photo_scope.dart';
import '../support/screen_host.dart';

GoRouter _router(String start) => GoRouter(
  initialLocation: start,
  routes: [
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
    GoRoute(path: '/find', builder: (_, _) => const FindPhotographerScreen()),
    GoRoute(
      path: '/p/:id',
      builder: (_, s) => PhotoDetailScreen(postId: s.pathParameters['id']!),
    ),
    GoRoute(path: '/u/:id', builder: (_, _) => const Text('profile')),
  ],
);

Future<GoRouter> _open(
  WidgetTester tester,
  DiscoveryWorld w,
  String start, {
  List<Override> extra = const [],
}) async {
  await w.init();
  final router = _router(start);
  await tester.pumpWidget(
    screenRouterApp(router: router, overrides: [...w.overrides, ...extra]),
  );
  await tester.pumpAndSettle();
  return router;
}

/// A phone, so lazy lists build what a real screen would show.
void _phone(WidgetTester tester, {double dpr = 1}) {
  tester.view.physicalSize = Size(390 * dpr, 800 * dpr);
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
}

void main() {
  group('a loaded screen leaves the frame loop', () {
    testWidgets('Home', (tester) async {
      _phone(tester);
      await _open(tester, DiscoveryWorld(), '/home');
      expect(find.byKey(const Key('post-a')), findsOneWidget);
      await expectIdle(tester);
      expectBlurBudget(max: 0);
    });

    testWidgets('Photo detail', (tester) async {
      _phone(tester);
      await _open(tester, DiscoveryWorld(), '/p/e');
      await expectIdle(tester);
      expectBlurBudget(max: 0);
    });

    testWidgets('Find, and Find with a filter sheet open', (tester) async {
      _phone(tester);
      await _open(tester, DiscoveryWorld(), '/find');
      await expectIdle(tester);
      expectBlurBudget(max: 0);
      await tester.tap(find.byKey(const Key('find-service')));
      await expectIdle(tester);
      expectBlurBudget(max: 1);
    });
  });

  group('photos are decoded at the size they are shown', () {
    for (final start in ['/home', '/p/e', '/find']) {
      testWidgets('$start requests bounded decode widths', (tester) async {
        _phone(tester, dpr: 3);
        final log = <PhotoRequest>[];
        // A photographer card falls back to the avatar as its hero when there
        // is no cover; covers keep the avatar URLs for avatars only.
        final w = DiscoveryWorld(
          photographers: [
            for (final (i, d) in [
              '2026-10-03',
              '2026-10-02',
              '2026-10-04',
            ].indexed)
              fixturePhotographer(
                'p${i + 1}',
                nextFreeDate: d,
                coverUrl: 'https://img.test/cover-p${i + 1}.jpg',
              ),
            fixturePhotographer(
              'p4',
              coverUrl: 'https://img.test/cover-p4.jpg',
            ),
          ],
        );
        await w.init();
        // Hosted under a photo scope that records every request (it sits
        // inside the host's own scope, so it wins).
        await tester.pumpWidget(
          screenApp(
            home: testPhotoScope(
              log: log,
              child: switch (start) {
                '/home' => const HomeScreen(),
                '/p/e' => const PhotoDetailScreen(postId: 'e'),
                _ => const FindPhotographerScreen(),
              },
            ),
            overrides: w.overrides,
          ),
        );
        await tester.pumpAndSettle();
        expect(log, isNotEmpty, reason: start);
        for (final r in log) {
          expect(r.cacheWidth, isNotNull, reason: '${r.url} on $start');
          expect(
            r.cacheWidth!,
            lessThanOrEqualTo(1200),
            reason: 'full width at 390 dp x 3 is 1170 px',
          );
        }
        expect(
          log
              .where((r) => r.url.contains('/avatar-'))
              .every((r) => r.cacheWidth! <= 200),
          isTrue,
          reason: 'avatars are decoded at 48 dp or less',
        );
      });
    }
  });

  group('long lists build only what is on screen', () {
    testWidgets('Home with 200 posts', (tester) async {
      _phone(tester);
      final w = DiscoveryWorld(
        posts: [
          for (var i = 0; i < 200; i++)
            fixturePost(
              'm$i',
              photographerId: 'p1',
              age: Duration(minutes: i + 1),
            ),
        ],
      );
      await _open(tester, w, '/home');
      expect(find.byType(PhotoCard), findsWidgets);
      expect(find.byType(PhotoCard).evaluate().length, lessThan(25));
    });

    testWidgets('Find with 60 photographers', (tester) async {
      _phone(tester);
      final w = DiscoveryWorld(
        photographers: [
          for (var i = 0; i < 60; i++)
            fixturePhotographer('q$i', name: 'Thợ $i', tomatoCount: 10 + i),
        ],
      );
      await _open(tester, w, '/find');
      expect(find.byType(PhotographerCard), findsWidgets);
      expect(find.byType(PhotographerCard).evaluate().length, lessThan(10));
    });

    testWidgets('Find with 60 photographers and the unlock gate on (#431)', (
      tester,
    ) async {
      _phone(tester);
      final w = DiscoveryWorld(
        photographers: [
          for (var i = 0; i < 60; i++)
            fixturePhotographer('q$i', name: 'Thợ $i', tomatoCount: 10 + i),
        ],
      );
      await _open(
        tester,
        w,
        '/find',
        extra: AdsWorld(policy: adsOn()).adOverrides,
      );
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -100000),
        100000,
      );
      await tester.pumpAndSettle();
      expect(find.byType(UnlockMoreTile), findsOneWidget);
      await expectIdle(tester);
    });
  });

  group('location and reads', () {
    testWidgets('none of the screens ever asks for permission', (tester) async {
      _phone(tester);
      final w = DiscoveryWorld(status: LocationPermissionStatus.notAsked);
      final router = await _open(tester, w, '/home');
      router.go('/find');
      await tester.pumpAndSettle();
      router.go('/p/a');
      await tester.pumpAndSettle();
      expect(w.location.requestCalls, 0);
      expect(w.location.locationCalls, 0);
    });

    testWidgets('with permission granted, Home and Find share one fix', (
      tester,
    ) async {
      _phone(tester);
      final w = DiscoveryWorld(status: LocationPermissionStatus.granted);
      w.location.location = ApproxLocation(
        lat: 10.7769,
        lng: 106.7009,
        capturedAt: fixtureNow,
      );
      final router = await _open(tester, w, '/home');
      router.go('/find');
      await tester.pumpAndSettle();
      router.go('/home');
      await tester.pumpAndSettle();
      expect(w.location.locationCalls, 1);
    });

    testWidgets('Home does one batch of reads for the bookmarks, no writes', (
      tester,
    ) async {
      _phone(tester);
      final w = DiscoveryWorld();
      await _open(tester, w, '/home');
      expect(w.engagement.readCalls, 1);
      expect(w.engagement.writeCalls, 0);
    });

    testWidgets('the detail screen reads the marks once and follow once', (
      tester,
    ) async {
      _phone(tester);
      final w = DiscoveryWorld();
      await _open(tester, w, '/p/a');
      expect(w.engagement.readCalls, 2);
      expect(w.engagement.writeCalls, 0);
    });
  });

  test(
    'no stream, polling or looping controller in the discovery features',
    () {
      // Plan check `.snapshots(` dropped: Firestore is gone from the app.
      // Two one-shot debounce Timers in explore are user-typing driven and end
      // themselves; they are the only allowed `Timer(`.
      const debounced = {
        'explore/area_picker_sheet.dart',
        'explore/search/explore_search_screen.dart',
      };
      for (final dir in ['home', 'photo', 'find', 'discovery', 'explore']) {
        final root = Directory('lib/features/$dir');
        if (!root.existsSync()) {
          continue;
        }
        for (final f in root.listSync(recursive: true).whereType<File>()) {
          if (!f.path.endsWith('.dart')) {
            continue;
          }
          final src = f.readAsStringSync();
          for (final banned in [
            'StreamProvider',
            'Timer(',
            'Timer.periodic',
            'Stream.periodic',
            'AnimationController',
          ]) {
            if (banned == 'Timer(' && debounced.any(f.path.endsWith)) {
              continue;
            }
            expect(src, isNot(contains(banned)), reason: '${f.path}: $banned');
          }
        }
      }
    },
  );
}
