// lib/data/spot_walks/http_spot_walks_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_wire.dart';
import 'package:photobooking/data/spot_walks/spot_walks_repository.dart';

/// `SpotWalksRepository` over the booking-be API (be#161, be#162). My walks
/// and my rewards are live through `user:<uid>:spot_walks` and
/// `user:<uid>:fee_rewards`.
class HttpSpotWalksRepository implements SpotWalksRepository {
  HttpSpotWalksRepository(this._api, {this.channel});

  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  static const _pageSize = 20;

  /// A long track is several hundred KB, too much for the default timeout on
  /// a weak mobile network.
  static const _submitTimeout = Duration(seconds: 60);

  @override
  Stream<SpotWalkPage> watchMine(String uid) => watchQuery(
    topics: ['user:$uid:spot_walks'],
    channel: channel,
    fetch: _page,
  );

  @override
  Future<SpotWalkPage> minePage({required String after}) => _page(after);

  Future<SpotWalkPage> _page([String? after]) async => spotWalkPageFromJson(
    await _api.get(
      ApiPaths.mySpotWalks,
      query: {'after': ?after, 'limit': '$_pageSize'},
    ),
  );

  @override
  Future<SpotWalk> submit(
    Map<String, Object?> body, {
    required String clientId,
  }) async => spotWalkFromJson(
    await _api.post(
      ApiPaths.spotWalks,
      body,
      idempotencyKey: clientId,
      timeout: _submitTimeout,
    ),
  );

  @override
  Future<void> delete(String walkId) async {
    await _api.delete(ApiPaths.mySpotWalk(walkId));
  }

  @override
  Stream<MyFeeRewards> watchRewards(String uid) => watchQuery(
    topics: ['user:$uid:fee_rewards'],
    channel: channel,
    fetch: () async =>
        myFeeRewardsFromJson(await _api.get(ApiPaths.myFeeRewards)),
  );

  /// The point travels in the body, never in the URL.
  @override
  Future<List<SpotLookupHit>> lookup(MapPoint at) async => spotLookupFromJson(
    await _api.post(ApiPaths.spotLookup, {'lat': at.lat, 'lng': at.lng}),
  );
}
