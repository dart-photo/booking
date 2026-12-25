// lib/data/badges/http_badge_repository.dart
import 'package:photobooking/data/badges/badge.dart';
import 'package:photobooking/data/badges/badge_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

/// `BadgeRepository` over the booking-be API (#52); earned badges and progress
/// refresh on `user:<uid>:badges`.
class HttpBadgeRepository implements BadgeRepository {
  HttpBadgeRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  List<Map<String, dynamic>> _items(Object? json) => [
    for (final i
        in (json is Map && json['items'] is List
            ? json['items'] as List
            : const []))
      if (i is Map) i.cast<String, dynamic>(),
  ];

  @override
  Future<List<BadgeDefinition>> catalog() async {
    final defs = [
      for (final m in _items(await _api.get(ApiPaths.badges)))
        BadgeDefinition(
          id: m['id'] as String,
          name: m['name'] as String,
          shortName: m['shortName'] as String?,
          description: m['description'] as String,
          icon: m['icon'] as String,
          source: BadgeSource.fromCode(m['source']),
          audience: m['audience'] as String,
          order: m['order'] as int,
          hiddenWhenLocked: m['hiddenWhenLocked'] == true,
          hasProgress: m['progress'] is String && m['progress'] != 'none',
        ),
    ];
    return defs..sort((a, b) => a.order.compareTo(b.order));
  }

  @override
  Stream<List<EarnedBadge>> watchEarned(String uid) => watchQuery(
    topics: ['user:$uid:badges'],
    channel: channel,
    fetch: () async => [
      for (final m in _items(await _api.get(ApiPaths.userBadges(uid))))
        EarnedBadge(
          badgeId: m['badgeId'] as String,
          awardedAt: DateTime.parse(m['awardedAt'] as String).toUtc(),
          snapshotText: (m['snapshotText'] as String?)?.isEmpty == true
              ? null
              : m['snapshotText'] as String?,
        ),
    ],
  );

  @override
  Stream<Map<String, BadgeProgressEntry>> watchProgress(String uid) =>
      watchQuery(
        topics: ['user:$uid:badges'],
        channel: channel,
        fetch: () async {
          final json = await _api.get(ApiPaths.myBadgeProgress);
          return {
            if (json is Map)
              for (final e in json.entries)
                if (e.key is String && e.value is Map)
                  e.key as String: BadgeProgressEntry(
                    current: (e.value as Map)['current'] as int,
                    target: (e.value as Map)['target'] as int,
                  ),
          };
        },
      );
}
