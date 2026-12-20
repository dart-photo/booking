import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/features/money/normalisation_screen.dart';

import '../../support/fake_normalisation_repository.dart';
import '../../support/screen_host.dart';

void main() {
  Future<GoRouter> pump(
    WidgetTester tester,
    FakeNormalisationRepository repo,
  ) async {
    final router = GoRouter(
      initialLocation: normalisationPath,
      routes: [
        GoRoute(
          path: normalisationPath,
          builder: (_, _) => const NormalisationScreen(),
        ),
        GoRoute(path: '/settings', builder: (_, _) => const Text('settings')),
        GoRoute(
          path: '/verify/phone',
          builder: (_, s) => Text('verify ${s.uri}'),
        ),
        GoRoute(
          path: '/work/earnings/account',
          builder: (_, _) => const Text('payout account'),
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(const AuthUser(uid: 'u1')),
          ),
          normalisationRepositoryProvider.overrideWithValue(repo),
        ],
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  NormalisationStatus status({
    int left = 0,
    List<NormalisationItem> items = const [],
  }) => NormalisationStatus(
    freeOrdersLeft: left,
    freeOrdersTotal: 3,
    gateActive: left == 0,
    items: items,
  );

  testWidgets('lists the items and the free orders left', (tester) async {
    await pump(
      tester,
      FakeNormalisationRepository(
        status: status(
          left: 2,
          items: const [
            NormalisationItem(
              code: NormalisationCodes.phoneVerified,
              met: false,
            ),
          ],
        ),
      ),
    );
    expect(find.byType(ScreenCode), findsWidgets);
    expect(find.text('Còn 2 đơn miễn phí'), findsOneWidget);
    expect(find.text('Xác minh số điện thoại'), findsNWidgets(2));
    expect(find.text('Chưa hoàn tất'), findsOneWidget);
  });

  testWidgets('staff-verified item shows "đã chuẩn hoá bởi nhân viên"', (
    tester,
  ) async {
    await pump(
      tester,
      FakeNormalisationRepository(
        status: status(
          items: const [
            NormalisationItem(
              code: NormalisationCodes.payoutAccount,
              met: true,
              via: 'staff',
            ),
            NormalisationItem(
              code: NormalisationCodes.phoneVerified,
              met: true,
              via: 'self',
            ),
          ],
        ),
      ),
    );
    expect(find.text('Đã chuẩn hoá bởi nhân viên'), findsOneWidget);
    expect(find.text('Đã hoàn tất'), findsOneWidget);
    // Everything is met: no primary action.
    expect(find.byKey(const Key('normalisation-action')), findsNothing);
  });

  testWidgets('the primary action opens the first unmet item', (tester) async {
    final router = await pump(
      tester,
      FakeNormalisationRepository(
        status: status(
          items: const [
            NormalisationItem(
              code: NormalisationCodes.payoutAccount,
              met: true,
              via: 'staff',
            ),
            NormalisationItem(
              code: NormalisationCodes.phoneVerified,
              met: false,
            ),
          ],
        ),
      ),
    );
    expect(find.widgetWithText(AppButton, 'Xác minh số điện thoại'), findsOne);
    await tester.tap(find.byKey(const Key('normalisation-action')));
    await tester.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/verify/phone?returnTo=%2Fmoney%2Fnormalisation',
    );
  });

  testWidgets('an unmet payout account opens the payout account screen', (
    tester,
  ) async {
    final router = await pump(
      tester,
      FakeNormalisationRepository(
        status: status(
          items: const [
            NormalisationItem(
              code: NormalisationCodes.payoutAccount,
              met: false,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('normalisation-action')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/work/earnings/account');
  });

  testWidgets('confirm sheet masks the account number', (tester) async {
    final repo = FakeNormalisationRepository(
      status: status(
        items: const [
          NormalisationItem(code: NormalisationCodes.payoutAccount, met: false),
        ],
      ),
      proposals: [FakeNormalisationRepository.payoutProposal()],
    );
    await pump(tester, repo);
    expect(find.text('Nhân viên đã nhập giúp bạn'), findsOneWidget);
    await tester.tap(find.byKey(const Key('normalisation-proposal-p1')));
    await tester.pumpAndSettle();
    expect(find.text('•••• 6789'), findsOneWidget);
    expect(find.text('NGUYEN VAN A'), findsOneWidget);
    // Only the masked tail is ever on screen.
    expect(find.textContaining(RegExp(r'\d{6,}')), findsNothing);
    expect(find.byKey(const Key('proposal-confirm')), findsOneWidget);
    expect(find.byKey(const Key('proposal-reject')), findsOneWidget);
  });

  testWidgets(
    'confirm answers with an Idempotency-Key and marks the item met',
    (tester) async {
      final repo = FakeNormalisationRepository(
        status: status(
          items: const [
            NormalisationItem(
              code: NormalisationCodes.payoutAccount,
              met: false,
            ),
          ],
        ),
        proposals: [FakeNormalisationRepository.payoutProposal()],
      );
      await pump(tester, repo);
      await tester.tap(find.byKey(const Key('normalisation-proposal-p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('proposal-confirm')));
      await tester.pumpAndSettle();
      expect(repo.confirmKeys.single, matches(r'^[0-9A-Z]{26}$'));
      expect(find.text('Đã xác nhận.'), findsOneWidget);
      expect(find.text('Đã chuẩn hoá bởi nhân viên'), findsOneWidget);
      expect(find.text('Nhân viên đã nhập giúp bạn'), findsNothing);
    },
  );

  testWidgets('reject returns to the checklist', (tester) async {
    final repo = FakeNormalisationRepository(
      status: status(
        items: const [
          NormalisationItem(code: NormalisationCodes.payoutAccount, met: false),
        ],
      ),
      proposals: [FakeNormalisationRepository.payoutProposal()],
    );
    final router = await pump(tester, repo);
    await tester.tap(find.byKey(const Key('normalisation-proposal-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('proposal-reject')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proposal-reject')), findsNothing);
    expect(router.state.uri.path, normalisationPath);
    expect(find.text('Chuẩn hoá dữ liệu'), findsOneWidget);
    expect(find.textContaining('Đã từ chối'), findsOneWidget);
    // Nothing changed for the account.
    expect(find.text('Chưa hoàn tất'), findsOneWidget);
    expect(find.text('Nhân viên đã nhập giúp bạn'), findsNothing);
  });

  testWidgets('an expired proposal shows a mapped message, never the code', (
    tester,
  ) async {
    final repo = FakeNormalisationRepository(
      status: status(
        items: const [
          NormalisationItem(code: NormalisationCodes.payoutAccount, met: false),
        ],
      ),
      proposals: [FakeNormalisationRepository.payoutProposal()],
    );
    await pump(tester, repo);
    await tester.tap(find.byKey(const Key('normalisation-proposal-p1')));
    await tester.pumpAndSettle();
    // The proposal expires while the sheet is open.
    repo.setProposals([
      FakeNormalisationRepository.payoutProposal(
        status: NormalisationProposalStatus.expired,
      ),
    ]);
    await tester.tap(find.byKey(const Key('proposal-confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text('Đề xuất này đã hết hạn hoặc đã được trả lời.'),
      findsOneWidget,
    );
    expect(find.textContaining('not_eligible'), findsNothing);
  });
}
