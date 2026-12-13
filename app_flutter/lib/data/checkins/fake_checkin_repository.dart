// lib/data/checkins/fake_checkin_repository.dart
import 'dart:math' as math;

import 'package:photobooking/core/geo.dart';
import 'package:photobooking/core/vn_time.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';

class FakeCheckinSpot {
  const FakeCheckinSpot({
    required this.id,
    required this.name,
    required this.city,
    required this.lat,
    required this.lng,
    this.hidden = false,
    this.archived = false,
    this.seasonMonths = const [],
    this.coverUrl,
  });

  final String id;
  final String name;
  final String city;
  final double lat;
  final double lng;
  final bool hidden;
  final bool archived;
  final List<int> seasonMonths;
  final String? coverUrl;
}

class FakeCheckin {
  const FakeCheckin({
    required this.id,
    required this.userId,
    required this.spotId,
    required this.takenAt,
    required this.source,
    this.postId,
    this.imageUrl,
  });

  final String id;
  final String userId;
  final String spotId;
  final DateTime takenAt;
  final CheckinSource source;
  final String? postId;
  final String? imageUrl;
}

/// What the server holds, shared by every [FakeCheckinRepository] that reads
/// it as a different user.
class FakeCheckinWorld {
  FakeCheckinWorld({DateTime Function()? now}) : now = now ?? DateTime.now;

  final DateTime Function() now;
  final spots = <String, FakeCheckinSpot>{};
  final checkins = <FakeCheckin>[];
  final timelinePublic = <String, bool>{};
}

/// In-memory [CheckinRepository] that decides like booking-be (spec 12-12 §4):
/// geohash cells of 5/6/7 characters below zoom 15, spots from 15, hidden and
/// archived spots left out of the map, hidden spots left out of another
/// user's timeline, private timelines `not_found`. Empty by default: the app
/// uses it when the check-in API is not selected.
class FakeCheckinRepository implements CheckinRepository {
  FakeCheckinRepository({FakeCheckinWorld? world, this.uid = 'u1'})
    : world = world ?? FakeCheckinWorld();

  final FakeCheckinWorld world;
  final String uid;

  static int? precisionFor(int zoom) => zoom <= 9
      ? 5
      : zoom <= 12
      ? 6
      : zoom <= 14
      ? 7
      : null;

  @override
  Future<DensityPage> density({
    required GeoBounds bounds,
    required double zoom,
    int days = 90,
    bool inSeason = false,
  }) async {
    if (!zoom.isFinite || zoom < 0 || zoom > 22 || days < 1 || days > 365) {
      throw const CheckinError('invalid_argument');
    }
    final now = world.now();
    // The first counted Vietnam day, as the server's `fromDay`.
    final first = toVn(now.subtract(Duration(days: days)));
    final from = fromVnWallClock(DateTime.utc(first.year, first.month, first.day));
    final month = toVn(now).month;
    final counts = <String, int>{};
    for (final c in world.checkins) {
      final s = world.spots[c.spotId];
      if (s == null || s.hidden || s.archived) continue;
      if (c.takenAt.isBefore(from)) continue;
      if (s.lng < bounds.west || s.lng > bounds.east) continue;
      if (s.lat < bounds.south || s.lat > bounds.north) continue;
      if (inSeason && !s.seasonMonths.contains(month)) continue;
      counts[s.id] = (counts[s.id] ?? 0) + 1;
    }
    final precision = precisionFor(zoom.floor());
    if (precision == null) {
      final spots = [
        for (final MapEntry(:key, :value) in counts.entries)
          DensitySpot(
            spotId: key,
            name: world.spots[key]!.name,
            lat: world.spots[key]!.lat,
            lng: world.spots[key]!.lng,
            count: value,
            coverUrl: world.spots[key]!.coverUrl,
          ),
      ]..sort((a, b) => b.count != a.count
          ? b.count.compareTo(a.count)
          : a.spotId.compareTo(b.spotId));
      return DensityPage(precision: null, cells: const [], spots: spots.take(100).toList());
    }
    final cells = <String, int>{};
    for (final MapEntry(:key, :value) in counts.entries) {
      final s = world.spots[key]!;
      final cell = encodeGeohash(s.lat, s.lng, precision: precision);
      cells[cell] = (cells[cell] ?? 0) + value;
    }
    final out = [
      for (final MapEntry(:key, :value) in cells.entries)
        () {
          final c = decodeGeohash(key);
          return DensityCell(cell: key, lat: c.lat, lng: c.lng, count: value);
        }(),
    ]..sort((a, b) => b.count != a.count
        ? b.count.compareTo(a.count)
        : a.cell.compareTo(b.cell));
    return DensityPage(
      precision: precision,
      cells: out.take(500).toList(),
      spots: const [],
    );
  }

  TimelinePage _timeline(String owner, String? cursor, int limit) {
    if (limit < 1 || limit > 100) throw const CheckinError('invalid_argument');
    final own = owner == uid;
    final rows = [
      for (final c in world.checkins)
        if (c.userId == owner &&
            world.spots[c.spotId] != null &&
            (own || !world.spots[c.spotId]!.hidden))
          c,
    ]..sort((a, b) => b.takenAt != a.takenAt
        ? b.takenAt.compareTo(a.takenAt)
        : b.id.compareTo(a.id));
    final start = cursor == null ? 0 : int.parse(cursor);
    final end = math.min(start + limit, rows.length);
    return TimelinePage(
      items: [
        for (final c in rows.sublist(start, end))
          () {
            final s = world.spots[c.spotId]!;
            final vn = toVn(c.takenAt);
            return CheckinEntry(
              id: c.id,
              spotId: s.id,
              spotName: s.name,
              city: s.city,
              takenAt: c.takenAt,
              inSeason: s.seasonMonths.contains(vn.month),
              source: c.source,
              month:
                  '${vn.year.toString().padLeft(4, '0')}-${vn.month.toString().padLeft(2, '0')}',
              postId: c.postId,
              imageUrl: c.imageUrl,
            );
          }(),
      ],
      next: end < rows.length ? '$end' : null,
    );
  }

  @override
  Future<TimelinePage> myCheckins({String? cursor, int limit = 20}) async =>
      _timeline(uid, cursor, limit);

  @override
  Future<TimelinePage> userCheckins(
    String uid, {
    String? cursor,
    int limit = 20,
  }) async {
    if (uid != this.uid && world.timelinePublic[uid] != true) {
      throw const CheckinError('not_found');
    }
    return _timeline(uid, cursor, limit);
  }

  @override
  Future<bool> timelinePublic() async => world.timelinePublic[uid] ?? false;

  @override
  Future<void> setTimelinePublic(bool value) async =>
      world.timelinePublic[uid] = value;
}
