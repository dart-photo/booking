import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/features/instant/choose_view.dart';
import 'package:photobooking/features/instant/instant_draft.dart';
import 'package:photobooking/features/instant/instant_request_screen.dart';

import '../../support/instant_customer_world.dart';
import '../../support/meta_finders.dart';

const _like = Key('swipe-like');
const _skip = Key('swipe-skip');
const _undo = Key('swipe-undo');
final _done = find.byKey(const Key('choose-done'));
final _invite = find.byKey(const Key('choose-invite'));
final _more = find.byKey(const Key('choose-more'));

const _summaryTitle = 'Những người bạn đã chọn';
const _roundEnded = 'Chưa ai nhận. Chọn thêm người nhé.';
const _emptyTitle = 'Hiện chưa có nhiếp ảnh gia sẵn sàng gần bạn';

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settleInstant(tester);
}

/// Taps ♥ (true) or ✕ (false) once per entry.
Future<void> _swipe(WidgetTester tester, List<bool> likes) async {
  for (final like in likes) {
    await tester.tap(find.byKey(like ? _like : _skip));
    await tester.pump();
  }
  await settleInstant(tester);
}

ScreenCode _code(WidgetTester tester) =>
    tester.widget<ScreenCode>(find.byType(ScreenCode).last);

bool _enabled(WidgetTester tester, Finder button) =>
    tester.widget<AppButton>(button).onPressed != null;

