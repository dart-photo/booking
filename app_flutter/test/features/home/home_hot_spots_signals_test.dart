// test/features/home/home_hot_spots_signals_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/spots/spot_signal_sender.dart';
import 'package:photobooking/features/home/home_screen.dart';

import '../../data/http/mock_api.dart';
import '../../support/discovery_world.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';

SpotEntry _entry(String id) => SpotEntry(
  spotId: id,
  name: 'Điểm $id',
  city: 'Hà Nội',
  areaCode: 'hn',
  cardUrl: 'https://example.com/$id.jpg',
  lat: 21.05,
  lng: 105.82,
  radiusM: 2000,
  seasonMonths: const [10, 11, 12],
  inSeason: true,
  pinned: false,
  hidden: false,
  hotScore: 50,
  openSchedules: 3,
  providersWeek: 2,
  providersWeekend: 2,
  upcomingEvents: 1,
);

void main() {
  testWidgets('the hot row sends an impression with its rank once per card, and a click on tap', (tester) async {
    final world = DiscoveryWorld();
    await world.init();
    final fakeSpots = FakeSpotRepository()
      ..seedRanking('all', [_entry('spot-1'), _entry('spot-2')]);
    final api = MockApi({'POST /v1/spots/signals': (_) => (204, null)});
    final sender = SpotSignalSender(api.api());
    sender.startList('rules-v1');

    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/spots/:id',
          builder: (_, s) => Text('spot ${s.pathParameters['id']}'),
        ),
      ],
    );
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          ...world.overrides,
          spotRepositoryProvider.overrideWithValue(fakeSpots),
          spotSignalSenderProvider.overrideWithValue(sender),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('hot-spot-spot-1')));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await sender.flush();
    });

    final items = [
      for (final r in api.requests)
        ...(jsonDecode(r.body) as Map)['items'] as List,
    ];
    expect(items, [
      {'spotId': 'spot-1', 'kind': 'impression', 'rank': 0, 'algorithm': 'rules-v1'},
      {'spotId': 'spot-2', 'kind': 'impression', 'rank': 1, 'algorithm': 'rules-v1'},
      {'spotId': 'spot-1', 'kind': 'click'},
    ]);
    sender.dispose();
  });
}
