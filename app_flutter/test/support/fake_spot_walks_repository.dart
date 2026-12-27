// test/support/fake_spot_walks_repository.dart
import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walks_repository.dart';

/// Walks and rewards of one user in memory. [page] and [rewards] answer the
/// streams; setting one emits to every open listener. [submit] dedups by
/// `clientId` and [delete] refuses what the server refuses.
class FakeSpotWalksRepository implements SpotWalksRepository {
  FakeSpotWalksRepository({DateTime? now})
    : now = now ?? DateTime.utc(2026, 12, 22, 3);

  /// `createdAt` of the walks [submit] makes.
  DateTime now;

  final _pages = StreamController<SpotWalkPage>.broadcast(sync: true);
  final _rewards = StreamController<MyFeeRewards>.broadcast(sync: true);

  SpotWalkPage _page = const SpotWalkPage(items: []);
  SpotWalkPage get page => _page;
  set page(SpotWalkPage value) => _pages.add(_page = value);

  /// Changes [page] without telling the listeners.
  set quietPage(SpotWalkPage value) => _page = value;

  MyFeeRewards _myRewards = const MyFeeRewards(
    available: 0,
    grantedThisMonth: 0,
    monthlyCap: 0,
    active: false,
  );
  MyFeeRewards get rewards => _myRewards;
  set rewards(MyFeeRewards value) => _rewards.add(_myRewards = value);

  /// What [minePage] answers, by cursor.
  final Map<String, SpotWalkPage> laterPages = {};

  /// What [lookup] answers.
  List<SpotLookupHit> hits = const [];

  /// Thrown by the next calls while set.
  Object? submitError;
  Object? deleteError;
  Object? lookupError;

  /// What a new [watchMine] listener hears instead of [page] while set.
  Object? watchError;
  Object? moreError;

  /// [minePage] answers once it completes.
  Completer<void>? moreGate;

  /// The cursors [minePage] was asked for.
  final cursors = <String>[];

  final submits = <({Map<String, Object?> body, String clientId})>[];
  final deletes = <String>[];
  final lookups = <MapPoint>[];

  static Stream<T> _live<T>(T Function() current, Stream<T> changes) =>
      Stream.multi((out) {
        out.add(current());
        final sub = changes.listen(out.add);
        out.onCancel = sub.cancel;
      });

  @override
  Stream<SpotWalkPage> watchMine(String uid) => switch (watchError) {
    final error? => Stream.error(error),
    null => _live(() => _page, _pages.stream),
  };

  @override
  Stream<MyFeeRewards> watchRewards(String uid) =>
      _live(() => _myRewards, _rewards.stream);

  @override
  Future<SpotWalkPage> minePage({required String after}) async {
    cursors.add(after);
    await moreGate?.future;
    if (moreError case final error?) throw error;
    return laterPages[after] ?? const SpotWalkPage(items: []);
  }

  @override
  Future<SpotWalk> submit(
    Map<String, Object?> body, {
    required String clientId,
  }) async {
    submits.add((body: body, clientId: clientId));
    if (submitError case final error?) throw error;
    for (final walk in _page.items) {
      if (walk.clientId == clientId) return walk;
    }
    final walk = SpotWalk(
      id: 'walk_$clientId',
      clientId: clientId,
      kind: SpotWalkKind.values.firstWhere((k) => k.code == body['kind']),
      status: SpotWalkStatus.processing,
      name: body['name'] as String?,
      targetSpotId: body['targetSpotId'] as String?,
      createdAt: now,
    );
    page = SpotWalkPage(items: [walk, ..._page.items], next: _page.next);
    return walk;
  }

  @override
  Future<void> delete(String walkId) async {
    deletes.add(walkId);
    if (deleteError case final error?) throw error;
    final walk = _page.items.where((w) => w.id == walkId).firstOrNull;
    if (walk == null) throw const ApiException(404, 'not_found');
    if (walk.status == SpotWalkStatus.published ||
        walk.status == SpotWalkStatus.removed) {
      throw const ApiException(409, 'conflict');
    }
    page = SpotWalkPage(
      items: [
        for (final w in _page.items)
          if (w.id != walkId) w,
      ],
      next: _page.next,
    );
  }

  @override
  Future<List<SpotLookupHit>> lookup(MapPoint at) async {
    lookups.add(at);
    if (lookupError case final error?) throw error;
    return hits;
  }
}
