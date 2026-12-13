// lib/data/checkins/checkin_repository.dart
import 'package:flutter/foundation.dart';

/// A map viewport in degrees, sent as `bbox=west,south,east,north`.
@immutable
class GeoBounds {
  const GeoBounds({
    required this.west,
    required this.south,
    required this.east,
    required this.north,
  });

  final double west;
  final double south;
  final double east;
  final double north;

  @override
  bool operator ==(Object other) =>
      other is GeoBounds &&
      other.west == west &&
      other.south == south &&
      other.east == east &&
      other.north == north;

  @override
  int get hashCode => Object.hash(west, south, east, north);

  @override
  String toString() => 'GeoBounds($west,$south,$east,$north)';
}

/// Check-ins summed over one geohash cell; [lat]/[lng] is the cell centre.
@immutable
class DensityCell {
  const DensityCell({
    required this.cell,
    required this.lat,
    required this.lng,
    required this.count,
  });

  final String cell;
  final double lat;
  final double lng;
  final int count;
}

/// Check-ins at one spot (zoom ≥ 15). [coverUrl] is the spot's cover, never a
/// user's photo.
@immutable
class DensitySpot {
  const DensitySpot({
    required this.spotId,
    required this.name,
    required this.lat,
    required this.lng,
    required this.count,
    required this.coverUrl,
  });

  final String spotId;
  final String name;
  final double lat;
  final double lng;
  final int count;
  final String? coverUrl;
}

/// One answer of the density map: [cells] of geohash length [precision]
/// (5, 6 or 7) below zoom 15, else [precision] null and [spots].
@immutable
class DensityPage {
  const DensityPage({
    required this.precision,
    required this.cells,
    required this.spots,
  });

  final int? precision;
  final List<DensityCell> cells;
  final List<DensitySpot> spots;
}

enum CheckinSource { post, handover }

/// One check-in of a timeline. [postId]/[imageUrl] are null for a handover.
/// [month] (`yyyy-MM`, Vietnam time) comes from the server and groups the list.
@immutable
class CheckinEntry {
  const CheckinEntry({
    required this.id,
    required this.spotId,
    required this.spotName,
    required this.city,
    required this.takenAt,
    required this.inSeason,
    required this.source,
    required this.month,
    this.postId,
    this.imageUrl,
  });

  final String id;
  final String spotId;
  final String spotName;
  final String city;
  final DateTime takenAt;
  final bool inSeason;
  final CheckinSource source;
  final String month;
  final String? postId;
  final String? imageUrl;
}

/// A page of a timeline, newest first; [next] is the `after` cursor.
@immutable
class TimelinePage {
  const TimelinePage({required this.items, required this.next});

  final List<CheckinEntry> items;
  final String? next;
}

/// A refused or failed check-in call; [code] is the server's
/// (`invalid_argument`, `not_found`, …) or the client's (`network`).
class CheckinError implements Exception {
  const CheckinError(this.code);
  final String code;

  @override
  String toString() => 'CheckinError($code)';
}

/// Check-ins at photo spots (be#64, spec 12-12 §4): the density map and the
/// timelines. Every call needs a signed-in user.
abstract class CheckinRepository {
  Future<DensityPage> density({
    required GeoBounds bounds,
    required double zoom,
    int days = 90,
    bool inSeason = false,
  });

  Future<TimelinePage> myCheckins({String? cursor, int limit = 20});

  /// Throws `CheckinError('not_found')` when the timeline is private.
  Future<TimelinePage> userCheckins(String uid, {String? cursor, int limit = 20});

  Future<bool> timelinePublic();

  Future<void> setTimelinePublic(bool value);
}
