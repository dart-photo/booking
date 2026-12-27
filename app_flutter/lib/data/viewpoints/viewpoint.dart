// lib/data/viewpoints/viewpoint.dart
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:photobooking/data/map/geo.dart';

/// Value equality over a list of parts; lists compare by content.
mixin _Value {
  List<Object?> get _props;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is _Value &&
      _deepEquals(_props, other._props);

  @override
  int get hashCode => Object.hashAll([runtimeType, ..._props.map(_hash)]);
}

bool _deepEquals(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

int _hash(Object? v) => v is List ? Object.hashAll(v.map(_hash)) : v.hashCode;

/// Moderation state of a viewpoint (wire codes = names).
enum ViewpointStatus {
  draft,
  submitted,
  approved,
  rejected,
  archived;

  /// Unknown codes are a [FormatException] (never silently a default).
  static ViewpointStatus parse(Object? code) {
    for (final s in values) {
      if (s.name == code) return s;
    }
    throw FormatException('unknown viewpoint status: $code');
  }
}

/// Order of the staff lists (query `sort`, be#81).
enum ListSort {
  newest,
  oldest;

  String get code => name;
}

/// When a viewpoint is at its best; the wire code is the name.
enum BestTime {
  sunrise,
  morning,
  noon,
  afternoon,
  sunset,
  night;

  String get code => name;

  static BestTime? tryParse(Object? code) {
    for (final t in values) {
      if (t.name == code) return t;
    }
    return null;
  }
}

/// What the caller may do in the collector: `creator` drafts and submits,
/// `admin` also reviews.
enum CollectorRole {
  creator,
  admin;

  bool get canReview => this == admin;
}

@immutable
class SpotZone with _Value {
  const SpotZone({
    required this.id,
    required this.name,
    required this.color,
    required this.area,
  });

  final String id;
  final String name;
  final Color color;
  final List<MapPoint> area;

  @override
  List<Object?> get _props => [id, name, color, area];
}

@immutable
class SpotFloor with _Value {
  const SpotFloor({
    required this.code,
    required this.name,
    required this.heightM,
  });

  final String code;
  final String name;
  final double heightM;

  @override
  List<Object?> get _props => [code, name, heightM];
}

@immutable
class ProfileSample with _Value {
  const ProfileSample({
    required this.distanceM,
    required this.at,
    this.elevationM,
  });

  final double distanceM;
  final MapPoint at;
  final double? elevationM;

  @override
  List<Object?> get _props => [distanceM, at, elevationM];
}

@immutable
class PathProfile with _Value {
  const PathProfile({
    required this.samples,
    required this.lengthM,
    required this.ascentM,
    required this.descentM,
    this.minM,
    this.maxM,
  });

  final List<ProfileSample> samples;
  final double lengthM;
  final double ascentM;
  final double descentM;
  final double? minM;
  final double? maxM;

  @override
  List<Object?> get _props => [samples, lengthM, ascentM, descentM, minM, maxM];
}

@immutable
class SpotPath with _Value {
  const SpotPath({
    required this.id,
    required this.name,
    required this.line,
    this.profile,
    this.viewpointId,
  });

  final String id;
  final String name;
  final List<MapPoint> line;
  final PathProfile? profile;

  /// The viewpoint the path leads to (be#81); null when the server sends none.
  final String? viewpointId;

  @override
  List<Object?> get _props => [id, name, line, profile, viewpointId];
}

@immutable
class SpotLayout with _Value {
  const SpotLayout({
    required this.spotId,
    required this.zones,
    required this.floors,
    required this.paths,
    required this.attribution,
  });

  final String spotId;
  final List<SpotZone> zones;
  final List<SpotFloor> floors;
  final List<SpotPath> paths;
  final String attribution;

  @override
  List<Object?> get _props => [spotId, zones, floors, paths, attribution];
}

@immutable
class PublicPhoto with _Value {
  const PublicPhoto({
    required this.url,
    required this.thumbUrl,
    this.width,
    this.height,
    this.headingDeg,
  });

  final String url;
  final String thumbUrl;
  final int? width;
  final int? height;
  final int? headingDeg;

  @override
  List<Object?> get _props => [url, thumbUrl, width, height, headingDeg];
}

@immutable
class PublicViewpoint with _Value {
  const PublicViewpoint({
    required this.id,
    required this.name,
    required this.point,
    this.shortName,
    this.pinnedRank,
    this.description,
    this.elevationM,
    this.groundElevationM,
    this.floorCode,
    this.zoneId,
    this.headingDeg,
    this.bestTimes = const [],
    this.bestMonths = const [],
    this.needsTicket = false,
    this.accessNote,
    this.photos = const [],
  });

  final String id;
  final String name;
  final String? shortName;
  final int? pinnedRank;
  final String? description;
  final MapPoint point;
  final int? elevationM;
  final int? groundElevationM;
  final String? floorCode;
  final String? zoneId;
  final int? headingDeg;
  final List<BestTime> bestTimes;
  final List<int> bestMonths;
  final bool needsTicket;
  final String? accessNote;
  final List<PublicPhoto> photos;

  @override
  List<Object?> get _props => [
    id,
    name,
    shortName,
    pinnedRank,
    description,
    point,
    elevationM,
    groundElevationM,
    floorCode,
    zoneId,
    headingDeg,
    bestTimes,
    bestMonths,
    needsTicket,
    accessNote,
    photos,
  ];
}

@immutable
class SpotViewpoints with _Value {
  const SpotViewpoints({
    required this.layout,
    required this.viewpoints,
    required this.fetchedAt,
    this.borders = const [],
    this.architecture = const [],
    this.walkNeeded = false,
    this.fromDisk = false,
  });

  final SpotLayout layout;
  final List<PublicViewpoint> viewpoints;
  final DateTime fetchedAt;

  /// Every border of the spot as an open ring, the main one first (be#175);
  /// empty when it has none.
  final List<List<MapPoint>> borders;

  /// The buildings inside the borders as open rings (be#181), for maps only.
  final List<List<MapPoint>> architecture;

  /// The spot still lacks a border or a path, so a recorded walk may complete
  /// it (be#161).
  final bool walkNeeded;

  /// Whether a map has a border or a walking path to draw.
  bool get hasShape =>
      borders.any((r) => r.length >= 3) ||
      layout.paths.any((p) => p.line.length >= 2);

  /// True for the copy read from disk before the network answered.
  final bool fromDisk;

  SpotViewpoints copyWith({bool? fromDisk}) => SpotViewpoints(
    layout: layout,
    viewpoints: viewpoints,
    fetchedAt: fetchedAt,
    borders: borders,
    architecture: architecture,
    walkNeeded: walkNeeded,
    fromDisk: fromDisk ?? this.fromDisk,
  );

  @override
  List<Object?> get _props => [
    layout,
    viewpoints,
    fetchedAt,
    borders,
    architecture,
    walkNeeded,
    fromDisk,
  ];
}

@immutable
class StaffPhoto with _Value {
  const StaffPhoto({
    required this.fileId,
    required this.position,
    required this.capturedAt,
    this.headingDeg,
    this.url,
    this.thumbUrl,
    this.expiresAt,
    this.publishedAt,
  });

  final String fileId;
  final int position;
  final int? headingDeg;
  final DateTime capturedAt;

  /// Presigned link; null while the photo is still processing.
  final String? url;
  final String? thumbUrl;
  final DateTime? expiresAt;
  final DateTime? publishedAt;

  @override
  List<Object?> get _props => [
    fileId,
    position,
    headingDeg,
    capturedAt,
    url,
    thumbUrl,
    expiresAt,
    publishedAt,
  ];
}

@immutable
class StaffViewpoint with _Value {
  const StaffViewpoint({
    required this.id,
    required this.spotId,
    required this.name,
    required this.point,
    required this.status,
    required this.source,
    required this.createdBy,
    required this.capturedAt,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.shortName,
    this.pinnedRank,
    this.description,
    this.accuracyM,
    this.elevationM,
    this.groundElevationM,
    this.floorCode,
    this.zoneId,
    this.headingDeg,
    this.bestTimes = const [],
    this.bestMonths = const [],
    this.needsTicket = false,
    this.accessNote,
    this.clientId,
    this.reviewedBy,
    this.reviewedAt,
    this.rejectReason,
    this.photos = const [],
    this.reviewableByMe = true,
  });

  final String id;
  final String spotId;
  final String name;
  final String? shortName;
  final int? pinnedRank;
  final String? description;
  final MapPoint point;
  final double? accuracyM;
  final int? elevationM;
  final int? groundElevationM;
  final String? floorCode;
  final String? zoneId;
  final int? headingDeg;
  final List<BestTime> bestTimes;
  final List<int> bestMonths;
  final bool needsTicket;
  final String? accessNote;
  final ViewpointStatus status;

  /// `app` or `staff_web`.
  final String source;
  final String? clientId;
  final String createdBy;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? rejectReason;
  final DateTime capturedAt;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<StaffPhoto> photos;

  /// Whether the caller may review it (be#83 S8); true when the server does
  /// not say.
  final bool reviewableByMe;

  /// Every photo has its presigned link, so the row can be shown in full.
  bool get photosReady => photos.every((p) => p.url != null);

  @override
  List<Object?> get _props => [
    id,
    spotId,
    name,
    shortName,
    pinnedRank,
    description,
    point,
    accuracyM,
    elevationM,
    groundElevationM,
    floorCode,
    zoneId,
    headingDeg,
    bestTimes,
    bestMonths,
    needsTicket,
    accessNote,
    status,
    source,
    clientId,
    createdBy,
    reviewedBy,
    reviewedAt,
    rejectReason,
    capturedAt,
    version,
    createdAt,
    updatedAt,
    photos,
    reviewableByMe,
  ];
}

/// `GET /v1/me/staff-role` (be#82): readable by anyone signed in.
@immutable
class MyStaffRole with _Value {
  const MyStaffRole({
    required this.role,
    required this.mfaEnrolled,
    required this.stepUpRequired,
  });

  final String? role;
  final bool mfaEnrolled;
  final bool stepUpRequired;

  /// `creator` and `admin` open the collector; any other role is not one.
  CollectorRole? get collectorRole => switch (role) {
    'creator' => CollectorRole.creator,
    'admin' => CollectorRole.admin,
    _ => null,
  };

  @override
  List<Object?> get _props => [role, mfaEnrolled, stepUpRequired];
}

@immutable
class StaffSpotHit with _Value {
  const StaffSpotHit({
    required this.id,
    required this.name,
    required this.city,
    required this.areaCode,
    required this.point,
    required this.radiusM,
    this.distanceM,
  });

  final String id;
  final String name;
  final String city;
  final String areaCode;
  final MapPoint point;
  final int radiusM;
  final double? distanceM;

  @override
  List<Object?> get _props => [
    id,
    name,
    city,
    areaCode,
    point,
    radiusM,
    distanceM,
  ];
}

@immutable
class StaffMember with _Value {
  const StaffMember({
    required this.uid,
    required this.name,
    required this.role,
  });

  final String uid;
  final String name;
  final String role;

  @override
  List<Object?> get _props => [uid, name, role];
}

@immutable
class ViewpointPage<T> with _Value {
  const ViewpointPage({required this.items, this.next});

  final List<T> items;
  final String? next;

  @override
  List<Object?> get _props => [items, next];
}

/// A photo of a draft, by the id of its uploaded file.
@immutable
class PhotoRef with _Value {
  const PhotoRef({
    required this.fileId,
    required this.capturedAt,
    this.headingDeg,
  });

  final String fileId;
  final int? headingDeg;
  final DateTime capturedAt;

  @override
  List<Object?> get _props => [fileId, headingDeg, capturedAt];
}

/// What the collector fills in. Never carries elevation: the server looks it
/// up.
@immutable
class ViewpointFields with _Value {
  const ViewpointFields({
    required this.name,
    required this.point,
    required this.capturedAt,
    this.description,
    this.accuracyM,
    this.floorCode,
    this.zoneId,
    this.headingDeg,
    this.bestTimes = const [],
    this.bestMonths = const [],
    this.needsTicket = false,
    this.accessNote,
  });

  factory ViewpointFields.fromJson(Map<String, Object?> json) {
    final point = json['point'];
    if (point is! Map) throw const FormatException('point');
    return ViewpointFields(
      name: json['name']! as String,
      description: json['description'] as String?,
      point: MapPoint(
        lat: (point['lat']! as num).toDouble(),
        lng: (point['lng']! as num).toDouble(),
      ),
      accuracyM: (json['accuracyM'] as num?)?.round(),
      floorCode: json['floorCode'] as String?,
      zoneId: json['zoneId'] as String?,
      headingDeg: (json['headingDeg'] as num?)?.round(),
      bestTimes: [
        for (final c in (json['bestTimes'] as List? ?? const []))
          BestTime.tryParse(c) ?? (throw FormatException('bestTime $c')),
      ],
      bestMonths: [
        for (final m in (json['bestMonths'] as List? ?? const []))
          (m as num).toInt(),
      ],
      needsTicket: json['needsTicket'] as bool? ?? false,
      accessNote: json['accessNote'] as String?,
      capturedAt: DateTime.parse(json['capturedAt']! as String).toUtc(),
    );
  }

  final String name;
  final String? description;
  final MapPoint point;
  final int? accuracyM;
  final String? floorCode;
  final String? zoneId;
  final int? headingDeg;
  final List<BestTime> bestTimes;
  final List<int> bestMonths;
  final bool needsTicket;
  final String? accessNote;
  final DateTime capturedAt;

  /// The wire form: null optionals are left out (an absent key keeps the
  /// stored value on a PATCH), no elevation keys.
  Map<String, Object?> toJson() => {
    'name': name,
    if (description != null) 'description': description,
    'point': {'lat': point.lat, 'lng': point.lng},
    if (accuracyM != null) 'accuracyM': accuracyM,
    if (floorCode != null) 'floorCode': floorCode,
    if (zoneId != null) 'zoneId': zoneId,
    if (headingDeg != null) 'headingDeg': headingDeg,
    'bestTimes': [for (final t in bestTimes) t.code],
    'bestMonths': bestMonths,
    'needsTicket': needsTicket,
    if (accessNote != null) 'accessNote': accessNote,
    'capturedAt': capturedAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get _props => [
    name,
    description,
    point,
    accuracyM,
    floorCode,
    zoneId,
    headingDeg,
    bestTimes,
    bestMonths,
    needsTicket,
    accessNote,
    capturedAt,
  ];
}

/// A presigned POST to the file store (`POST /v1/files`).
@immutable
class FileTicket with _Value {
  const FileTicket({
    required this.fileId,
    required this.url,
    required this.fields,
  });

  final String fileId;
  final Uri url;
  final Map<String, String> fields;

  @override
  List<Object?> get _props => [
    fileId,
    url,
    fields.entries.map((e) => '${e.key}=${e.value}').toList(),
  ];
}

enum FileState {
  pending,
  processing,
  ready,
  failed;

  static FileState? tryParse(Object? code) {
    for (final s in values) {
      if (s.name == code) return s;
    }
    return null;
  }
}
