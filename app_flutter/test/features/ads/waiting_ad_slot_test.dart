import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/features/ads/waiting_ad_slot.dart';

import '../../support/ads_world.dart';
import '../../support/idle.dart';

/// A waiting screen stand-in: status above, cancel below, the slot between.
/// [show] mounts and unmounts the slot, as leaving and coming back would.
class _Host extends StatelessWidget {
  const _Host({required this.show});
  final ValueNotifier<bool> show;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ValueListenableBuilder<bool>(
      valueListenable: show,
      builder: (_, on, _) => ListView(
        children: [
          const Text('status'),
          if (on) const WaitingAdSlot(contextId: 'booking:b1'),
          const Text('cancel'),
        ],
      ),
    ),
  );
}

Future<ValueNotifier<bool>> _pump(WidgetTester tester, AdsWorld w) async {
  final show = ValueNotifier(true);
  addTearDown(show.dispose);
  await tester.pumpWidget(w.app(_Host(show: show)));
  await tester.pumpAndSettle();
  return show;
}

void main() {
  testWidgets('policy off → nothing and no pick call', (tester) async {
    final w = AdsWorld(policy: AdsPolicy.off, next: sponsoredAd());
    await _pump(tester, w);
    expect(w.repo.picks, isEmpty);
    expect(find.text('Được tài trợ'), findsNothing);
    expect(find.text('Quảng cáo'), findsNothing);
    expect(
      tester.getSize(find.byType(WaitingAdSlot)).height,
      0,
      reason: 'a hidden slot takes no room',
    );
    await expectIdle(tester);
  });

  testWidgets('waiting slot off with ads on → nothing', (tester) async {
    final w = AdsWorld(policy: adsOn(waiting: false), next: sponsoredAd());
    await _pump(tester, w);
    expect(w.repo.picks, isEmpty);
    expect(find.text('Được tài trợ'), findsNothing);
  });

  testWidgets('sponsor → card with Được tài trợ, one impression across '
      'rebuilds', (tester) async {
    final w = AdsWorld(next: sponsoredAd());
    final show = await _pump(tester, w);
    expect(w.repo.picks, [SponsoredSlot.waiting]);
    expect(find.text('Được tài trợ'), findsOneWidget);
    expect(find.text('Studio Ánh Dương'), findsOneWidget);
    expect(find.text('Studio chụp ảnh gia đình'), findsOneWidget);
    expect(find.text('Giảm 10% khi đặt kèm thợ'), findsOneWidget);
    expect(find.text('Xem studio'), findsOneWidget);
    expect(
      find.byKey(
        const ValueKey('photo:https://media.nag.test/sponsored/sad_1.jpg'),
      ),
      findsOneWidget,
    );
    expect(find.text('status'), findsOneWidget);
    expect(find.text('cancel'), findsOneWidget);
    expect(w.repo.recorded, [('sad_1', SponsoredEvent.impression)]);
    await expectIdle(tester);

    show.value = false;
    await tester.pumpAndSettle();
    show.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Được tài trợ'), findsOneWidget);
    expect(w.repo.recorded, [
      ('sad_1', SponsoredEvent.impression),
    ], reason: 'one impression per booking, not per render');
    await expectIdle(tester);
  });

  testWidgets('no sponsor + fallback → Quảng cáo + fake banner', (
    tester,
  ) async {
    final w = AdsWorld(policy: adsOn(waitingFallback: true));
    await _pump(tester, w);
    expect(find.text('Quảng cáo'), findsOneWidget);
    expect(find.text('Được tài trợ'), findsNothing);
    expect(find.byKey(const Key('fake-banner')), findsOneWidget);
    expect(w.network.bannerUnits, [testBannerUnit]);
    expect(w.repo.recorded, isEmpty);
    await expectIdle(tester);
  });

  testWidgets('no sponsor, fallback but no unit id → nothing', (tester) async {
    final w = AdsWorld(policy: adsOn(waitingFallback: true, withUnits: false));
    await _pump(tester, w);
    expect(find.text('Quảng cáo'), findsNothing);
    expect(w.network.bannerUnits, isEmpty);
  });

  testWidgets('no sponsor and no fallback → nothing', (tester) async {
    final w = AdsWorld();
    await _pump(tester, w);
    expect(w.repo.picks, [SponsoredSlot.waiting]);
    expect(find.text('Quảng cáo'), findsNothing);
    expect(find.text('Được tài trợ'), findsNothing);
    expect(w.network.bannerUnits, isEmpty);
    expect(tester.getSize(find.byType(WaitingAdSlot)).height, 0);
    await expectIdle(tester);
  });

  testWidgets('banner onFailed → collapses', (tester) async {
    final w = AdsWorld(policy: adsOn(waitingFallback: true));
    await _pump(tester, w);
    expect(find.byKey(const Key('fake-banner')), findsOneWidget);
    w.network.failBanner!();
    await tester.pumpAndSettle();
    expect(find.text('Quảng cáo'), findsNothing);
    expect(find.byKey(const Key('fake-banner')), findsNothing);
    expect(tester.getSize(find.byType(WaitingAdSlot)).height, 0);
    expect(find.text('cancel'), findsOneWidget);
    await expectIdle(tester);
  });

  testWidgets('tap profile pushes /u/<id> and records click', (tester) async {
    final w = AdsWorld(next: sponsoredAd());
    await _pump(tester, w);
    await tester.tap(find.text('Xem studio'));
    await tester.pumpAndSettle();
    expect(find.text('profile ph_studio'), findsOneWidget);
    expect(w.repo.recorded, [
      ('sad_1', SponsoredEvent.impression),
      ('sad_1', SponsoredEvent.click),
    ]);
  });

  testWidgets('tap a url sponsor opens it outside and records click', (
    tester,
  ) async {
    final url = Uri.parse('https://aodai.nag.test');
    final w = AdsWorld(next: sponsoredAd(target: SponsoredTarget.url(url)));
    await _pump(tester, w);
    await tester.tap(find.text('Studio chụp ảnh gia đình'));
    await tester.pumpAndSettle();
    expect(w.launcher.opened, [url]);
    expect(w.repo.recorded.last, ('sad_1', SponsoredEvent.click));
    expect(find.text('status'), findsOneWidget);
  });
}
