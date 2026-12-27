// lib/data/viewpoints/viewpoint_wire.dart
import 'dart:ui' show Color;

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot_shape.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// Paths of the viewpoint API (booking-be #77, #81, #82, #83).
abstract final class ViewpointPaths {
  static String spotViewpoints(String spotId) =>
      '/v1/spots/${Uri.encodeComponent(spotId)}/viewpoints';
  static const staffMembers = '/v1/staff/members';
  static const staffSpotSearch = '/v1/staff/spots/search';
  static String staffLayout(String spotId) =>
      '/v1/staff/spots/${Uri.encodeComponent(spotId)}/layout';
  static String staffSpotViewpoints(String spotId) =>
      '/v1/staff/spots/${Uri.encodeComponent(spotId)}/viewpoints';
  static const staffViewpoints = '/v1/staff/viewpoints';
  static String staffViewpoint(String id) =>
      '/v1/staff/viewpoints/${Uri.encodeComponent(id)}';
  static String staffSubmit(String id) => '${staffViewpoint(id)}/submit';
  static String staffReview(String id) => '${staffViewpoint(id)}/review';
  static const staffElevation = '/v1/staff/elevation';
}

/// The new operations, appended to `apiOperations` in wire.dart (the drift
/// test checks each against the contract). `GET /v1/me/staff-role` is listed
/// there, next to `PUT /v1/me`.
const viewpointOperations = <(String, String)>[
  ('GET', '/v1/spots/{spotId}/viewpoints'),
  ('GET', '/v1/staff/members'),
  ('GET', '/v1/staff/spots/search'),
  ('GET', '/v1/staff/spots/{spotId}/layout'),
  ('GET', '/v1/staff/spots/{spotId}/viewpoints'),
  ('POST', '/v1/staff/spots/{spotId}/viewpoints'),
  ('GET', '/v1/staff/viewpoints'),
  ('PATCH', '/v1/staff/viewpoints/{viewpointId}'),
  ('POST', '/v1/staff/viewpoints/{viewpointId}/submit'),
  ('POST', '/v1/staff/viewpoints/{viewpointId}/review'),
  ('GET', '/v1/staff/elevation'),
];

// ── parsing: required fields are strict (a missing or mistyped one is
// `ApiException(200, 'malformed')`); optional ones may be absent or null.

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

class _J {
  _J(Object? json) : m = _map(json);
  final Map<String, dynamic> m;

  String str(String k) => m[k] is String ? m[k] as String : _malformed();
  String? optStr(String k) => m[k] == null ? null : str(k);

  num number(String k) => m[k] is num ? m[k] as num : _malformed();
  double dbl(String k) => number(k).toDouble();
  double? optDbl(String k) => m[k] == null ? null : dbl(k);
  int integer(String k) => number(k).round();
  int? optInt(String k) => m[k] == null ? null : integer(k);

  /// A compass heading in 0..359 (359.9 rounds to 0, never 360).
  int? optHeading(String k) => m[k] == null ? null : integer(k) % 360;

  bool boolean(String k) => m[k] is bool ? m[k] as bool : _malformed();

  DateTime time(String k) => _instant(m[k]);
  DateTime? optTime(String k) => m[k] == null ? null : time(k);

  List<Object?> list(String k) => m[k] is List ? m[k] as List : _malformed();
  List<Object?> optList(String k) => m[k] == null ? const [] : list(k);

  MapPoint point(String k) => _point(m[k]);
}

DateTime _instant(Object? v) {
  if (v is! String || !v.endsWith('Z')) _malformed();
  return DateTime.tryParse(v)?.toUtc() ?? _malformed();
}

MapPoint _point(Object? v) {
  final j = _J(v);
  return MapPoint(lat: j.dbl('lat'), lng: j.dbl('lng'));
}

