import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/features/spot_walks/my_spot_walks_controller.dart';

import '../../support/fake_spot_walks_repository.dart';

final _t0 = DateTime.utc(2026, 12, 27, 3);

/// [n] counts back in time: 0 is the newest.
SpotWalk _sent(int n, {String? clientId}) => SpotWalk(
  id: 's$n',
  clientId: clientId,
  kind: SpotWalkKind.newSpot,
  status: SpotWalkStatus.processing,
  createdAt: _t0.subtract(Duration(hours: n)),
);

WalkItem _local(String id, {int hoursAgo = 0}) => WalkItem(
  clientId: id,
  ownerUid: 'a',
  createdAt: _t0.subtract(Duration(hours: hoursAgo)),
  nextAttemptAt: _t0,
  kind: SpotWalkKind.newSpot,
  state: WalkItemState.candidate,
  lengthM: 500,
  source: WalkSource.spotMap,
);

void main() {
  group('mergeWalkRows', () {
    test('the phone first, newest first, then the server in its order', () {
      final rows = mergeWalkRows(
        [_local('old', hoursAgo: 9), _local('new')],
        [_sent(0), _sent(1)],
      );
      expect(rows.map((r) => r.key), [
        'local-new',
        'local-old',
        'sent-s0',
        'sent-s1',
      ]);
    });

    test('a walk on both sides shows once, as the server tells it', () {
      final rows = mergeWalkRows(
        [_local('c1'), _local('c2')],
        [_sent(0, clientId: 'c1'), _sent(1)],
      );
      expect(rows.map((r) => r.key), ['local-c2', 'sent-s0', 'sent-s1']);
    });
  });

  test('walkDaysLeft rounds up and never says 0', () {
    int left(Duration age) => walkDaysLeft(_local('x'), _t0.add(age));
    expect(left(Duration.zero), 7);
    expect(left(const Duration(days: 1, hours: 23)), 6);
    expect(left(const Duration(days: 6, hours: 23)), 1);
    expect(left(const Duration(days: 8)), 1);
  });

  group('the sent walks', () {
    late FakeSpotWalksRepository repo;
    late ProviderContainer c;
    final provider = mySpotWalksControllerProvider('a');

    setUp(() {
      repo = FakeSpotWalksRepository();
      c = ProviderContainer.test(
        retry: (_, _) => null,
        overrides: [spotWalksRepositoryProvider.overrideWithValue(repo)],
      );
    });

    Future<void> start() async {
      c.listen(provider, (_, _) {});
      await pumpEventQueue();
    }

    MySpotWalksState state() => c.read(provider);
    List<String> ids() => [for (final w in state().sent) w.id];

    test('reads page after page to the end', () async {
      repo.page = SpotWalkPage(items: [_sent(0), _sent(1)], next: 'n1');
      repo.laterPages['n1'] = SpotWalkPage(items: [_sent(2)], next: 'n2');
      repo.laterPages['n2'] = SpotWalkPage(items: [_sent(3)]);
      c.listen(provider, (_, _) {});
      expect(state().loading, isTrue);
      await pumpEventQueue();
      expect(state().loading, isFalse);
      expect(ids(), ['s0', 's1']);
      // Twice at once asks once.
      await Future.wait([
        c.read(provider.notifier).loadMore(),
        c.read(provider.notifier).loadMore(),
      ]);
      expect(ids(), ['s0', 's1', 's2']);
      await c.read(provider.notifier).loadMore();
      expect(ids(), ['s0', 's1', 's2', 's3']);
      expect(state().wantsMore, isFalse);
      await c.read(provider.notifier).loadMore();
      expect(repo.cursors, ['n1', 'n2']);
    });

    test('a new walk keeps the older pages and loses none', () async {
      repo.page = SpotWalkPage(items: [_sent(1), _sent(2)], next: 'n1');
      repo.laterPages['n1'] = SpotWalkPage(items: [_sent(3)], next: 'n2');
      await start();
      await c.read(provider.notifier).loadMore();
      // s0 pushes s2 off the first page.
      repo.page = SpotWalkPage(items: [_sent(0), _sent(1)], next: 'x');
      await pumpEventQueue();
      expect(ids(), ['s0', 's1', 's2', 's3']);
      expect(state().next, 'n2');
    });

    test('a page in flight is dropped when the first one moves on', () async {
      repo.page = SpotWalkPage(items: [_sent(1), _sent(2)], next: 'n1');
      repo.laterPages['n1'] = SpotWalkPage(items: [_sent(3)]);
      await start();
      repo.moreGate = Completer();
      final more = c.read(provider.notifier).loadMore();
      repo.page = SpotWalkPage(items: [_sent(0), _sent(1)], next: 'x');
      await pumpEventQueue();
      repo.moreGate!.complete();
      await more;
      expect(ids(), ['s0', 's1']);
      expect(state().next, 'x');
      expect(state().wantsMore, isTrue);
    });

    test('a failed page waits for a retry', () async {
      repo.page = SpotWalkPage(items: [_sent(0)], next: 'n1');
      repo.laterPages['n1'] = SpotWalkPage(items: [_sent(1)]);
      repo.moreError = const ApiException(0, ApiException.network);
      await start();
      await c.read(provider.notifier).loadMore();
      expect(state().moreFailed, isTrue);
      expect(state().wantsMore, isFalse);
      repo.moreError = null;
      await c.read(provider.notifier).loadMore();
      expect(ids(), ['s0', 's1']);
      expect(state().moreFailed, isFalse);
    });

    test('a first page that failed comes with refresh', () async {
      repo.watchError = const ApiException(0, ApiException.network);
      await start();
      expect(state().failed, isTrue);
      expect(state().loading, isFalse);
      repo.watchError = null;
      repo.page = SpotWalkPage(items: [_sent(0)]);
      await c.read(provider.notifier).refresh();
      expect(state().failed, isFalse);
      expect(ids(), ['s0']);
    });

    test('refresh starts again from the first page', () async {
      repo.page = SpotWalkPage(items: [_sent(0)], next: 'n1');
      repo.laterPages['n1'] = SpotWalkPage(items: [_sent(1)]);
      await start();
      await c.read(provider.notifier).loadMore();
      await c.read(provider.notifier).refresh();
      expect(ids(), ['s0']);
      expect(state().next, 'n1');
    });

    test('a deleted walk goes at once, also from an older page', () async {
      repo.page = SpotWalkPage(items: [_sent(0)], next: 'n1');
      repo.laterPages['n1'] = SpotWalkPage(items: [_sent(1)]);
      await start();
      await c.read(provider.notifier).loadMore();
      c.read(provider.notifier).removed('s1');
      expect(ids(), ['s0']);
    });
  });
}
