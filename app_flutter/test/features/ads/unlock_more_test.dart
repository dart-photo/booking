import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/features/ads/unlock_more.dart';

import '../../support/ads_world.dart';
import '../../support/idle.dart';

/// A list stand-in: [UnlockMoreTile] counts unlocks; a plain button calls
/// [showUnlockAd] directly and keeps what it returned.
class _Host extends ConsumerWidget {
  const _Host({required this.unlocks, required this.results});
  final ValueNotifier<int> unlocks;
  final List<bool> results;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: ListView(
      children: [
        ValueListenableBuilder<int>(
          valueListenable: unlocks,
          builder: (_, n, _) => Text('unlocks $n'),
        ),
        UnlockMoreTile(batchSize: 5, onUnlocked: () => unlocks.value++),
        TextButton(
          key: const Key('direct'),
          onPressed: () async => results.add(await showUnlockAd(context, ref)),
          child: const Text('direct'),
        ),
      ],
    ),
  );
}

Future<(ValueNotifier<int>, List<bool>)> _pump(
  WidgetTester tester,
  AdsWorld w,
) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final unlocks = ValueNotifier(0);
  addTearDown(unlocks.dispose);
  final results = <bool>[];
  await tester.pumpWidget(w.app(_Host(unlocks: unlocks, results: results)));
  await tester.pumpAndSettle();
  return (unlocks, results);
}

Finder get _unlockButton => find.descendant(
  of: find.byType(UnlockMoreTile),
  matching: find.byType(AppButton),
);

void main() {
  testWidgets('the tile says how many unlock and is not the primary button', (
    tester,
  ) async {
    await _pump(tester, AdsWorld());
    expect(find.text('Xem thêm 5 thợ'), findsOneWidget);
    expect(find.text('Xem một quảng cáo ngắn để mở khóa'), findsOneWidget);
    expect(find.byType(AppButton), findsOneWidget);
    expect(find.widgetWithText(AppButton, 'Mở khóa'), findsOneWidget);
    await expectIdle(tester);
  });

  testWidgets('sponsor sheet → Tiếp tục returns true and records completion', (
    tester,
  ) async {
    final w = AdsWorld(next: sponsoredAd(slot: SponsoredSlot.unlock));
    final (unlocks, _) = await _pump(tester, w);
    await tester.tap(_unlockButton);
    await tester.pumpAndSettle();
    expect(w.repo.picks, [SponsoredSlot.unlock]);
    expect(find.text('Được tài trợ'), findsOneWidget);
    expect(find.text('Studio Ánh Dương'), findsOneWidget);
    expect(w.repo.recorded, [('sad_1', SponsoredEvent.impression)]);
    await expectIdle(tester);

    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Tiếp tục'), findsNothing);
    expect(unlocks.value, 1);
    expect(w.repo.recorded, [
      ('sad_1', SponsoredEvent.impression),
      ('sad_1', SponsoredEvent.completion),
    ]);
    expect(w.network.rewardedUnits, isEmpty);
    await expectIdle(tester);
  });

  testWidgets('sponsor sheet → CTA opens the target, records click, unlocks', (
    tester,
  ) async {
    final w = AdsWorld(next: sponsoredAd(slot: SponsoredSlot.unlock));
    final (unlocks, _) = await _pump(tester, w);
    await tester.tap(_unlockButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem studio'));
    await tester.pumpAndSettle();
    expect(find.text('profile ph_studio'), findsOneWidget);
    expect(w.repo.recorded.last, ('sad_1', SponsoredEvent.click));
    expect(unlocks.value, 1);
  });

  testWidgets('dismissing the sponsor sheet does not unlock', (tester) async {
    final w = AdsWorld(next: sponsoredAd(slot: SponsoredSlot.unlock));
    final (unlocks, results) = await _pump(tester, w);
    await tester.tap(find.byKey(const Key('direct')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 20));
    await tester.pumpAndSettle();
    expect(find.text('Tiếp tục'), findsNothing);
    expect(results, [false]);
    expect(unlocks.value, 0);
  });

  testWidgets('no sponsor, rewarded false → true (free unlock)', (
    tester,
  ) async {
    final w = AdsWorld(policy: adsOn(unlockFallback: true));
    final (unlocks, results) = await _pump(tester, w);
    await tester.tap(find.byKey(const Key('direct')));
    await tester.pumpAndSettle();
    expect(w.network.rewardedUnits, [testRewardedUnit]);
    expect(results, [true]);
    await tester.tap(_unlockButton);
    await tester.pumpAndSettle();
    expect(unlocks.value, 1);
    expect(find.text('Tiếp tục'), findsNothing);
    await expectIdle(tester);
  });

  testWidgets('no sponsor, rewarded earned → true', (tester) async {
    final w = AdsWorld(
      policy: adsOn(unlockFallback: true),
      network: TestAdNetwork(rewardEarned: true),
    );
    final (_, results) = await _pump(tester, w);
    await tester.tap(find.byKey(const Key('direct')));
    await tester.pumpAndSettle();
    expect(results, [true]);
  });

  testWidgets('no sponsor and no fallback → true without an ad', (
    tester,
  ) async {
    final w = AdsWorld();
    final (_, results) = await _pump(tester, w);
    await tester.tap(find.byKey(const Key('direct')));
    await tester.pumpAndSettle();
    expect(w.repo.picks, [SponsoredSlot.unlock]);
    expect(w.network.rewardedUnits, isEmpty);
    expect(results, [true]);
  });

  testWidgets('policy unlock off → true without a sheet', (tester) async {
    for (final policy in [AdsPolicy.off, adsOn(unlock: false)]) {
      final w = AdsWorld(policy: policy, next: sponsoredAd());
      final (_, results) = await _pump(tester, w);
      await tester.tap(find.byKey(const Key('direct')));
      await tester.pumpAndSettle();
      expect(results, [true]);
      expect(w.repo.picks, isEmpty);
      expect(find.text('Tiếp tục'), findsNothing);
      await expectIdle(tester);
    }
  });
}
