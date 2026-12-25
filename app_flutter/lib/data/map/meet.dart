// lib/data/map/meet.dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';

/// The last stretch on foot, where two people look for each other. The way
/// there is Google Maps' job ("Chỉ đường"); this only knows who is where.

/// From here on the meeting map replaces directions.
const double kMeetNearM = 300;

/// A position older than this is no longer where the person is.
const kMeetStale = Duration(seconds: 30);

/// A position older than this is not shown at all. The server stops giving it
/// out then, but nothing tells the app to read again, so it drops its own copy.
const kMeetExpires = Duration(minutes: 2);

/// A fix less certain than this is no position to meet by: it is what a phone
/// gives while only approximate location is allowed.
const double kMeetUsableM = 500;

/// "Together" follows the GPS error of both, within these limits.
const double _togetherMinM = 15;
const double _togetherMaxM = 40;

/// Less than this up or down is the same level.
const double _sameLevelM = 2;

/// The meeting map never looks closer than this around its middle.
const double _frameM = 40;

/// How a person is drawn on the meeting map, as they chose it. The names are
/// the API's.
enum MeetAvatar {
  photo,
  walk,
  motorbike,
  car;

  /// A figure this version does not know shows as the photo or initial.
  static MeetAvatar of(Object? name) =>
      values.asNameMap()[name] ?? MeetAvatar.photo;
}

/// One side of the meeting. [heightM] is the level the person chose (a floor's
/// height above the ground), never GPS altitude; null when unknown.
@immutable
class MeetPerson {
  const MeetPerson({
    required this.at,
    required this.accuracyM,
    required this.seenAt,
    this.heightM,
    this.avatar = MeetAvatar.photo,
    this.avatarUrl,
  });

  final MapPoint at;
  final double accuracyM;
  final DateTime seenAt;
  final double? heightM;
  final MeetAvatar avatar;

  /// Their profile photo; only the server's answer carries it.
  final String? avatarUrl;

  MeetPerson drawnAs(MeetAvatar avatar) => MeetPerson(
    at: at,
    accuracyM: accuracyM,
    seenAt: seenAt,
    heightM: heightM,
    avatar: avatar,
    avatarUrl: avatarUrl,
  );
}

enum MeetRange { far, near, together }

/// [climbM] is how far up (or down, negative) the other person is: 0 on the
/// same level, null when either level is unknown.
typedef MeetStatus = ({
  double distanceM,
  MeetRange range,
  bool stale,
  double? climbM,
});

MeetStatus meetStatus(MeetPerson me, MeetPerson other, DateTime now) {
  final distance = distanceM(me.at, other.at);
  final stale = [me, other].any((p) => now.difference(p.seenAt) > kMeetStale);
  final (mine, theirs) = (me.heightM, other.heightM);
  var climb = mine == null || theirs == null ? null : theirs - mine;
  if (climb != null && climb.abs() < _sameLevelM) climb = 0;
  final reach = math.min(
    math.max(me.accuracyM + other.accuracyM, _togetherMinM),
    _togetherMaxM,
  );
  return (
    distanceM: distance,
    range: distance > kMeetNearM
        ? MeetRange.far
        : distance <= reach && !stale && (climb ?? 0) == 0
        ? MeetRange.together
        : MeetRange.near,
    stale: stale,
    climbM: climb,
  );
}

/// The tilted map of the meeting: both people inside their GPS error, among
/// the spot's [blocks], [areas] and walking [lines]. A person not on the map yet
/// is null; [meetPoint] marks where they agreed to meet.
MapScene buildMeetScene({
  required MeetPerson? me,
  required MeetPerson? other,
  required String meLabel,
  required String otherLabel,
  required Color meColor,
  required Color otherColor,
  PinFace? meFace,
  PinFace? otherFace,
  ScenePin? meetPoint,
  List<SceneBlock> blocks = const [],
  List<SceneArea> areas = const [],
  List<SceneLine> lines = const [],
  bool tilted = true,
}) {
  final people = [
    if (me != null) ('me', me, meLabel, meColor, meFace),
    if (other != null) ('other', other, otherLabel, otherColor, otherFace),
  ];
  return MapScene(
    blocks: blocks,
    areas: areas,
    lines: lines,
    circles: [
      for (final (_, p, _, color, _) in people)
        SceneCircle(center: p.at, radiusM: p.accuracyM, color: color),
    ],
    // The first label wins where two meet: people before the place.
    pins: [
      for (final (id, p, label, color, face) in people)
        ScenePin(id: id, at: p.at, label: label, color: color, face: face),
      ?meetPoint,
    ],
    hillshade: false,
    tilted: tilted,
  );
}

/// What the meeting map frames: both people, opened up when they are close.
GeoBounds meetFrame(MapPoint me, MapPoint other) {
  final both = GeoBounds.of([me, other]);
  final around = GeoBounds.around(both.center, _frameM);
  return GeoBounds(
    west: math.min(both.west, around.west),
    south: math.min(both.south, around.south),
    east: math.max(both.east, around.east),
    north: math.max(both.north, around.north),
  );
}