Color _color(String hex) {
  final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(hex);
  if (m == null) _malformed();
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

List<BestTime> _bestTimes(_J j) => [
  for (final c in j.optList('bestTimes')) BestTime.tryParse(c) ?? _malformed(),
];

List<int> _bestMonths(_J j) => [
  for (final v in j.optList('bestMonths')) v is num ? v.round() : _malformed(),
];

SpotZone _zone(Object? json) {
  final j = _J(json);
  return SpotZone(
    id: j.str('id'),
    name: j.str('name'),
    color: _color(j.str('color')),
    area: [for (final p in j.list('area')) _point(p)],
  );
}

SpotFloor _floor(Object? json) {
  final j = _J(json);
  return SpotFloor(
    code: j.str('code'),
    name: j.str('name'),
    heightM: j.dbl('heightM'),
  );
}

PathProfile? _profile(Object? json) {
  if (json == null) return null;
  final j = _J(json);
  final stats = _J(j.m['stats']);
  return PathProfile(
    samples: [
      for (final s in j.list('samples'))
        () {
          final sj = _J(s);
          return ProfileSample(
            distanceM: sj.dbl('distanceM'),
            at: MapPoint(lat: sj.dbl('lat'), lng: sj.dbl('lng')),
            elevationM: sj.optDbl('elevationM'),
          );
        }(),
    ],
    lengthM: stats.dbl('lengthM'),
    ascentM: stats.dbl('ascentM'),
    descentM: stats.dbl('descentM'),
    minM: stats.optDbl('minM'),
    maxM: stats.optDbl('maxM'),
  );
}

SpotPath _path(Object? json) {
  final j = _J(json);
  return SpotPath(
    id: j.str('id'),
    name: j.str('name'),
    line: [for (final p in j.list('line')) _point(p)],
    profile: _profile(j.m['profile']),
    viewpointId: j.optStr('viewpointId'),
  );
}

SpotLayout _layout(_J j) => SpotLayout(
  spotId: j.str('spotId'),
  zones: [for (final z in j.list('zones')) _zone(z)],
  floors: [for (final f in j.list('floors')) _floor(f)],
  paths: [for (final p in j.list('paths')) _path(p)],
  attribution: j.str('attribution'),
);

SpotLayout layoutFromJson(Object? json) => _layout(_J(json));

PublicPhoto _publicPhoto(Object? json) {
  final j = _J(json);
  final url = j.str('url');
  return PublicPhoto(
    url: url,
    thumbUrl: j.optStr('thumbUrl') ?? url,
    width: j.optInt('width'),
    height: j.optInt('height'),
    headingDeg: j.optHeading('headingDeg'),
  );
}

PublicViewpoint _publicViewpoint(Object? json) {
  final j = _J(json);
  return PublicViewpoint(
    id: j.str('id'),
    name: j.str('name'),
    shortName: j.optStr('shortName'),
    pinnedRank: j.optInt('pinnedRank'),
    description: j.optStr('description'),
    point: j.point('point'),
    elevationM: j.optInt('elevationM'),
    groundElevationM: j.optInt('groundElevationM'),
    floorCode: j.optStr('floorCode'),
    zoneId: j.optStr('zoneId'),
    headingDeg: j.optHeading('headingDeg'),
    bestTimes: _bestTimes(j),
    bestMonths: _bestMonths(j),
    needsTicket: j.boolean('needsTicket'),
    accessNote: j.optStr('accessNote'),
    photos: [for (final p in j.list('photos')) _publicPhoto(p)],
  );
}

List<MapPoint> _ring(Object? json) =>
    json is List ? [for (final p in json) _point(p)] : _malformed();

/// One item of a shape tile (be#175).
SpotShape spotShapeFromJson(Object? json) {
  final j = _J(json);
  return SpotShape(
    spotId: j.str('spotId'),
    name: j.str('name'),
    point: j.point('point'),
    borders: [for (final r in j.list('borders')) _ring(r)],
    paths: [for (final p in j.list('walkingPaths')) _path(p)],
  );
}

SpotViewpoints spotViewpointsFromJson(Object? json, DateTime now) {
  final j = _J(json);
  return SpotViewpoints(
    layout: _layout(j),
    viewpoints: [for (final v in j.list('viewpoints')) _publicViewpoint(v)],
    fetchedAt: now.toUtc(),
    // Absent in a disk copy written before be#175.
    borders: [for (final r in j.optList('borders')) _ring(r)],
    // Absent from an API older than be#181.
    architecture: [for (final r in j.optList('architectureBorders')) _ring(r)],
    // Absent from a disk copy written before be#161.
    walkNeeded: j.m['walkNeeded'] != null && j.boolean('walkNeeded'),
  );
}

StaffPhoto _staffPhoto(Object? json) {
  final j = _J(json);
  return StaffPhoto(
    fileId: j.str('fileId'),
    position: j.integer('position'),
    headingDeg: j.optHeading('headingDeg'),
    capturedAt: j.time('capturedAt'),
    url: j.optStr('url'),
    thumbUrl: j.optStr('thumbUrl'),
    expiresAt: j.optTime('expiresAt'),
    publishedAt: j.optTime('publishedAt'),
  );
}

StaffViewpoint staffViewpointFromJson(Object? json) {
  final j = _J(json);
  final reviewable = j.m['reviewableByMe'];
  if (reviewable != null && reviewable is! bool) _malformed();
  final ViewpointStatus status;
  try {
    status = ViewpointStatus.parse(j.m['status']);
  } on FormatException {
    _malformed();
  }
  return StaffViewpoint(
    id: j.str('id'),
    spotId: j.str('spotId'),
    name: j.str('name'),
    shortName: j.optStr('shortName'),
    pinnedRank: j.optInt('pinnedRank'),
    description: j.optStr('description'),
    point: j.point('point'),
    accuracyM: j.optDbl('accuracyM'),
    elevationM: j.optInt('elevationM'),
    groundElevationM: j.optInt('groundElevationM'),
    floorCode: j.optStr('floorCode'),
    zoneId: j.optStr('zoneId'),
    headingDeg: j.optHeading('headingDeg'),
    bestTimes: _bestTimes(j),
    bestMonths: _bestMonths(j),
    needsTicket: j.boolean('needsTicket'),
    accessNote: j.optStr('accessNote'),
    status: status,
    source: j.str('source'),
    clientId: j.optStr('clientId'),
    createdBy: j.str('createdBy'),
    reviewedBy: j.optStr('reviewedBy'),
    reviewedAt: j.optTime('reviewedAt'),
    rejectReason: j.optStr('rejectReason'),
    capturedAt: j.time('capturedAt'),
    version: j.integer('version'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
    photos: [for (final p in j.list('photos')) _staffPhoto(p)],
    reviewableByMe: reviewable as bool? ?? true,
  );
}

ViewpointPage<StaffViewpoint> staffPageFromJson(Object? json) {
  final j = _J(json);
  return ViewpointPage(
    items: [for (final v in j.list('items')) staffViewpointFromJson(v)],
    next: j.optStr('next'),
  );
}

List<StaffSpotHit> spotHitsFromJson(Object? json) {
  final j = _J(json);
  return [
    for (final raw in j.list('items'))
      () {
        final h = _J(raw);
        return StaffSpotHit(
          id: h.str('id'),
          name: h.str('name'),
          city: h.str('city'),
          areaCode: h.str('areaCode'),
          point: h.point('point'),
          radiusM: h.integer('radiusM'),
          distanceM: h.optDbl('distanceM'),
        );
      }(),
  ];
}

List<double?> elevationsFromJson(Object? json) => [
  for (final raw in _J(json).list('items')) _J(raw).optDbl('elevationM'),
];

MyStaffRole myStaffRoleFromJson(Object? json) {
  final j = _J(json);
  return MyStaffRole(
    role: j.optStr('role'),
    mfaEnrolled: j.boolean('mfaEnrolled'),
    stepUpRequired: j.boolean('stepUpRequired'),
  );
}

List<StaffMember> staffMembersFromJson(Object? json) => [
  for (final raw in _J(json).list('items'))
    () {
      final m = _J(raw);
      return StaffMember(
        uid: m.str('uid'),
        name: m.str('name'),
        role: m.str('role'),
      );
    }(),
];

FileTicket fileTicketFromJson(Object? json) {
  final j = _J(json);
  final upload = _J(j.m['upload']);
  final url = Uri.tryParse(upload.str('url'));
  if (url == null || !url.hasScheme) _malformed();
  final fields = upload.m['fields'];
  if (fields is! Map) _malformed();
  return FileTicket(
    fileId: j.str('fileId'),
    url: url,
    fields: {
      for (final e in fields.entries)
        e.key.toString(): e.value is String ? e.value as String : _malformed(),
    },
  );
}

FileState fileStateFromJson(Object? json) =>
    FileState.tryParse(_J(json).str('status')) ?? _malformed();

// ── bodies

List<Map<String, Object?>> _photos(List<PhotoRef> photos) => [
  for (final p in photos)
    {
      'fileId': p.fileId,
      if (p.headingDeg != null) 'headingDeg': p.headingDeg,
      'capturedAt': p.capturedAt.toUtc().toIso8601String(),
    },
];

Map<String, Object?> createViewpointBody(
  ViewpointFields f,
  List<PhotoRef> photos, {
  required String clientId,
}) => {
  'clientId': clientId,
  'source': 'app',
  ...f.toJson(),
  'photos': _photos(photos),
};

/// The PATCH body. On a PATCH an absent key keeps the stored value and an
/// explicit null clears it, so every nullable field is written, as null when
/// the form left it empty. Never writes `pinnedRank` or `shortName`: the app
/// has no UI for them, an absent key keeps the stored value, and a
/// `pinnedRank` from a creator is 403 (be#81 R81.6).
Map<String, Object?> updateViewpointBody(
  ViewpointFields f,
  List<PhotoRef> photos, {
  required int version,
}) => {
  'version': version,
  'description': null,
  'accuracyM': null,
  'floorCode': null,
  'zoneId': null,
  'headingDeg': null,
  'accessNote': null,
  ...f.toJson(),
  'photos': _photos(photos),
};

Map<String, Object?> reviewBody(bool approve, String? reason) => {
  'decision': approve ? 'approve' : 'reject',
  if (!approve && reason != null) 'reason': reason,
};
