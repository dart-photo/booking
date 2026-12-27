import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/features/spot_walks/my_spot_walks_screen.dart';

import '../../support/screen_host.dart';
import '../../support/walk_world.dart';

const _retry = 'Chưa tải được phần đã gửi. Thử lại';

void main() {
  late WalkWorld w;
  setUp(() async => w = await WalkWorld.create());

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    Brightness brightness = Brightness.dark,
    List<Override> extra = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget stub(BuildContext _, GoRouterState s) =>
        Scaffold(body: Text('stub ${s.uri}'));
    final router = GoRouter(
      initialLocation: '/me/spot-walks',
      routes: [
        GoRoute(
          path: '/me/spot-walks',
          builder: (_, _) => const MySpotWalksScreen(),
        ),
        for (final p in [
          '/profile',
          '/settings/privacy',
          '/spots/walk/review',
          '/spots/:id',
          '/spots/:id/map',
        ])
          GoRoute(path: p, builder: stub),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [...w.overrides, ...extra],
        textScale: textScale,
        brightness: brightness,
      ),
    );
    await tester.pumpAndSettle();
  }

  SpotWalk sent(
    SpotWalkStatus status, {
    String id = 's1',
    SpotWalkKind kind = SpotWalkKind.newSpot,
    SpotWalkReason? reason,
    String? target,
    String? existing,
    String? spotId,
    FeeRewardStatus? reward,
    int hoursAgo = 0,
  }) => SpotWalk(
    id: id,
    kind: kind,
    status: status,
    name: 'Đồi $id',
    reason: reason,
    targetSpotId: target,
    existingSpotId: existing,
    spotId: spotId,
    reward: reward,
    createdAt: w.now.subtract(Duration(hours: hoursAgo)),
  );

  void serve(List<SpotWalk> walks) => w.walks.page = SpotWalkPage(items: walks);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('statuses', () {
    for (final (state, label) in [
      (WalkItemState.candidate, 'Chưa gửi'),
      (WalkItemState.queued, 'Chờ mạng'),
      (WalkItemState.needsFix, 'Cần sửa'),
      (WalkItemState.pausedAuth, 'Chờ đăng nhập lại'),
    ]) {
      testWidgets('on the phone: ${state.name}', (tester) async {
        w.keep(w.item(fill: true, state: state));
        await pump(tester);
        expect(find.text(label), findsOneWidget);
        expect(find.text('Bổ sung · 640 m'), findsOneWidget);
        expect(find.text('Đồi chè Cầu Đất'), findsOneWidget);
      });
    }

    for (final (status, label) in [
      (SpotWalkStatus.processing, 'Đang xử lý'),
      (SpotWalkStatus.needsReview, 'Đang kiểm tra'),
      (SpotWalkStatus.published, 'Đã lên bản đồ'),
      (SpotWalkStatus.rejected, 'Không đạt'),
      (SpotWalkStatus.removed, 'Đã gỡ'),
    ]) {
      testWidgets('sent: ${status.name}', (tester) async {
        serve([sent(status)]);
        await pump(tester);
        expect(find.text(label), findsOneWidget);
        expect(find.textContaining('Điểm mới · '), findsOneWidget);
      });
    }

    testWidgets('a border recorded again says so', (tester) async {
      serve([
        sent(SpotWalkStatus.processing, kind: SpotWalkKind.refineBorder),
      ]);
      await pump(tester);
      expect(find.textContaining('Sửa ranh giới · '), findsOneWidget);
    });

    testWidgets('"Cần sửa" says what is wrong and opens S29.15', (
      tester,
    ) async {
      w.keep(
        w.item(
          name: 'Vườn hồng',
          state: WalkItemState.needsFix,
          lastError: const QueueError('phone_required'),
        ),
      );
      await pump(tester);
      expect(find.textContaining('Tự xoá sau'), findsNothing);
      await tapText(tester, 'Vườn hồng');
      expect(find.text('stub /spots/walk/review?id=w1'), findsOneWidget);
    });
  });

  testWidgets('"Chưa gửi" counts down and opens S29.15', (tester) async {
    w.keep(w.item());
    w.now = w.now.add(const Duration(days: 2));
    await pump(tester);
    expect(find.text('Tự xoá sau 5 ngày'), findsOneWidget);
    await tapText(tester, 'Điểm chưa đặt tên');
    expect(find.text('stub /spots/walk/review?id=w1'), findsOneWidget);
  });

  group('reward card', () {
    final card = find.byKey(const Key('walk-rewards'));
    MyFeeRewards rewards({int available = 2, int cap = 3, bool on = true}) =>
        MyFeeRewards(
          available: available,
          grantedThisMonth: 0,
          monthlyCap: cap,
          active: on,
        );

    testWidgets('counts the rewards', (tester) async {
      w.walks.rewards = rewards();
      await pump(tester);
      expect(find.text('Bạn có 2 lần giảm giá'), findsOneWidget);
      expect(find.textContaining('tự trừ ở đơn'), findsOneWidget);
    });

    testWidgets('S29.16-feeoff says when they can be used', (tester) async {
      w.walks.rewards = rewards(on: false);
      await pump(tester);
      expect(
        find.text('Dùng được khi ứng dụng bắt đầu thu phí. Không hết hạn.'),
        findsOneWidget,
      );
    });

    for (final (name, r) in [
      ('none available', rewards(available: 0)),
      ('rewards are off', rewards(cap: 0)),
    ]) {
      testWidgets('hidden: $name', (tester) async {
        w.walks.rewards = r;
        await pump(tester);
        expect(card, findsNothing);
      });
    }
  });

  group('what a sent row leads to', () {
    testWidgets('published: the spot, and it cannot be deleted', (
      tester,
    ) async {
      serve([sent(SpotWalkStatus.published, spotId: 'sp9')]);
      await pump(tester);
      expect(find.byType(PopupMenuButton<void>), findsNothing);
      // A long press is a slow tap here: it opens the spot too.
      await tester.longPress(find.text('Đồi s1'));
      await tester.pumpAndSettle();
      expect(find.text('Xoá đóng góp này?'), findsNothing);
      expect(find.text('stub /spots/sp9'), findsOneWidget);
    });

    testWidgets('removed: why, the reward taken back, no delete', (
      tester,
    ) async {
      serve([
        sent(
          SpotWalkStatus.removed,
          reason: SpotWalkReason.notPublicPlace,
          reward: FeeRewardStatus.revoked,
        ),
      ]);
      await pump(tester);
      expect(
        find.text(
          'Đây không phải nơi công cộng. '
          'Lần giảm giá của điểm này đã thu lại.',
        ),
        findsOneWidget,
      );
      expect(find.byType(PopupMenuButton<void>), findsNothing);
      await tester.longPress(find.text('Đồi s1'));
      await tester.pumpAndSettle();
      expect(find.text('Xoá đóng góp này?'), findsNothing);
    });

    testWidgets('removed with a used reward says nothing about it', (
      tester,
    ) async {
      serve([sent(SpotWalkStatus.removed, reward: FeeRewardStatus.used)]);
      await pump(tester);
      expect(find.textContaining('đã thu lại'), findsNothing);
    });

    testWidgets('already there: "Xem điểm"', (tester) async {
      serve([
        sent(
          SpotWalkStatus.rejected,
          reason: SpotWalkReason.alreadyExists,
          existing: 'sp7',
        ),
      ]);
      await pump(tester);
      expect(find.text('Nơi này đã có trên bản đồ.'), findsOneWidget);
      expect(find.text('Mở bản đồ'), findsNothing);
      await tapText(tester, 'Xem điểm');
      expect(find.text('stub /spots/sp7'), findsOneWidget);
    });

    testWidgets('a rejected fill: "Mở bản đồ", nothing to record again', (
      tester,
    ) async {
      serve([
        sent(
          SpotWalkStatus.rejected,
          kind: SpotWalkKind.fillGap,
          reason: SpotWalkReason.tooShort,
          target: 'sp5',
        ),
      ]);
      await pump(tester);
      expect(find.text('Đường đi quá ngắn để vẽ bản đồ.'), findsOneWidget);
      expect(find.textContaining('Ghi '), findsNothing);
      await tapText(tester, 'Mở bản đồ');
      expect(find.text('stub /spots/sp5/map'), findsOneWidget);
    });

    testWidgets('a rejected new spot has no button', (tester) async {
      serve([sent(SpotWalkStatus.rejected, reason: SpotWalkReason.poorGps)]);
      await pump(tester);
      expect(find.text('GPS không đủ chính xác.'), findsOneWidget);
      expect(find.text('Mở bản đồ'), findsNothing);
      expect(find.text('Xem điểm'), findsNothing);
      expect(find.textContaining('Ghi '), findsNothing);
    });
  });

  group('delete', () {
    testWidgets('a walk on the phone, by long press', (tester) async {
      w.keep(w.item(name: 'Vườn hồng'));
      await pump(tester);
      await tester.longPress(find.text('Vườn hồng'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Xoá đóng góp');
      expect(w.memory.items, isEmpty);
      expect(find.text('Vườn hồng'), findsNothing);
      expect(find.byKey(const Key('my-walks-empty')), findsOneWidget);
    });

    testWidgets('a sent walk, from the menu', (tester) async {
      serve([sent(SpotWalkStatus.needsReview)]);
      await pump(tester);
      await tester.tap(find.byKey(const Key('walk-menu-sent-s1')));
      await tester.pumpAndSettle();
      await tapText(tester, 'Xoá đóng góp');
      await tapText(tester, 'Xoá đóng góp');
      expect(w.walks.deletes, ['s1']);
      expect(find.text('Đồi s1'), findsNothing);
    });

    testWidgets('409: says why and shows what the server has now', (
      tester,
    ) async {
      serve([sent(SpotWalkStatus.processing)]);
      await pump(tester);
      w.walks.deleteError = const ApiException(409, 'conflict');
      await tester.longPress(find.text('Đồi s1'));
      await tester.pumpAndSettle();
      // The live channel missed it; only a read tells.
      w.walks.quietPage = SpotWalkPage(
        items: [sent(SpotWalkStatus.published, spotId: 'sp9')],
      );
      await tapText(tester, 'Xoá đóng góp');
      expect(find.text('Xoá đóng góp này?'), findsNothing);
      expect(
        find.text('Bản ghi này đã lên bản đồ nên không xoá được.'),
        findsOneWidget,
      );
      expect(find.text('Đã lên bản đồ'), findsOneWidget);
      expect(find.text('Đang xử lý'), findsNothing);
    });
  });

  group('S29.16-empty', () {
    testWidgets('explains, and offers the switch without a consent', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Bạn chưa góp đường đi nào.'), findsOneWidget);
      expect(
        find.text(
          'Mở bản đồ điểm chụp và đi bộ quanh đó; khi có đoạn dùng được, '
          'app sẽ hỏi bạn.',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Bật góp đường đi');
      expect(find.text('stub /settings/privacy'), findsOneWidget);
    });

    testWidgets('no button once agreed', (tester) async {
      await pump(
        tester,
        extra: [
          walkConsentProvider(walkUid).overrideWithBuild(
            (_, _) => WalkConsent.granted,
          ),
        ],
      );
      expect(find.text('Bạn chưa góp đường đi nào.'), findsOneWidget);
      expect(find.text('Bật góp đường đi'), findsNothing);
    });

    testWidgets('no button while the feature is off: S22.03 has no switch', (
      tester,
    ) async {
      w.enabled = false;
      await pump(tester);
      expect(find.byKey(const Key('my-walks-empty')), findsOneWidget);
      expect(find.text('Bật góp đường đi'), findsNothing);
    });
  });

  testWidgets('feature off: a walk on the phone still opens and deletes', (
    tester,
  ) async {
    w.keep(w.item(name: 'Vườn hồng'));
    w.enabled = false;
    await pump(tester);
    expect(find.byKey(const Key('walk-menu-local-w1')), findsOneWidget);
    await tapText(tester, 'Vườn hồng');
    expect(find.text('stub /spots/walk/review?id=w1'), findsOneWidget);
  });

  testWidgets('offline: the phone still shows its walks, and retries', (
    tester,
  ) async {
    w.keep(w.item(name: 'Vườn hồng'));
    w.walks.watchError = const ApiException(0, ApiException.network);
    await pump(tester);
    expect(find.text('Vườn hồng'), findsOneWidget);
    expect(find.byKey(const Key('my-walks-empty')), findsNothing);
    w.walks.watchError = null;
    serve([sent(SpotWalkStatus.processing)]);
    await tapText(tester, _retry);
    expect(find.text(_retry), findsNothing);
    expect(find.text('Đồi s1'), findsOneWidget);
    expect(find.text('Vườn hồng'), findsOneWidget);
  });

  testWidgets('scrolling to the end reads the next page once', (tester) async {
    w.walks.page = SpotWalkPage(
      items: [
        for (var i = 0; i < 20; i++)
          sent(SpotWalkStatus.processing, id: 'a$i', hoursAgo: i),
      ],
      next: 'n1',
    );
    w.walks.laterPages['n1'] = SpotWalkPage(
      items: [sent(SpotWalkStatus.processing, id: 'b0', hoursAgo: 30)],
    );
    await pump(tester);
    expect(w.walks.cursors, isEmpty);
    await tester.scrollUntilVisible(
      find.text('Đồi b0'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(w.walks.cursors, ['n1']);
  });

  testWidgets('a page that does not fill the screen asks for the next', (
    tester,
  ) async {
    w.walks.page = SpotWalkPage(
      items: [sent(SpotWalkStatus.processing, id: 'a0')],
      next: 'n1',
    );
    w.walks.laterPages['n1'] = SpotWalkPage(
      items: [sent(SpotWalkStatus.processing, id: 'b0', hoursAgo: 1)],
    );
    await pump(tester);
    expect(find.text('Đồi b0'), findsOneWidget);
    expect(w.walks.cursors, ['n1']);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits 320 dp at text scale 1.3, ${brightness.name}', (
      tester,
    ) async {
      w.walks.rewards = const MyFeeRewards(
        available: 2,
        grantedThisMonth: 0,
        monthlyCap: 3,
        active: false,
      );
      w.keep(w.item(fill: true));
      serve([
        sent(
          SpotWalkStatus.rejected,
          kind: SpotWalkKind.refineBorder,
          reason: SpotWalkReason.alreadyExists,
          existing: 'x',
          target: 'y',
        ),
      ]);
      await pump(
        tester,
        size: const Size(320, 900),
        textScale: 1.3,
        brightness: brightness,
      );
      expect(tester.takeException(), isNull);
      // AppButton.xsmall has a 48 dp hit area around a smaller semantics box, so
      // the tap target guideline cannot measure it.
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
