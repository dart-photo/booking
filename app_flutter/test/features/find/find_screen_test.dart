import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/data/recommendation/availability_lookup.dart';
import 'package:photobooking/data/recommendation/recommendation_models.dart';
import 'package:photobooking/data/recommendation/resilient_recommendation_repository.dart';
import 'package:photobooking/features/ads/unlock_more.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/find/find_screen.dart';

import '../../support/ads_world.dart';
import '../../support/content_fixtures.dart';
import '../../support/discovery_world.dart';
import '../../support/screen_host.dart';

class _Spy extends DelegatingRecommender {
  _Spy(super.inner);
  final signals = <RecommendationSignal>[];
  @override
  Future<void> sendFeedback(List<RecommendationSignal> s) {
    signals.addAll(s);
    return super.sendFeedback(s);
  }
}

/// Answers every photographer page after a delay, like a real network.
class _Slow extends DelegatingRecommender {
  _Slow(super.inner);
  @override
  Future<RecommendationPage> recommendPhotographers(
    RecommendationQuery q,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return super.recommendPhotographers(q);
  }
}

GoRouter _router({String start = '/action'}) => GoRouter(
  initialLocation: start,
  routes: [
    GoRoute(
      path: '/action',
      builder: (_, s) => FindPhotographerScreen(
        initialSpecialty: s.uri.queryParameters['specialty'],
        initialStyle: s.uri.queryParameters['style'],
        initialArea: s.uri.queryParameters['area'],
      ),
    ),
    GoRoute(
      path: '/u/:id',
      builder: (_, s) => Text('profile ${s.pathParameters['id']}'),
    ),
    GoRoute(path: '/u/:id/book', builder: (_, s) => Text('book ${s.uri}')),
    GoRoute(
      path: '/profile/phone',
      builder: (_, s) => Text('phone ${s.uri.queryParameters['returnTo']}'),
    ),
  ],
);