void main() {
  testWidgets('shows up to 5 cards with name, meta and reasons', (
    tester,
  ) async {
    final world = InstantCustomerWorld();
    final six = [
      ...instantCandidates,
      instantCandidates.last.copyWith(photographerId: 'p6', name: 'Anh Thư'),
    ];
    await pumpInstantFlow(
      tester,
      world,
      request: customerRequestOf(candidates: six),
    );
    expect(find.byType(ChooseView), findsOneWidget);
    expect(_code(tester).code, ScreenCodes.instantChoose);
    expect(_code(tester).label, isNull);
    expect(find.text('Chọn người bạn thích'), findsOneWidget);
    expect(find.text('Chân dung · 1 giờ · 690.000₫'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);

    expect(find.text('Minh Trí'), findsOneWidget);
    expect(find.byType(VerifiedMark), findsWidgets);
    expect(findMeta('97% · 112 buổi · đến khoảng 9 phút'), findsOneWidget);
    expect(find.text('Chuyên chân dung'), findsOneWidget);
    expect(find.text('Cách 1,2 km'), findsOneWidget);

    await _swipe(tester, [false, false, false, false]);
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.text('Gia Huy'), findsOneWidget);
    await _swipe(tester, [false]);
    // The sixth person never shows in this round.
    expect(find.text('Anh Thư'), findsNothing);
  });

  testWidgets('the card pages through up to 3 portfolio photos', (
    tester,
  ) async {
    await pumpInstantFlow(tester, InstantCustomerWorld());
    final first = find.byKey(const ValueKey('photo:https://img/p1a'));
    expect(first, findsOneWidget);
    final card = tester.getRect(first);
    await tester.tapAt(Offset(card.right - 40, card.top + 80));
    await tester.pump();
    expect(find.byKey(const ValueKey('photo:https://img/p1b')), findsOneWidget);
    await tester.tapAt(Offset(card.left + 40, card.top + 80));
    await tester.pump();
    expect(first, findsOneWidget);
    // A tap is not a choice.
    expect(find.text('1 / 5'), findsOneWidget);
  });

  testWidgets('"Xong" opens the summary with the liked people', (tester) async {
    final world = InstantCustomerWorld();
    await pumpInstantFlow(tester, world);
    expect(_done, findsNothing);
    await _swipe(tester, [true, true]);
    expect(find.text('Đã chọn 2 người'), findsOneWidget);
    expect(find.text('3 / 5'), findsOneWidget);

    await _tap(tester, _done);
    expect(find.text(_summaryTitle), findsOneWidget);
    expect(_code(tester).label, 'summary');
    expect(find.text('Minh Trí'), findsOneWidget);
    expect(find.text('Hồng Nhung'), findsOneWidget);
    expect(findMeta('97% · đến khoảng 9 phút'), findsOneWidget);
    expect(findMeta('91% · đến khoảng 14 phút'), findsOneWidget);
    expect(
      find.text('Tiền được giữ an toàn và hoàn 100% nếu không có người nhận.'),
      findsOneWidget,
    );
  });

  testWidgets('the last card opens the summary when someone was liked', (
    tester,
  ) async {
    await pumpInstantFlow(tester, InstantCustomerWorld());
    await _swipe(tester, [false, true, false, false, false]);
    expect(find.text(_summaryTitle), findsOneWidget);
    expect(find.text('Hồng Nhung'), findsOneWidget);
  });

  testWidgets(
    'deck end with nobody liked offers "Xem 5 người khác" and sends the skipped ids',
    (tester) async {
      final world = InstantCustomerWorld();
      await pumpInstantFlow(tester, world);
      await _swipe(tester, [false, false, false, false, false]);
      expect(find.text(_summaryTitle), findsNothing);
      expect(find.text('Xem 5 người khác'), findsOneWidget);
      expect(_enabled(tester, _more), isTrue);

      await _tap(tester, _more);
      expect(world.repo.callsOf('nextCandidates').single.args, {
        'requestId': 'req1',
        'skipped': ['p1', 'p2', 'p3', 'p4', 'p5'],
      });
    },
  );

  testWidgets(
    'deck end with nobody liked: Hoàn tác brings the last card back',
    (tester) async {
      await pumpInstantFlow(tester, InstantCustomerWorld());
      await _swipe(tester, [false, false, false, false, false]);
      expect(_more, findsOneWidget);
      await _tap(tester, find.byKey(_undo));
      expect(find.text('Gia Huy'), findsOneWidget);
      expect(find.text('5 / 5'), findsOneWidget);
      expect(_more, findsNothing);
    },
  );

  testWidgets('Hoàn tác still works after Back from the summary', (
    tester,
  ) async {
    await pumpInstantFlow(tester, InstantCustomerWorld());
    await _swipe(tester, [true, true]);
    await _tap(tester, _done);
    await _tap(tester, find.byTooltip('Quay lại'));
    expect(find.text('3 / 5'), findsOneWidget);
    await _tap(tester, find.byKey(_undo));
    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('Đã chọn 1 người'), findsOneWidget);
    await _tap(tester, find.byKey(_undo));
    expect(find.text('1 / 5'), findsOneWidget);
    expect(_done, findsNothing);
  });

  testWidgets('every chosen person unavailable: the toast names them', (
    tester,
  ) async {
    final world = InstantCustomerWorld();
    world.repo.inviteResult = const InstantInvited(
      invited: [],
      unavailable: ['p1', 'p2'],
    );
    await pumpInstantFlow(tester, world);
    await _swipe(tester, [true, true]);
    await _tap(tester, _done);
    await _tap(tester, _invite);
    const busy = 'Minh Trí, Hồng Nhung vừa nhận việc khác';
    expect(find.text(busy), findsOneWidget);

    // The server ends the round without inviting anyone: the banner says
    // why, not "Chưa ai nhận".
    ScaffoldMessenger.of(tester.element(find.byType(ChooseView)))
        .removeCurrentSnackBar();
    world.repo.emitRequest(
      'req1',
      customerRequestOf(
        committed: true,
        roundEnded: true,
        candidates: const [],
      ).copyWith(
        offers: const [
          InstantOfferRow(
            photographerId: 'p1',
            name: 'Minh Trí',
            outcome: OfferOutcome.unavailable,
          ),
          InstantOfferRow(
            photographerId: 'p2',
            name: 'Hồng Nhung',
            outcome: OfferOutcome.unavailable,
          ),
        ],
      ),
    );
    await settleInstant(tester);
    expect(_code(tester).label, 'round');
    expect(
      find.descendant(
        of: find.byKey(const Key('choose-round-banner')),
        matching: find.text(busy),
      ),
      findsOneWidget,
    );
    expect(find.text(_roundEnded), findsNothing);
  });

  testWidgets('some chosen people unavailable: the toast names them', (
    tester,
  ) async {
    final world = InstantCustomerWorld();
    world.repo.inviteResult = const InstantInvited(
      invited: ['p1'],
      unavailable: ['p2'],
    );
    await pumpInstantFlow(tester, world);
    await _swipe(tester, [true, true]);
    await _tap(tester, _done);
    await _tap(tester, _invite);
    expect(find.text('Hồng Nhung vừa nhận việc khác'), findsOneWidget);
  });

  testWidgets('"Bỏ chọn" says whom for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpInstantFlow(tester, InstantCustomerWorld());
    await _swipe(tester, [true]);
    await _tap(tester, _done);
    expect(
      tester.getSemantics(find.byKey(const Key('choose-unpick-p1'))),
      isSemantics(
        label: 'Bỏ chọn Minh Trí',
        isButton: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets(
    'summary "Bỏ chọn" removes a person; none left disables the primary',
    (tester) async {
      await pumpInstantFlow(tester, InstantCustomerWorld());
      await _swipe(tester, [true, true]);
      await _tap(tester, _done);
      expect(_enabled(tester, _invite), isTrue);

      await _tap(tester, find.byKey(const Key('choose-unpick-p1')));
      expect(find.text('Minh Trí'), findsNothing);
      expect(find.text('Hồng Nhung'), findsOneWidget);
      expect(_enabled(tester, _invite), isTrue);

      await _tap(tester, find.byKey(const Key('choose-unpick-p2')));
      expect(find.text('Hồng Nhung'), findsNothing);
      expect(_enabled(tester, _invite), isFalse);
    },
  );

  testWidgets('first round: method picker (Chuyển khoản QR selected) and '
      '"Thanh toán 690.000₫ và gửi lời mời"', (tester) async {
    final semantics = tester.ensureSemantics();
    final world = InstantCustomerWorld();
    await pumpInstantFlow(tester, world);
    await _swipe(tester, [true]);
    await _tap(tester, _done);
    expect(
      find.descendant(
        of: _invite,
        matching: find.text('Thanh toán 690.000₫ và gửi lời mời'),
      ),
      findsOneWidget,
    );
    expect(find.text('Phương thức thanh toán'), findsOneWidget);
    expect(find.byType(PayMethodPicker), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('pay-method-bankQr'))),
      isSemantics(
        label: 'Chuyển khoản QR',
        isSelected: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('pay-method-momo'))),
      isSemantics(
        label: 'MoMo',
        isSelected: false,
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      find.text('Tiền được giữ an toàn và hoàn 100% nếu không có người nhận.'),
      findsOneWidget,
    );
    // One gradient button on the view.
    expect(find.byType(CtaSurface), findsOneWidget);

    await _tap(tester, find.byKey(const Key('pay-method-zaloPay')));
    await _tap(tester, _invite);
    final call = world.repo.callsOf('invite').single;
    expect(call.args['photographerIds'], ['p1']);
    expect(call.args['payMethod'], PayMethod.zaloPay);
    semantics.dispose();
  });

  testWidgets('later round (paid): no picker, "Gửi lời mời"', (tester) async {
    final world = InstantCustomerWorld();
    await pumpInstantFlow(
      tester,
      world,
      request: customerRequestOf(committed: true, paid: true, round: 2),
    );
    await _swipe(tester, [true]);
    await _tap(tester, _done);
    expect(
      find.descendant(of: _invite, matching: find.text('Gửi lời mời')),
      findsOneWidget,
    );
    expect(find.textContaining('Thanh toán'), findsNothing);
    expect(find.byType(PayMethodPicker), findsNothing);
    expect(find.byType(CtaSurface), findsOneWidget);

    await _tap(tester, _invite);
    final call = world.repo.callsOf('invite').single;
    expect(call.args['photographerIds'], ['p1']);
    expect(call.args['payMethod'], isNull);
  });

  testWidgets(
    'pending_payment: "Thanh toán tiếp" calls invite with the pending ids',
    (tester) async {
      final world = InstantCustomerWorld();
      world.repo.inviteResult = InstantPaymentNeeded(
        instructions: instantInstructionsOf(),
        amountVnd: 690000,
      );
      final router = await pumpInstantFlow(
        tester,
        world,
        request: customerRequestOf(
          status: InstantStatus.pendingPayment,
          pendingInviteIds: ['p1', 'p2'],
          payMethod: PayMethod.bankQr,
        ),
      );
      // Straight to who was chosen; the deck and "Xem 5 người khác" are not
      // offered while the payment is open.
      expect(_code(tester).label, 'summary');
      expect(find.text(_summaryTitle), findsOneWidget);
      expect(find.text('Minh Trí'), findsOneWidget);
      expect(find.text('Hồng Nhung'), findsOneWidget);
      expect(find.byKey(_like), findsNothing);
      expect(_more, findsNothing);
      expect(find.byKey(const Key('choose-cancel')), findsOneWidget);
      expect(
        find.descendant(of: _invite, matching: find.text('Thanh toán tiếp')),
        findsOneWidget,
      );
      expect(find.byType(CtaSurface), findsOneWidget);

      await _tap(tester, _invite);
      expect(world.repo.callsOf('invite').single.args, {
        'requestId': 'req1',
        'photographerIds': ['p1', 'p2'],
        'skipped': <String>[],
        'expectedAmountVnd': 690000,
        'payMethod': PayMethod.bankQr,
      });
      expect(router.state.uri.toString(), '/instant/req1/pay');
    },
  );

  group('contribution discount (be#203)', () {
    const label = 'Giảm giá đóng góp điểm chụp';
    const changed = 'Tổng tiền vừa thay đổi';

    /// Creates `req1` on S13.01 (the server previews [preview]), likes the
    /// first person and opens the summary.
    Future<GoRouter> toSummary(
      WidgetTester tester,
      InstantCustomerWorld world, {
      int preview = 50000,
      Size viewSize = const Size(390, 844),
      double textScale = 1.0,
      Brightness brightness = Brightness.dark,
    }) async {
      world.repo
        ..createdRequestId = 'req1'
        ..createdDiscountVnd = preview
        ..emitRequest('req1', customerRequestOf());
      final router = await pumpInstantCustomer(
        tester,
        world,
        viewSize: viewSize,
        textScale: textScale,
        brightness: brightness,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(InstantRequestScreen)),
      );
      container.read(instantDraftProvider.notifier).setMeetPointName('Cổng');
      await tester.pump();
      await _tap(tester, find.byKey(const Key('instant-see-matches')));
      expect(router.state.uri.toString(), '/instant/req1');
      await _swipe(tester, [true]);
      await _tap(tester, _done);
      return router;
    }

    InstantPaymentNeeded payment(int discountVnd) => InstantPaymentNeeded(
      instructions: instantInstructionsOf(amount: 690000 - discountVnd),
      amountVnd: 690000,
      discountVnd: discountVnd,
    );

    Finder button(String text) =>
        find.descendant(of: _invite, matching: find.text(text));

    testWidgets('the previewed discount: price, discount row and the button '
        'with the net total', (tester) async {
      final world = InstantCustomerWorld()..repo.inviteResult = payment(50000);
      final router = await toSummary(tester, world);
      final lines = tester
          .widget<MoneyBreakdown>(find.byType(MoneyBreakdown))
          .lines;
      expect(
        [for (final l in lines) (l.label, l.vnd)],
        [('Giá', 690000), (label, -50000), ('Thanh toán 100%', 640000)],
      );
      expect(button('Thanh toán 640.000₫ và gửi lời mời'), findsOneWidget);

      // The same discount: straight to S04.04, and the price goes out.
      await _tap(tester, _invite);
      expect(find.text(changed), findsNothing);
      expect(router.state.uri.toString(), '/instant/req1/pay');
      expect(
        world.repo.callsOf('invite').single.args['expectedAmountVnd'],
        690000,
      );
    });

    testWidgets('the app was reopened (no preview): the full price, and a '
        'larger discount opens S04.04 without a question', (tester) async {
      final world = InstantCustomerWorld()..repo.inviteResult = payment(50000);
      final router = await pumpInstantFlow(tester, world);
      await _swipe(tester, [true]);
      await _tap(tester, _done);
      expect(find.byType(MoneyBreakdown), findsNothing);
      expect(button('Thanh toán 690.000₫ và gửi lời mời'), findsOneWidget);

      await _tap(tester, _invite);
      expect(find.text(changed), findsNothing);
      expect(router.state.uri.toString(), '/instant/req1/pay');
      expect(find.text('640.000₫'), findsOneWidget);
    });

    testWidgets('the discount went to another order: the new total is '
        'confirmed first; "Để sau" stays', (tester) async {
      final world = InstantCustomerWorld()..repo.inviteResult = payment(0);
      final router = await toSummary(tester, world);
      await _tap(tester, _invite);
      expect(find.text(changed), findsOneWidget);
      expect(router.state.uri.toString(), '/instant/req1');
      final lines = tester
          .widget<MoneyBreakdown>(find.byType(MoneyBreakdown).last)
          .lines;
      expect(
        [for (final l in lines) (l.label, l.vnd)],
        [('Tổng trước đó', 640000), ('Tổng mới', 690000)],
      );

      await _tap(tester, find.widgetWithText(AppButton, 'Để sau'));
      expect(router.state.uri.toString(), '/instant/req1');
      expect(find.text(label), findsNothing);
      expect(button('Thanh toán 690.000₫ và gửi lời mời'), findsOneWidget);

      // The full price is on screen now: no second question.
      await _tap(tester, _invite);
      expect(find.text(changed), findsNothing);
      expect(router.state.uri.toString(), '/instant/req1/pay');
    });

    testWidgets('"Đồng ý" opens S04.04 with the new total', (tester) async {
      final world = InstantCustomerWorld()..repo.inviteResult = payment(30000);
      final router = await toSummary(tester, world);
      await _tap(tester, _invite);
      await _tap(tester, find.widgetWithText(AppButton, 'Đồng ý'));
      expect(router.state.uri.toString(), '/instant/req1/pay');
      expect(find.text('660.000₫'), findsOneWidget);
    });

    testWidgets("pending_payment shows the payment's own discount", (
      tester,
    ) async {
      await pumpInstantFlow(
        tester,
        InstantCustomerWorld(),
        request: customerRequestOf(
          status: InstantStatus.pendingPayment,
          pendingInviteIds: ['p1'],
          payMethod: PayMethod.bankQr,
        ).copyWith(discountVnd: 50000),
      );
      expect(find.text(label), findsOneWidget);
      expect(find.text('640.000₫'), findsOneWidget);
      expect(button('Thanh toán tiếp'), findsOneWidget);
    });

    testWidgets('fits 320dp at 1.3× text', (tester) async {
      for (final brightness in Brightness.values) {
        await toSummary(
          tester,
          InstantCustomerWorld(),
          viewSize: const Size(320, 640),
          textScale: 1.3,
          brightness: brightness,
        );
        await tester.ensureVisible(find.text(label));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });
  });

  testWidgets('cards show the tomato meta, never a star', (tester) async {
    await pumpInstantFlow(tester, InstantCustomerWorld());
    final meta = findMeta('97% · 112 buổi · đến khoảng 9 phút');
    expect(tomatoIconIn(meta), findsOneWidget);
    expect(find.byIcon(AppIcons.star), findsNothing);

    // Under five reviews: "Mới", no percent.
    await _swipe(tester, [false, false, false]);
    expect(find.text('Thu Hà'), findsOneWidget);
    final fresh = findMeta('Mới · 3 đánh giá · 4 buổi · đến khoảng 12 phút');
    expect(fresh, findsOneWidget);
    expect(tomatoIconIn(fresh), findsNothing);
    expect(find.byIcon(AppIcons.star), findsNothing);
  });

  testWidgets(
    'round ended: banner "Chưa ai nhận. Chọn thêm người nhé." and "Xem 5 người khác"',
    (tester) async {
      final world = InstantCustomerWorld();
      await pumpInstantFlow(
        tester,
        world,
        request: customerRequestOf(
          committed: true,
          roundEnded: true,
          round: 2,
          candidates: const [],
        ),
      );
      expect(_code(tester).code, ScreenCodes.instantChoose);
      expect(_code(tester).label, 'round');
      expect(find.text(_roundEnded), findsOneWidget);
      expect(find.text('Xem 5 người khác'), findsOneWidget);
      expect(find.byKey(_like), findsNothing);

      await _tap(tester, _more);
      expect(world.repo.callsOf('nextCandidates').single.args, {
        'requestId': 'req1',
        'skipped': <String>[],
      });
    },
  );

  testWidgets(
    'unpaid with no candidates: empty view, "Thử lại" calls nextCandidates, "Đặt lịch thường" opens /action',
    (tester) async {
      final world = InstantCustomerWorld();
      final router = await pumpInstantFlow(
        tester,
        world,
        request: customerRequestOf(candidates: const []),
      );
      expect(_code(tester).label, 'empty');
      expect(find.text(_emptyTitle), findsOneWidget);
      expect(
        find.text(
          'Bạn chưa phải trả gì. Thử lại sau ít phút hoặc đặt lịch thường.',
        ),
        findsOneWidget,
      );
      expect(find.text(_roundEnded), findsNothing);

      await _tap(tester, find.byKey(const Key('choose-retry')));
      expect(world.repo.callsOf('nextCandidates'), hasLength(1));

      await _tap(tester, find.byKey(const Key('choose-book-normally')));
      expect(router.state.uri.toString(), '/action');
      // The request stays open: nothing was cancelled.
      expect(world.repo.callsOf('cancel'), isEmpty);
    },
  );

  testWidgets('price changed: snackbar with the new amount, summary stays', (
    tester,
  ) async {
    final world = InstantCustomerWorld();
    world.repo.inviteResult = const InstantPriceChanged(amountVnd: 720000);
    await pumpInstantFlow(tester, world);
    await _swipe(tester, [true]);
    await _tap(tester, _done);
    await _tap(tester, _invite);
    expect(
      find.text(
        'Giá vừa đổi thành 720.000₫. Kiểm tra lại trước khi thanh toán.',
      ),
      findsOneWidget,
    );
    expect(find.text(_summaryTitle), findsOneWidget);
    expect(find.text('Chân dung · 1 giờ · 720.000₫'), findsOneWidget);
  });

  testWidgets('a failed invite says so and keeps the summary', (tester) async {
    final world = InstantCustomerWorld();
    world.repo.failNext('invite', 'network');
    await pumpInstantFlow(tester, world);
    await _swipe(tester, [true]);
    await _tap(tester, _done);
    await _tap(tester, _invite);
    expect(find.text('Mất kết nối. Thử lại nhé.'), findsOneWidget);
    expect(find.text(_summaryTitle), findsOneWidget);
    expect(_enabled(tester, _invite), isTrue);
  });

  testWidgets('back on the summary returns to the deck', (tester) async {
    final world = InstantCustomerWorld();
    final router = await pumpInstantFlow(tester, world);
    await _swipe(tester, [true]);
    await _tap(tester, _done);
    await _tap(tester, find.byTooltip('Quay lại'));
    expect(find.text(_summaryTitle), findsNothing);
    expect(find.text('Đã chọn 1 người'), findsOneWidget);
    expect(router.state.uri.toString(), '/instant/req1');
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits 320dp at 1.3× text ($brightness)', (tester) async {
      const small = Size(320, 640);
      final world = InstantCustomerWorld();
      final long = [
        for (final c in instantCandidates)
          c.copyWith(
            name: '${c.name} Nguyễn Hoàng Phương',
            reasons: ['Chuyên chân dung ngoài trời', 'Cách 1,2 km từ bạn'],
          ),
      ];
      await pumpInstantFlow(
        tester,
        world,
        request: customerRequestOf(candidates: long),
        viewSize: small,
        textScale: 1.3,
        brightness: brightness,
      );
      expect(tester.takeException(), isNull);
      await _swipe(tester, [true, true]);
      expect(tester.takeException(), isNull);
      await _tap(tester, _done);
      expect(tester.takeException(), isNull);

      for (final request in [
        customerRequestOf(
          committed: true,
          roundEnded: true,
          candidates: const [],
          round: 2,
        ),
        customerRequestOf(candidates: const [], round: 3),
      ]) {
        world.repo.emitRequest('req1', request);
        await settleInstant(tester);
        expect(tester.takeException(), isNull);
      }
      // The router is still on the request.
      expect(
        GoRouter.of(tester.element(find.byType(ChooseView))).state.uri
            .toString(),
        '/instant/req1',
      );
    });
  }

  testWidgets('"Huỷ" shows once the request is committed and opens S13.08', (
    tester,
  ) async {
    final world = InstantCustomerWorld();
    final cancel = find.byKey(const Key('choose-cancel'));
    await pumpInstantFlow(tester, world);
    // Nothing sent yet: leaving is enough, the request expires on its own.
    expect(cancel, findsNothing);

    for (final request in [
      customerRequestOf(committed: true, round: 2),
      customerRequestOf(
        committed: true,
        roundEnded: true,
        candidates: const [],
        round: 2,
      ),
      customerRequestOf(status: InstantStatus.pendingPayment),
      customerRequestOf().copyWith(paid: true),
    ]) {
      world.repo.emitRequest('req1', request);
      await settleInstant(tester);
      expect(cancel, findsOneWidget, reason: '$request');
    }

    await tester.tap(cancel);
    await settleInstant(tester);
    expect(find.text('Huỷ chụp ngay?'), findsOneWidget);
    expect(world.repo.callsOf('cancel').single.args, {
      'requestId': 'req1',
      'dryRun': true,
    });
  });
}
