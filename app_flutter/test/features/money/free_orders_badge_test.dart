import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/features/money/free_orders_badge.dart';

import '../../support/fake_normalisation_repository.dart';
import '../../support/screen_host.dart';

void main() {
  Future<FakeNormalisationRepository> pump(
    WidgetTester tester,
    int left,
  ) async {
    final repo = FakeNormalisationRepository(
      status: FakeNormalisationRepository.freeOrders(left),
    );
    await tester.pumpWidget(
      screenApp(
        home: const Scaffold(body: FreeOrdersBadge()),
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(const AuthUser(uid: 'u1')),
          ),
          normalisationRepositoryProvider.overrideWithValue(repo),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    return repo;
  }

  testWidgets('badge shows 3, 2, 1 and hides at 0', (tester) async {
    final repo = await pump(tester, 3);
    expect(find.text('Còn 3 đơn miễn phí'), findsOneWidget);
    for (final n in [2, 1]) {
      repo.set(FakeNormalisationRepository.freeOrders(n));
      await tester.pump();
      await tester.pump();
      expect(find.text('Còn $n đơn miễn phí'), findsOneWidget);
    }
    repo.set(FakeNormalisationRepository.freeOrders(0));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('free-orders-badge')), findsNothing);
    expect(find.textContaining('miễn phí'), findsNothing);
  });

  testWidgets('badge is hidden when signed out', (tester) async {
    await tester.pumpWidget(
      screenApp(
        home: const Scaffold(body: FreeOrdersBadge()),
        overrides: [
          authStateProvider.overrideWith((_) => Stream.value(null)),
          normalisationRepositoryProvider.overrideWithValue(
            FakeNormalisationRepository(),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('free-orders-badge')), findsNothing);
  });
}