/// A phone: 390 wide, tall enough for several one-column cards.
void _phone(WidgetTester tester, [Size size = const Size(390, 2400)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<GoRouter> _open(
  WidgetTester tester,
  DiscoveryWorld w, {
  String start = '/action',
  double textScale = 1,
  Size size = const Size(390, 2400),
  List<Override> extra = const [],
}) async {
  _phone(tester, size);
  await w.init();
  final router = _router(start: start);
  await tester.pumpWidget(
    screenRouterApp(
      router: router,
      overrides: [...w.overrides, ...extra],
      textScale: textScale,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

double _top(WidgetTester t, String id) =>
    t.getTopLeft(find.byKey(Key('find-card-$id'))).dy;

/// The chip row scrolls sideways: bring the chip into view before using it.
Future<void> _tapChip(WidgetTester tester, String chipKey) async {
  await tester.ensureVisible(find.byKey(Key(chipKey)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(chipKey)));
  await tester.pumpAndSettle();
}

Future<void> _choose(
  WidgetTester tester,
  String chipKey,
  String optionText,
) async {
  await _tapChip(tester, chipKey);
  final option = find.text(optionText);
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no Chụp ngay button while the flag is off', (tester) async {
    await _open(tester, DiscoveryWorld());
    expect(find.byKey(const Key('instant-find-button')), findsNothing);
    expect(find.text('Chụp ngay · tới trong 30–90 phút'), findsNothing);
  });

  testWidgets('with Chụp ngay on, its outline button sits above the count', (
    tester,
  ) async {
    _phone(tester);
    final w = DiscoveryWorld(instantEnabled: true);
    await w.init();
    await tester.pumpWidget(
      screenRouterApp(router: _router(), overrides: w.overrides),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final button = find.byKey(const Key('instant-find-button'));
    expect(button, findsOneWidget);
    expect(
      find.descendant(
        of: button,
        matching: find.text('Chụp ngay · tới trong 30–90 phút'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(button).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.text('4 nhiếp ảnh gia')).dy),
    );
    final sortRow = find.byKey(const Key('find-sort-best'));
    expect(
      tester.getTopLeft(button).dy,
      greaterThan(tester.getBottomLeft(sortRow).dy),
    );
  });

  testWidgets('title, chips, count and the cards in recommended order', (
    tester,
  ) async {
    await _open(tester, DiscoveryWorld());
    expect(find.text('Tìm thợ ảnh'), findsWidgets);
    for (final key in [
      'find-area-chip',
      'find-date',
      'find-service',
      'find-price',
      'find-rating',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    expect(find.text('Chọn khu vực'), findsOneWidget, reason: 'no area yet');
    expect(find.text('4 nhiếp ảnh gia'), findsOneWidget);
    expect(_top(tester, 'p1'), lessThan(_top(tester, 'p2')));
    expect(_top(tester, 'p2'), lessThan(_top(tester, 'p3')));
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('cards show at most two reasons and the ticked name', (
    tester,
  ) async {
    await _open(tester, DiscoveryWorld());
    final p1 = find.byKey(const Key('find-card-p1'));
    expect(
      find.descendant(
        of: p1,
        matching: find.textContaining('Minh Trí', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: p1, matching: find.text('Rảnh T7 03/10')),
      findsOneWidget,
    );
  });

  testWidgets('service sheet: choose "Cưới" and the list narrows', (
    tester,
  ) async {
    await _open(tester, DiscoveryWorld());
    await _choose(tester, 'find-service', 'Cưới');
    expect(
      find.descendant(
        of: find.byKey(const Key('find-service')),
        matching: find.text('Cưới'),
      ),
      findsOneWidget,
    );
    expect(find.text('2 nhiếp ảnh gia'), findsOneWidget);
    expect(find.byKey(const Key('find-card-p3')), findsNothing);
  });

  testWidgets('budget and tomato sheets', (tester) async {
    await _open(tester, DiscoveryWorld());
    await _choose(tester, 'find-price', 'Dưới 2M');
    expect(find.text('2 nhiếp ảnh gia'), findsOneWidget);
    await _choose(tester, 'find-rating', '95%+');
    expect(find.text('1 nhiếp ảnh gia'), findsOneWidget);
    expect(find.byKey(const Key('find-card-p1')), findsOneWidget);
  });

  Finder tomatoIconInChip() => find.descendant(
    of: find.byKey(const Key('find-rating')),
    matching: find.byType(VerdictIcon),
  );

  testWidgets('the chip reads 90%+ with the tomato icon after picking 90', (
    tester,
  ) async {
    await _open(tester, DiscoveryWorld());
    final chip = find.byKey(const Key('find-rating'));
    expect(
      find.descendant(of: chip, matching: find.text('Đánh giá')),
      findsOneWidget,
    );
    expect(tomatoIconInChip(), findsNothing);

    await _choose(tester, 'find-rating', '90%+');
    expect(
      find.descendant(of: chip, matching: find.text('90%+')),
      findsOneWidget,
    );
    expect(tomatoIconInChip(), findsOneWidget);
    expect(
      tester.widget<VerdictIcon>(tomatoIconInChip()).kind,
      VerdictKind.tomato,
    );
  });

  testWidgets('the set chip reads "Từ 90% cà chua" to a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester, DiscoveryWorld());
    await _choose(tester, 'find-rating', '90%+');
    expect(find.bySemanticsLabel('Từ 90% cà chua'), findsOneWidget);
    expect(find.bySemanticsLabel('90%+'), findsNothing);
    handle.dispose();
  });

  testWidgets(
    'the sheet is titled "Tỷ lệ hài lòng" and offers 80%+, 90%+, 95%+',
    (tester) async {
      await _open(tester, DiscoveryWorld());
      await _tapChip(tester, 'find-rating');
      expect(find.text('Tỷ lệ hài lòng'), findsOneWidget);
      for (final t in ['80%+', '90%+', '95%+']) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.text('Mọi đánh giá'), findsOneWidget);
    },
  );

  testWidgets('clearing the chip resets minTomatoPct', (tester) async {
    await _open(tester, DiscoveryWorld());
    await _choose(tester, 'find-rating', '95%+');
    expect(find.text('1 nhiếp ảnh gia'), findsOneWidget);

    await _choose(tester, 'find-rating', 'Mọi đánh giá');
    final chip = find.byKey(const Key('find-rating'));
    expect(
      find.descendant(of: chip, matching: find.text('Đánh giá')),
      findsOneWidget,
    );
    expect(tomatoIconInChip(), findsNothing);
    expect(find.text('4 nhiếp ảnh gia'), findsOneWidget);
  });

  testWidgets('sort by price puts the cheapest first', (tester) async {
    await _open(tester, DiscoveryWorld());
    await tester.tap(find.byKey(const Key('find-sort-price')));
    await tester.pumpAndSettle();
    expect(_top(tester, 'p3'), lessThan(_top(tester, 'p1')));
    expect(_top(tester, 'p1'), lessThan(_top(tester, 'p4')));
    expect(_top(tester, 'p4'), lessThan(_top(tester, 'p2')));
  });

  testWidgets(
    'a picked day drops busy photographers and names the day on the buttons',
    (tester) async {
      final w = DiscoveryWorld();
      await w.init();
      w.availability.set('p2', '2026-10-03', DayAvailability.booked);
      _phone(tester);
      final router = _router();
      await tester.pumpWidget(
        screenRouterApp(router: router, overrides: w.overrides),
      );
      await tester.pumpAndSettle();
      await _tapChip(tester, 'find-date');
      await tester.tap(find.text('3').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('date-done')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('find-date')),
          matching: find.text('T7 03/10'),
        ),
        findsOneWidget,
      );
      expect(find.text('3 nhiếp ảnh gia rảnh T7 03/10'), findsOneWidget);
      expect(find.byKey(const Key('find-card-p2')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('find-card-p1')),
          matching: find.text('Rảnh 03/10'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('find-card-p1')),
          matching: find.text('Đặt T7'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('card-book-p1')));
      await tester.pumpAndSettle();
      expect(find.text('book /u/p1/book?date=2026-10-03'), findsOneWidget);
    },
  );

  testWidgets('clearing the day from its sheet brings everyone back', (
    tester,
  ) async {
    await _open(tester, DiscoveryWorld());
    await _tapChip(tester, 'find-date');
    await tester.tap(find.byKey(const Key('date-done')));
    await tester.pumpAndSettle();
    await _tapChip(tester, 'find-date');
    await tester.tap(find.byKey(const Key('date-clear')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('find-date')),
        matching: find.text('Ngày'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('dismissing a sheet changes nothing', (tester) async {
    await _open(tester, DiscoveryWorld());
    await _tapChip(tester, 'find-service');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('4 nhiếp ảnh gia'), findsOneWidget);
  });

  testWidgets(
    'no match: say so, offer to clear the filters, and clearing works',
    (tester) async {
      await _open(tester, DiscoveryWorld());
      await _choose(tester, 'find-service', 'Ẩm thực');
      expect(find.text('Chưa có ai khớp bộ lọc'), findsOneWidget);
      await tester.tap(find.text('Xoá bộ lọc'));
      await tester.pumpAndSettle();
      expect(find.text('4 nhiếp ảnh gia'), findsOneWidget);
    },
  );

  testWidgets('a down remote recommender shows the quiet fallback note', (
    tester,
  ) async {
    await _open(
      tester,
      DiscoveryWorld(
        recommenderFactory: (x) => ResilientRecommendationRepository(
          primary: ThrowingRecommender(),
          fallback: x.localRecommender(),
        ),
      ),
    );
    expect(
      find.text('Đang xếp theo điểm cà chua và khoảng cách'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('find-card-p1')), findsOneWidget);
  });

  testWidgets('the local ranking alone shows no note', (tester) async {
    await _open(tester, DiscoveryWorld());
    expect(
      find.text('Đang xếp theo điểm cà chua và khoảng cách'),
      findsNothing,
    );
  });

  testWidgets(
    'opening a profile sends a click signal; booking goes through the phone gate',
    (tester) async {
      late _Spy spy;
      final w = DiscoveryWorld(
        recommenderFactory: (x) => spy = _Spy(x.localRecommender()),
        hasPhone: false,
      );
      await _open(tester, w);
      await tester.tap(find.byKey(const Key('card-book-p1')));
      await tester.pumpAndSettle();
      expect(find.text('phone /u/p1/book'), findsOneWidget);
      final router = _router();
      await tester.pumpWidget(
        screenRouterApp(router: router, overrides: w.overrides),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('card-profile-p2')));
      await tester.pumpAndSettle();
      expect(find.text('profile p2'), findsOneWidget);
      expect(spy.signals.single.photographerId, 'p2');
    },
  );

  testWidgets(
    'the pin in the bar opens the area picker, and an area becomes the chip',
    (tester) async {
      await _open(tester, DiscoveryWorld());
      await tester.tap(find.byKey(const Key('find-area')));
      await tester.pumpAndSettle();
      expect(find.text('Chọn khu vực của bạn'), findsOneWidget);
      await tester.tap(find.byKey(const Key('area-hcm-q1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('area-use')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('find-area-chip')),
          matching: find.text('Quận 1, TP.HCM'),
        ),
        findsOneWidget,
      );
      expect(find.text('4 nhiếp ảnh gia'), findsOneWidget);
    },
  );

  group('links from Explore', () {
    testWidgets('?specialty= applies a service filter', (tester) async {
      await _open(tester, DiscoveryWorld(), start: '/action?specialty=wedding');
      expect(
        find.descendant(
          of: find.byKey(const Key('find-service')),
          matching: find.text('Cưới'),
        ),
        findsOneWidget,
      );
      expect(find.text('2 nhiếp ảnh gia'), findsOneWidget);
    });

    testWidgets(
      '?style= applies a style filter with its own chip that clears on tap',
      (tester) async {
        await _open(tester, DiscoveryWorld(), start: '/action?style=film');
        expect(find.byKey(const Key('find-style')), findsOneWidget);
        expect(find.text('1 nhiếp ảnh gia'), findsOneWidget);
        await _tapChip(tester, 'find-style');
        expect(find.byKey(const Key('find-style')), findsNothing);
        expect(find.text('4 nhiếp ảnh gia'), findsOneWidget);
      },
    );

    testWidgets('?area= selects that area for good', (tester) async {
      final w = DiscoveryWorld();
      await _open(tester, w, start: '/action?area=hcm-q1');
      final saved =
          jsonDecode(w.prefs.getString(LocationController.areaKey)!) as Map;
      expect(saved['id'], 'hcm-q1');
      expect(
        find.descendant(
          of: find.byKey(const Key('find-area-chip')),
          matching: find.text('Quận 1, TP.HCM'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a new link while the screen is open changes the filter', (
      tester,
    ) async {
      final router = await _open(
        tester,
        DiscoveryWorld(),
        start: '/action?specialty=wedding',
      );
      router.go('/action?specialty=family');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('find-service')),
          matching: find.text('Gia đình'),
        ),
        findsOneWidget,
      );
      expect(find.text('1 nhiếp ảnh gia'), findsOneWidget);
    });
  });

  testWidgets('paging: "20+" first, all after scrolling to the end', (
    tester,
  ) async {
    final w = DiscoveryWorld(
      photographers: [
        for (var i = 0; i < 30; i++)
          fixturePhotographer(
            'p${i.toString().padLeft(2, '0')}',
            name: 'Thợ $i',
            tomatoCount: 10 + i,
          ),
      ],
    );
    await _open(tester, w);
    expect(find.text('20+ nhiếp ảnh gia'), findsOneWidget);
    // More reviews rank higher, so p00 is the last card.
    await tester.scrollUntilVisible(
      find.byKey(const Key('find-card-p00')),
      600,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
      maxScrolls: 200,
    );
    await tester.pumpAndSettle();
    // The count line is at the top: scroll back up to read it.
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 100000),
      100000,
    );
    await tester.pumpAndSettle();
    expect(find.text('30 nhiếp ảnh gia'), findsOneWidget);
  });

  testWidgets(
    'a tomato-filtered first page that does not fill the screen loads the next',
    (tester) async {
      // Page one keeps a single photographer after the tomato filter, so
      // nothing scrolls; the next page must still be requested.
      final w = DiscoveryWorld(
        photographers: [
          for (var i = 0; i < 19; i++)
            fixturePhotographer(
              'a${i.toString().padLeft(2, '0')}',
              tomatoCount: 925,
              brickCount: 75,
              completed: 500,
            ),
          fixturePhotographer(
            'b00',
            tomatoCount: 481,
            brickCount: 19,
            completed: 250,
          ),
          for (var i = 0; i < 20; i++)
            fixturePhotographer(
              'c${i.toString().padLeft(2, '0')}',
              tomatoCount: 10,
              completed: 5,
            ),
        ],
      );
      await _open(tester, w);
      await _choose(tester, 'find-rating', '95%+');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('find-card-b00')), findsOneWidget);
      expect(find.byKey(const Key('find-card-c00')), findsOneWidget);
      expect(find.text('21 nhiếp ảnh gia'), findsOneWidget);
    },
  );

  testWidgets('a filter chosen after the first page never shows stale cards', (
    tester,
  ) async {
    // Every page takes 200 ms: the viewport fill must not page from the old
    // list while the filter reload is still running.
    final w = DiscoveryWorld(
      photographers: [
        for (var i = 0; i < 15; i++)
          fixturePhotographer(
            'h${i.toString().padLeft(2, '0')}',
            tomatoCount: 1000 - i,
            score: 0.95,
            completed: 500,
          ),
        for (var i = 0; i < 15; i++)
          fixturePhotographer(
            'l${i.toString().padLeft(2, '0')}',
            tomatoCount: 400 - i,
            brickCount: 100,
            score: 0.75,
            completed: 250,
          ),
      ],
      recommenderFactory: (x) => _Slow(x.localRecommender()),
    );
    await _open(tester, w);
    await _choose(tester, 'find-rating', '95%+');
    // Timers do not schedule frames: pump through the 200 ms pages by hand.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      find.textContaining(RegExp(r'^15\+? nhiếp ảnh gia$')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('find-card-h00')), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      expect(
        find.byKey(Key('find-card-l${i.toString().padLeft(2, '0')}')),
        findsNothing,
      );
    }
  });

  testWidgets('a failing load shows the retry', (tester) async {
    final w = DiscoveryWorld();
    await w.init();
    w.photographers.failWith = StateError('offline');
    _phone(tester);
    await tester.pumpWidget(
      screenRouterApp(router: _router(), overrides: w.overrides),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Không tải được danh sách. Kiểm tra mạng rồi thử lại.'),
      findsOneWidget,
    );
    w.photographers.failWith = null;
    await tester.tap(find.byKey(const Key('error-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('find-card-p1')), findsOneWidget);
  });

  for (final b in Brightness.values) {
    testWidgets('fits 320x640 at 1.3x on ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // Chụp ngay on, as shipped since #202: the S02.06 button fits too.
      final w = DiscoveryWorld(instantEnabled: true);
      await w.init();
      await tester.pumpWidget(
        screenRouterApp(
          router: _router(),
          overrides: w.overrides,
          textScale: 1.3,
          brightness: b,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('instant-find-button')), findsOneWidget);
      await _tapChip(tester, 'find-service');
      expect(tester.takeException(), isNull, reason: 'the sheet fits too');
    });
  }

  testWidgets('from 600dp the cards use two columns', (tester) async {
    await _open(tester, DiscoveryWorld(), size: const Size(900, 1200));
    final a = tester.getTopLeft(find.byKey(const Key('find-card-p1')));
    final b = tester.getTopLeft(find.byKey(const Key('find-card-p2')));
    expect(a.dy, b.dy);
    expect(b.dx, greaterThan(a.dx));
  });

  // #431: five photographers free, then one ad per five more.
  group('unlock batches (#431)', () {
    /// Counts every photographer page asked of the recommender.
    late _Counting counting;

    DiscoveryWorld world(int n) => DiscoveryWorld(
      photographers: [
        for (var i = 0; i < n; i++)
          fixturePhotographer(
            'p${i.toString().padLeft(2, '0')}',
            name: 'Thợ $i',
            tomatoCount: 100 - i,
          ),
      ],
      recommenderFactory: (x) => counting = _Counting(x.localRecommender()),
    );

    /// Tall enough to build every card of a 10-card window.
    const tall = Size(390, 8000);

    int cards(WidgetTester tester) =>
        find.byType(PhotographerCard).evaluate().length;

    Finder tile() => find.byType(UnlockMoreTile);

    Future<void> unlock(WidgetTester tester) async {
      await tester.ensureVisible(tile());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: tile(), matching: find.byType(AppButton)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('ads off → all items visible, no tile', (tester) async {
      await _open(tester, world(12), size: tall);
      expect(cards(tester), 12);
      expect(tile(), findsNothing);
    });

    testWidgets('unlock on, 20 items → 5 cards + tile', (tester) async {
      final ads = AdsWorld(policy: adsOn());
      await _open(tester, world(20), size: tall, extra: ads.adOverrides);
      expect(cards(tester), 5);
      expect(tile(), findsOneWidget);
      expect(find.text('Xem thêm 5 thợ'), findsOneWidget);
      // The tile follows the fifth card.
      expect(tester.getTopLeft(tile()).dy, greaterThan(_top(tester, 'p04')));
    });

    testWidgets('tap → sheet → Tiếp tục → 10 cards', (tester) async {
      final ads = AdsWorld(
        policy: adsOn(),
        next: sponsoredAd(slot: SponsoredSlot.unlock),
      );
      await _open(tester, world(20), size: tall, extra: ads.adOverrides);
      await unlock(tester);
      expect(find.text('Được tài trợ'), findsOneWidget);
      await tester.tap(find.byKey(const Key('unlock-continue')));
      await tester.pumpAndSettle();
      expect(cards(tester), 10);
      expect(tile(), findsOneWidget);
      expect(ads.repo.recorded.last, ('sad_1', SponsoredEvent.completion));
    });

    testWidgets('no-fill → unlocks anyway', (tester) async {
      final ads = AdsWorld(policy: adsOn());
      await _open(tester, world(20), size: tall, extra: ads.adOverrides);
      await unlock(tester);
      expect(find.byKey(const Key('unlock-continue')), findsNothing);
      expect(cards(tester), 10);
    });

    testWidgets('the last batch hides the tile', (tester) async {
      final ads = AdsWorld(policy: adsOn());
      await _open(tester, world(8), size: tall, extra: ads.adOverrides);
      expect(cards(tester), 5);
      await unlock(tester);
      expect(cards(tester), 8);
      expect(tile(), findsNothing);
    });

    testWidgets('changing sort resets to 5', (tester) async {
      final ads = AdsWorld(policy: adsOn());
      await _open(tester, world(20), size: tall, extra: ads.adOverrides);
      await unlock(tester);
      expect(cards(tester), 10);
      await tester.ensureVisible(find.byKey(const Key('find-sort-price')));
      await tester.tap(find.byKey(const Key('find-sort-price')));
      await tester.pumpAndSettle();
      expect(cards(tester), 5);
      expect(tile(), findsOneWidget);
    });

    testWidgets('scrolling to the end while gated does not call loadMore', (
      tester,
    ) async {
      final ads = AdsWorld(policy: adsOn());
      await _open(tester, world(30), extra: ads.adOverrides);
      expect(counting.pages, 1);
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -100000),
        100000,
      );
      await tester.pumpAndSettle();
      expect(counting.pages, 1);
    });

    testWidgets('after unlocking past 20 the next page loads', (tester) async {
      final ads = AdsWorld(policy: adsOn());
      await _open(
        tester,
        world(30),
        size: const Size(390, 16000),
        extra: ads.adOverrides,
      );
      for (var i = 0; i < 3; i++) {
        await unlock(tester);
      }
      expect(cards(tester), 20);
      // Not gated at exactly 20 shown: the next page may already load.
      await unlock(tester);
      expect(counting.pages, 2);
      expect(cards(tester), 25);
      expect(tile(), findsOneWidget);
    });
  });
}

/// Counts the photographer pages asked for.
class _Counting extends DelegatingRecommender {
  _Counting(super.inner);
  int pages = 0;
  @override
  Future<RecommendationPage> recommendPhotographers(RecommendationQuery q) {
    pages++;
    return super.recommendPhotographers(q);
  }
}
