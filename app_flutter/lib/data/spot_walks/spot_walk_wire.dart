// lib/data/spot_walks/spot_walk_wire.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';

// Required fields are strict (a missing or mistyped one is
// `ApiException(200, 'malformed')`); optional ones may be absent or null.

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

T _req<T>(Map<String, dynamic> m, String key) =>
    m[key] is T ? m[key] as T : _malformed();

T? _opt<T>(Map<String, dynamic> m, String key) =>
    m[key] == null ? null : _req<T>(m, key);

DateTime _time(Map<String, dynamic> m, String key) {
  final raw = _req<String>(m, key);
  if (!raw.endsWith('Z')) _malformed();
  return DateTime.tryParse(raw)?.toUtc() ?? _malformed();
}

SpotWalk spotWalkFromJson(Object? json) {
  final m = _map(json);
  final reason = _opt<String>(m, 'reason');
  return SpotWalk(
    id: _req(m, 'id'),
    clientId: _opt(m, 'clientId'),
    kind: SpotWalkKind.tryParse(_req(m, 'kind')) ?? _malformed(),
    status: SpotWalkStatus.tryParse(_req(m, 'status')) ?? _malformed(),
    name: _opt(m, 'name'),
    targetSpotId: _opt(m, 'targetSpotId'),
    reason: reason == null ? null : SpotWalkReason.parse(reason),
    existingSpotId: _opt(m, 'existingSpotId'),
    spotId: _opt(m, 'spotId'),
    createdAt: _time(m, 'createdAt'),
    processedAt: m['processedAt'] == null ? null : _time(m, 'processedAt'),
    reward: m['reward'] == null
        ? null
        : FeeRewardStatus.tryParse(_req(_map(m['reward']), 'status')) ??
              _malformed(),
  );
}

/// A row this build cannot read is left out and reported, so one new status
/// does not blank the list.
SpotWalkPage spotWalkPageFromJson(Object? json) {
  final m = _map(json);
  return SpotWalkPage(
    items: listReported(
      _req<List<Object?>>(m, 'items'),
      spotWalkFromJson,
      list: 'spot walks',
    ),
    next: _opt(m, 'next'),
  );
}

MyFeeRewards myFeeRewardsFromJson(Object? json) {
  final m = _map(json);
  return MyFeeRewards(
    available: _req(m, 'available'),
    grantedThisMonth: _req(m, 'grantedThisMonth'),
    monthlyCap: _req(m, 'monthlyCap'),
    active: _req(m, 'active'),
  );
}

/// The hits of `POST /v1/spots/lookup`, in the server's order.
List<SpotLookupHit> spotLookupFromJson(Object? json) => [
  for (final raw in _req<List<Object?>>(_map(json), 'items'))
    if (_map(raw) case final m)
      SpotLookupHit(
        spotId: _req(m, 'spotId'),
        name: _req(m, 'name'),
        walkNeeded: _req(m, 'walkNeeded'),
        byBorder: _req(m, 'byBorder'),
      ),
];
