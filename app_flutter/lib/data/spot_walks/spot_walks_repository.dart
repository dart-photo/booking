// lib/data/spot_walks/spot_walks_repository.dart
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';

/// Walks a user records to add or complete a photo spot, and the fee rewards
/// they earn (S29.14-S29.16). Refusals are `ApiException`s with the code of
/// the server.
abstract interface class SpotWalksRepository {
  /// The first page of my walks (20, newest first), live.
  Stream<SpotWalkPage> watchMine(String uid);

  /// The page after the one whose `next` is [after].
  Future<SpotWalkPage> minePage({required String after});

  /// Sends a recorded walk. The same [clientId] again answers the walk the
  /// server already has, so a send whose answer was lost can be repeated.
  Future<SpotWalk> submit(
    Map<String, Object?> body, {
    required String clientId,
  });

  /// Deletes a walk that is not published or removed.
  Future<void> delete(String walkId);

  /// My fee rewards, live.
  Stream<MyFeeRewards> watchRewards(String uid);

  /// The spots holding [at], in the server's order.
  Future<List<SpotLookupHit>> lookup(MapPoint at);
}
