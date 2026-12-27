import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/app/spot_walk_host.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_gate.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_sheet.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import '../../support/walk_world.dart';

void main() {
  late WalkWorld w;
  late GoRouter router;
  late StreamController<WalkItem> finished;

  setUp(() async {
    w = await WalkWorld.create();
    finished = StreamController<WalkItem>();
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        // Before the catch-all below, as in the app.
        GoRoute(
          path: '/spots/walk/review',
          builder: (_, s) =>
              Scaffold(body: Text('review ${s.uri.queryParameters['id']}')),
        ),
        GoRoute(
          path: '/:rest(.*)',
          builder: (_, s) => Scaffold(body: Text('page ${s.uri.path}')),
        ),
      ],
    );
  });
  // Not awaited: without a listener it never completes.
  tearDown(() => unawaited(finished.close()));

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...w.overrides,
          routerProvider.overrideWithValue(router),
          walkSessionFinishedProvider.overrideWith((_) => finished.stream),
        ],
        child: SpotWalkHost(
          child: MaterialApp.router(
            routerConfig: router,
            theme: brightness == Brightness.dark
                ? buildDarkTheme()
                : buildLightTheme(),
            locale: const Locale('vi'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final sheet = find.byType(WalkPromptSheet);

  /// The map closes and leaves [item].
  Future<void> finish(WidgetTester tester, WalkItem item) async {
    w.keep(item);
    finished.add(item);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('a known spot: one tap sends, no other screen', (tester) async {
    await pump(tester);
    await finish(tester, w.item(fill: true));
    expect(find.text('Bạn vừa đi 640 m quanh Đồi chè Cầu Đất'), findsOneWidget);
    expect(find.text('Góp lối đi này cho bản đồ?'), findsOneWidget);
    expect(
      find.text(
        'Khi gửi, bạn xác nhận đây là nơi công cộng, ai cũng vào được.',
      ),
      findsOneWidget,
    );
    await tap(tester, 'walk-prompt-go');
    expect(w.memory.items['w1']!.state, WalkItemState.queued);
    expect(find.text('Đã gửi. Kết quả sẽ báo ở Thông báo.'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);
    expect(sheet, findsNothing);
  });

  testWidgets('"Xem lại" opens S29.15 and sends nothing', (tester) async {
    await pump(tester);
    await finish(tester, w.item(fill: true));
    await tap(tester, 'walk-prompt-review');
    expect(find.text('review w1'), findsOneWidget);
    expect(w.memory.items['w1']!.state, WalkItemState.candidate);
  });

  testWidgets('a new place goes to S29.15', (tester) async {
    await pump(tester);
    await finish(tester, w.item());
    expect(
      find.text('Bạn vừa đi 640 m quanh một nơi chưa có trên bản đồ'),
      findsOneWidget,
    );
    expect(find.text('Thêm tên và một ảnh?'), findsOneWidget);
    expect(find.text('Gửi'), findsNothing);
    await tap(tester, 'walk-prompt-go');
    expect(find.text('review w1'), findsOneWidget);
  });

  testWidgets('"Bỏ" deletes it and leaves the spot alone for 30 days', (
    tester,
  ) async {
    await pump(tester);
    await finish(tester, w.item(fill: true));
    await tap(tester, 'walk-prompt-drop');
    expect(w.memory.items, isEmpty);

    w.now = w.now.add(const Duration(days: 29));
    await finish(tester, w.item(id: 'w2', fill: true));
    expect(sheet, findsNothing);
    expect(w.memory.items, contains('w2'), reason: 'it waits in S29.16');

    w.now = w.now.add(const Duration(days: 1, minutes: 1));
    await finish(tester, w.item(id: 'w3', fill: true));
    expect(sheet, findsOneWidget);
  });

  testWidgets('a tap outside keeps it; the next one waits for tomorrow', (
    tester,
  ) async {
    await pump(tester);
    await finish(tester, w.item(fill: true));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(w.memory.items['w1']!.state, WalkItemState.candidate);
    expect(w.prefs.getString(walkSkipKey(walkUid)), isNull);

    // walkStart is 10:00 in Vietnam: 23:59 is still the same day.
    w.now = w.now.add(const Duration(hours: 13, minutes: 59));
    await finish(tester, w.item(id: 'w2', fill: true));
    expect(sheet, findsNothing);
    w.now = w.now.add(const Duration(minutes: 1));
    await finish(tester, w.item(id: 'w3', fill: true));
    expect(sheet, findsOneWidget);
  });

  testWidgets('the meeting and job maps never ask', (tester) async {
    await pump(tester);
    await finish(tester, w.item(fill: true, source: WalkSource.meetMap));
    await finish(tester, w.item(fill: true, source: WalkSource.jobRoute));
    expect(sheet, findsNothing);
    expect(w.prefs.getString(walkPromptedKey(walkUid)), isNull);
  });

  testWidgets('not over paying, signing in, a map or another sheet', (
    tester,
  ) async {
    await pump(tester);
    for (final path in ['/b/b1/pay', '/login', '/spots/s1/map']) {
      router.go(path);
      await tester.pumpAndSettle();
      await finish(tester, w.item(id: path, fill: true));
      expect(sheet, findsNothing, reason: path);
    }
    router.go('/');
    await tester.pumpAndSettle();
    final context = tester.element(find.text('home'));
    unawaited(
      showAppSheet<void>(context, builder: (_) => const Text('another')),
    );
    await tester.pumpAndSettle();
    await finish(tester, w.item(id: 'covered', fill: true));
    expect(sheet, findsNothing);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    // None of these used up the question of the day.
    await finish(tester, w.item(fill: true));
    expect(sheet, findsOneWidget);
  });

  testWidgets('a walk deleted meanwhile is not asked about', (tester) async {
    await pump(tester);
    finished.add(w.item(fill: true));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  test('where the question may open', () {
    for (final p in ['/', '/explore', '/spots', '/spots/s1', '/p/x']) {
      expect(walkPromptFits(p), isTrue, reason: p);
    }
    for (final p in [
      '/register',
      '/account/restore',
      '/verify/phone',
      '/instant/r1/pay',
      '/jobs/j1/applications/q1/pay',
      '/u/u1/book',
      '/e/e1/pay/r1',
      '/spots/s1/tickets',
      '/spots/s1/map/route',
      '/spots/walk/review',
    ]) {
      expect(walkPromptFits(p), isFalse, reason: p);
    }
  });

  group('320 dp at text scale 1.3', () {
    for (final brightness in Brightness.values) {
      for (final fill in [true, false]) {
        testWidgets('${brightness.name}, fill: $fill', (tester) async {
          w.walks.rewards = const MyFeeRewards(
            available: 0,
            grantedThisMonth: 0,
            monthlyCap: 3,
            active: false,
          );
          await pump(
            tester,
            size: const Size(320, 640),
            textScale: 1.3,
            brightness: brightness,
          );
          await finish(tester, w.item(fill: fill));
          expect(sheet, findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.byKey(const Key('walk-prompt-drop')));
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        });
      }
    }
  });
}
