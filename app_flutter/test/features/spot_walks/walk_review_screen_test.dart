import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/features/spot_walks/walk_delete_sheet.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_gate.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_sheet.dart';
import 'package:photobooking/features/spot_walks/walk_review_screen.dart';

import '../../support/screen_host.dart';
import '../../support/walk_world.dart';

const _sent = 'Đã gửi. Kết quả sẽ báo ở Thông báo.';

void main() {
  late WalkWorld w;
  setUp(() async => w = await WalkWorld.create());

  Future<void> pump(
    WidgetTester tester, {
    String id = 'w1',
    Size size = const Size(390, 844),
    double textScale = 1,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('before')),
        ),
        GoRoute(
          path: '/spots/walk/review',
          builder: (_, s) =>
              WalkReviewScreen(clientId: s.uri.queryParameters['id']!),
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: w.overrides,
        textScale: textScale,
        brightness: brightness,
      ),
    );
    router.push(walkReviewLink(id));
    await tester.pumpAndSettle();
  }

  VoidCallback? send(WidgetTester tester) =>
      tester.widget<AppButton>(find.byKey(const Key('walk-send'))).onPressed;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  group('S29.15-fill', () {
    testWidgets('one tap sends it once', (tester) async {
      w.spots.seedSpot(w.spot(hasBorder: true));
      w.keep(w.item(fill: true));
      await pump(tester);
      expect(find.text('Bổ sung bản đồ'), findsOneWidget);
      expect(find.text('Đồi chè Cầu Đất'), findsOneWidget);
      expect(find.text('Sẽ thêm: đường đi 600 m'), findsOneWidget);
      expect(find.text('Giữ nguyên: ranh giới'), findsOneWidget);
      expect(
        find.text(
          'Khi gửi, bạn xác nhận đây là nơi công cộng, ai cũng vào được.',
        ),
        findsOneWidget,
      );
      // Nothing to fill in: the spot has its name, area, text and photo.
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.byKey(const Key('walk-area')), findsNothing);
      expect(find.byKey(const Key('walk-photo-add')), findsNothing);

      final press = send(tester)!;
      press();
      press();
      await tester.pumpAndSettle();
      expect(w.memory.items['w1']!.state, WalkItemState.queued);
      expect(find.text(_sent), findsOneWidget);
      expect(find.text('before'), findsOneWidget);
    });

    testWidgets('a spot without a photo may get one', (tester) async {
      w.spots.seedSpot(w.spot(cover: false));
      w.keep(w.item(fill: true));
      await pump(tester);
      expect(find.text('Sẽ thêm: đường đi 600 m, ranh giới'), findsOneWidget);
      expect(find.textContaining('Giữ nguyên:'), findsNothing);
      expect(find.text('Thêm ảnh bìa (tuỳ chọn)'), findsOneWidget);
      expect(send(tester), isNotNull);
    });

    testWidgets('a spot completed meanwhile earns nothing', (tester) async {
      w.walks.rewards = const MyFeeRewards(
        available: 0,
        grantedThisMonth: 0,
        monthlyCap: 3,
        active: true,
      );
      w.spots.seedSpot(w.spot(hasBorder: true, hasPath: true));
      w.keep(w.item(fill: true));
      await pump(tester);
      expect(find.text('Nơi này vừa có đủ dữ liệu'), findsOneWidget);
      expect(find.textContaining('giảm giá'), findsNothing);
    });

    testWidgets('without a phone number S04.05 comes first', (tester) async {
      w = WalkWorld()..prefs = w.prefs;
      w.spots.seedSpot(w.spot());
      w.keep(w.item(fill: true));
      await pump(tester);
      await tester.tap(find.byKey(const Key('walk-send')));
      // Not settled: the button behind the sheet shows that it is working.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const Key('phone-save')), findsOneWidget);
      expect(w.memory.items['w1']!.state, WalkItemState.candidate);

      await tester.enterText(
        find.descendant(
          of: find.byType(PhoneField),
          matching: find.byType(EditableText),
        ),
        '0903123456',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('phone-save')));
      await tester.pumpAndSettle();
      expect(w.memory.items['w1']!.state, WalkItemState.queued);
      expect(find.text(_sent), findsOneWidget);
    });

    testWidgets('"Bỏ" deletes it after asking, and leaves the spot alone', (
      tester,
    ) async {
      w.spots.seedSpot(w.spot());
      w.keep(w.item(fill: true));
      await pump(tester);
      await tester.tap(find.byKey(const Key('walk-drop')));
      await tester.pumpAndSettle();
      expect(
        find.text('Đường đi 640 m sẽ bị xoá khỏi máy. Không lấy lại được.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Giữ lại'));
      await tester.pumpAndSettle();
      expect(w.memory.items, contains('w1'));

      await tester.tap(find.byKey(const Key('walk-drop')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoá đóng góp'));
      await tester.pumpAndSettle();
      expect(w.memory.items, isEmpty);
      expect(w.prefs.getString(walkSkipKey(walkUid)), contains('s1'));
      expect(find.text('before'), findsOneWidget);
    });
  });

  group('S29.15 new spot', () {
    testWidgets('a photo, a name and the tick light "Gửi"', (tester) async {
      w.picker.cameraAnswers.add(const PickedImage(path: '/p', name: 'p.jpg'));
      w.keep(w.item());
      await pump(tester);
      expect(find.text('Thêm điểm chụp mới'), findsOneWidget);
      expect(find.text('Quận 1'), findsOneWidget);
      expect(find.text('Khu vực · gợi ý theo vị trí'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const Key('walk-public')))
            .value,
        isFalse,
      );
      expect(send(tester), isNull);

      await tapKey(tester, 'walk-photo-add');
      await tester.tap(find.byKey(const Key('walk-photo-camera')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('walk-photo-change')), findsOneWidget);
      await tester.enterText(field('Tên điểm'), 'Hồ thông');
      await tester.pumpAndSettle();
      expect(send(tester), isNull);
      await tapKey(tester, 'walk-public');
      expect(send(tester), isNotNull);

      await tester.enterText(field('Tên điểm'), 'Hồ thông 0903123456');
      await tester.pumpAndSettle();
      expect(
        find.text('Không ghi số điện thoại, email hay link ở đây.'),
        findsOneWidget,
      );
      expect(send(tester), isNull);
      await tester.enterText(field('Tên điểm'), 'Hồ thông');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('walk-send')));
      await tester.pumpAndSettle();
      final item = w.memory.items['w1']!;
      expect(item.state, WalkItemState.queued);
      expect(item.name, 'Hồ thông');
      expect(item.areaCode, 'near');
      expect(find.text('before'), findsOneWidget);
    });

    testWidgets('the area can be changed', (tester) async {
      w.keep(w.item());
      await pump(tester);
      await tapKey(tester, 'walk-area');
      await tester.tap(find.byKey(const Key('area-far')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('area-use')));
      await tester.pumpAndSettle();
      expect(find.text('Đà Lạt'), findsOneWidget);
      expect(find.text('Khu vực'), findsOneWidget);
      expect(w.memory.items['w1']!.areaCode, 'far');
    });

    testWidgets('closing keeps it', (tester) async {
      w.keep(w.item());
      await pump(tester);
      await tester.enterText(field('Tên điểm'), 'Hồ thông');
      await tester.tap(find.byKey(const Key('walk-review-close')));
      await tester.pumpAndSettle();
      expect(w.memory.items['w1']!.name, 'Hồ thông');
      expect(w.memory.items['w1']!.state, WalkItemState.candidate);
    });

    testWidgets('a refused description opens in sight', (tester) async {
      w.keep(
        w.item(
          name: 'Hồ thông',
          state: WalkItemState.needsFix,
          lastError: const QueueError('contact_leak', field: 'description'),
        ),
      );
      await pump(tester, size: const Size(390, 500));
      final box = tester.getRect(field('Mô tả'));
      expect(box.top, greaterThan(0));
      expect(box.top, lessThan(400));
      expect(
        find.text('Không ghi số điện thoại, email hay link ở đây.'),
        findsOneWidget,
      );
    });
  });

  group('S29.15-trim', () {
    Future<void> openTrim(WidgetTester tester) async {
      w.spots.seedSpot(w.spot());
      w.keep(w.item(fill: true));
      await pump(tester);
      expect(find.byKey(const Key('walk-trim-start')), findsNothing);
      await tapKey(tester, 'walk-trim-toggle');
      await tester.ensureVisible(find.byKey(const Key('walk-trim-tail-more')));
      await tester.pumpAndSettle();
    }

    testWidgets('buttons cut 10 m, dragging cuts more', (tester) async {
      await openTrim(tester);
      await tapKey(tester, 'walk-trim-head-more');
      await tapKey(tester, 'walk-trim-head-more');
      await tapKey(tester, 'walk-trim-tail-more');
      expect(find.text('Bỏ 20 m đầu'), findsOneWidget);
      expect(find.text('Bỏ 10 m cuối'), findsOneWidget);
      await tapKey(tester, 'walk-trim-head-less');
      expect(find.text('Bỏ 10 m đầu'), findsOneWidget);
      expect(
        w.map.lastScene.lines.where((l) => l.dashed),
        hasLength(2),
        reason: 'both cut ends are drawn apart',
      );

      final start = find.byKey(const Key('walk-trim-start'));
      expect(tester.getSize(start), const Size(48, 48));
      await tester.drag(start, const Offset(150, 0));
      await tester.pumpAndSettle();
      expect(w.memory.items['w1']!.trimHeadM, 10);
      await tester.pump(const Duration(seconds: 1));
      expect(w.memory.items['w1']!.trimHeadM, greaterThan(150));
    });

    testWidgets('a screen reader cuts in steps too', (tester) async {
      final semantics = tester.ensureSemantics();
      await openTrim(tester);
      final start = find.semantics.byLabel('Điểm đầu');
      tester.semantics.performAction(start, SemanticsAction.increase);
      await tester.pumpAndSettle();
      tester.semantics.performAction(start, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(find.text('Bỏ 20 m đầu'), findsOneWidget);
      tester.semantics.performAction(start, SemanticsAction.decrease);
      tester.semantics.performAction(
        find.semantics.byLabel('Điểm cuối'),
        SemanticsAction.increase,
      );
      await tester.pumpAndSettle();
      expect(find.text('Bỏ 10 m đầu'), findsOneWidget);
      expect(find.text('Bỏ 10 m cuối'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('too little left: "Gửi" is off and it says why', (
      tester,
    ) async {
      await openTrim(tester);
      await tester.drag(
        find.byKey(const Key('walk-trim-start')),
        const Offset(600, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đoạn còn lại quá ngắn để vẽ bản đồ'), findsOneWidget);
      expect(send(tester), isNull);
    });
  });

  group('the reward line', () {
    Future<void> show(WidgetTester tester, MyFeeRewards rewards) async {
      w.walks.rewards = rewards;
      w.spots.seedSpot(w.spot());
      w.keep(w.item(fill: true));
      await pump(tester);
    }

    testWidgets('no rewards: nothing', (tester) async {
      await show(
        tester,
        const MyFeeRewards(
          available: 0,
          grantedThisMonth: 0,
          monthlyCap: 0,
          active: true,
        ),
      );
      expect(find.textContaining('giảm giá'), findsNothing);
    });

    testWidgets('no fee yet: usable later', (tester) async {
      await show(
        tester,
        const MyFeeRewards(
          available: 0,
          grantedThisMonth: 0,
          monthlyCap: 3,
          active: false,
        ),
      );
      expect(
        find.textContaining('Dùng được khi ứng dụng bắt đầu thu phí.'),
        findsOneWidget,
      );
    });

    testWidgets('the month is full: still welcome', (tester) async {
      await show(
        tester,
        const MyFeeRewards(
          available: 3,
          grantedThisMonth: 3,
          monthlyCap: 3,
          active: true,
        ),
      );
      expect(
        find.text('Tháng này bạn đã nhận đủ lần giảm giá. Bạn vẫn góp được.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a walk that is gone says so', (tester) async {
    await pump(tester, id: 'nope');
    expect(find.text('Đường đi này không còn chờ bạn gửi.'), findsOneWidget);
    expect(find.byKey(const Key('walk-send')), findsNothing);
  });

  group('S29.15-delete of a sent walk', () {
    final walk = SpotWalk(
      id: 'walk_1',
      clientId: 'c1',
      kind: SpotWalkKind.newSpot,
      status: SpotWalkStatus.processing,
      createdAt: DateTime.utc(2026, 12, 27),
    );

    Future<List<bool>> ask(WidgetTester tester) async {
      final answers = <bool>[];
      w.walks.page = SpotWalkPage(items: [walk]);
      await tester.pumpWidget(
        screenApp(
          overrides: w.overrides,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async => answers.add(
                  await confirmDeleteWalk(context, ref, remote: walk),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        find.text('Đường đi, ảnh và thông tin đã gửi sẽ bị xoá.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Xoá đóng góp'));
      await tester.pumpAndSettle();
      return answers;
    }

    testWidgets('deletes it on the server', (tester) async {
      expect(await ask(tester), [true]);
      expect(w.walks.deletes, ['walk_1']);
    });

    testWidgets('published meanwhile: it stays, and says why', (tester) async {
      w.walks.deleteError = const ApiException(409, 'conflict');
      expect(await ask(tester), [false]);
      expect(find.text('Xoá đóng góp'), findsNothing);
      expect(
        find.text('Bản ghi này đã lên bản đồ nên không xoá được.'),
        findsOneWidget,
      );
    });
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
          w.spots.seedSpot(w.spot(cover: false));
          w.keep(w.item(fill: fill));
          await pump(
            tester,
            size: const Size(320, 640),
            textScale: 1.3,
            brightness: brightness,
          );
          await tapKey(tester, 'walk-trim-toggle');
          if (!fill) await tapKey(tester, 'walk-describe');
          expect(tester.takeException(), isNull);
          // Tall enough that no control is cut off by the scroll view.
          tester.view.physicalSize = const Size(320, 1800);
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          tester.view.physicalSize = const Size(320, 640);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('walk-drop')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
