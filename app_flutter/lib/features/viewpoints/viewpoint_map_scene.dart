// lib/features/viewpoints/viewpoint_map_scene.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/nav/live_map_controller.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// Order of the S29.07 list (D13: pins are ignored by all three).
enum VpSort { highest, nearMe, bestNow }

/// What the customer narrowed the map to: one zone (outdoor spots) or one
/// floor (floored spots; [allFloors] shows every floor, a null [floorCode]
/// means the default floor).
@immutable
class MapFilter {
  const MapFilter({this.zoneId, this.floorCode, this.allFloors = false});

  final String? zoneId;
  final String? floorCode;
  final bool allFloors;

  @override
  bool operator ==(Object other) =>
      other is MapFilter &&
      other.zoneId == zoneId &&
      other.floorCode == floorCode &&
      other.allFloors == allFloors;

  @override
  int get hashCode => Object.hash(zoneId, floorCode, allFloors);
}

/// The floor with the most viewpoints, ties to the higher one; null on a spot
/// without floors.
String? defaultFloor(SpotViewpoints s) {
  String? best;
  var bestCount = -1;
  var bestHeight = double.negativeInfinity;
  for (final f in s.layout.floors) {
    final n = s.viewpoints.where((v) => v.floorCode == f.code).length;
    if (n > bestCount || (n == bestCount && f.heightM > bestHeight)) {
      best = f.code;
      bestCount = n;
      bestHeight = f.heightM;
    }
  }
  return best;
}

/// The floor [f] selects on [s]; null when there are no floors or all show.
SpotFloor? selectedFloor(SpotViewpoints s, MapFilter f) {
  if (s.layout.floors.isEmpty || f.allFloors) return null;
  final code = f.floorCode ?? defaultFloor(s);
  for (final fl in s.layout.floors) {
    if (fl.code == code) return fl;
  }
  return null;
}

SpotFloor? _floorOf(SpotViewpoints s, PublicViewpoint v) {
  for (final fl in s.layout.floors) {
    if (fl.code == v.floorCode) return fl;
  }
  return null;
}

/// The viewpoints the list sheet shows: the zone's, or the selected floor's
/// own (outdoor viewpoints of a floored spot only appear under "Tất cả").
List<PublicViewpoint> listedViewpoints(SpotViewpoints s, MapFilter f) {
  final floor = selectedFloor(s, f);
  return [
    for (final v in s.viewpoints)
      if ((f.zoneId == null || v.zoneId == f.zoneId) &&
          (floor == null || v.floorCode == floor.code))
        v,
  ];
}

/// The scene of the customer map (S29.07): the spot's borders and walking
/// paths in [shapeColor], zone areas outdoors, a pin per viewpoint, the
/// selected floor's pins in full and the others dimmed. [showPaths] false
/// leaves the paths out.
MapScene buildCustomerScene(
  SpotViewpoints s,
  MapFilter f, {
  required bool tilted,
  required Color shapeColor,
  bool showPaths = true,
}) {
  final floors = s.layout.floors;
  final floor = selectedFloor(s, f);
  final pins = <ScenePin>[];
  for (final v in s.viewpoints) {
    if (f.zoneId != null && v.zoneId != f.zoneId) continue;
    final own = _floorOf(s, v);
    final dimmed = floor != null && own != null && own.code != floor.code;
    pins.add(
      ScenePin(
        id: v.id,
        at: v.point,
        label: pinLabel(v, floor: own, selectedFloor: !dimmed),
        color: zoneColor(s, v.zoneId),
        style: dimmed ? PinStyle.dimmed : PinStyle.normal,
        extrudeM: tilted ? own?.heightM : null,
      ),
    );
  }
  return MapScene(
    // Drawn in order: the borders lie under the zones. A floored spot keeps
    // its borders and hides the zones.
    areas: [
      ...borderAreas(s.layout.spotId, s.borders, shapeColor),
      if (floors.isEmpty)
        for (final z in s.layout.zones)
          SceneArea(id: z.id, name: z.name, color: z.color, ring: z.area),
    ],
    lines: showPaths ? pathLines(s.layout.paths, shapeColor) : const [],
    blocks: architectureBlocks(
      s.layout.spotId,
      s.architecture,
      AppColors.brick,
    ),
    pins: pins,
    clusterPins: true,
    hillshade: true,
    tilted: tilted,
  );
}

/// The radius circle of a [spot] nobody has drawn yet (S29.07-bare), in place
/// of borders, paths and viewpoints.
MapScene buildBareScene(
  Spot spot, {
  required bool tilted,
  required Color shapeColor,
}) {
  final center = MapPoint(lat: spot.lat, lng: spot.lng);
  final radiusM = spot.radiusM.toDouble();
  final ring = circleRing(center, radiusM);
  return MapScene(
    circles: [SceneCircle(center: center, radiusM: radiusM, color: shapeColor)],
    lines: [
      SceneLine(
        id: 'radius:${spot.id}',
        points: [...ring, ring.first],
        color: shapeColor,
        dashed: true,
      ),
    ],
    pins: [
      ScenePin(id: 'spot', at: center, label: spot.name, color: shapeColor),
    ],
    tilted: tilted,
  );
}

/// [base] while the user is guided to [target]: only that pin, and the way
/// there instead of the walking paths. [guide] null draws no way (no position
/// yet, an approximate one, or arrived).
MapScene buildNavScene(
  MapScene base,
  SpotViewpoints s,
  NavTarget target,
  NavGuide? guide, {
  required Color shapeColor,
}) => MapScene(
  areas: base.areas,
  blocks: base.blocks,
  circles: base.circles,
  lines: [
    // The radius circle of a bare spot is its shape, not a path.
    for (final line in base.lines)
      if (line.id.startsWith('radius:')) line,
    if (guide != null) ...[
      if (guide.ahead.length >= 2)
        SceneLine(id: 'nav:ahead', points: guide.ahead, color: shapeColor),
      SceneLine(
        id: 'nav:approach',
        points: guide.approach,
        color: shapeColor,
        dashed: true,
      ),
    ],
  ],
  pins: [
    switch (target) {
      ViewpointNavTarget(:final viewpoint) => ScenePin(
        id: viewpoint.id,
        at: viewpoint.point,
        label: pinLabel(viewpoint, floor: _floorOf(s, viewpoint)),
        color: zoneColor(s, viewpoint.zoneId),
      ),
      SpotNavTarget() => ScenePin(
        id: 'spot',
        at: target.at,
        label: target.name,
        color: shapeColor,
      ),
    },
  ],
  clusterPins: base.clusterPins,
  hillshade: base.hillshade,
  tilted: base.tilted,
);

/// [base] with the user on it: a dot turned to where the phone points, or the
/// area they are somewhere in while the position is only approximate.
MapScene withMe(MapScene base, LiveMapState live) {
  final me = live.me;
  if (!live.live || me == null) return base;
  return MapScene(
    areas: base.areas,
    lines: base.lines,
    blocks: base.blocks,
    circles: [
      ...base.circles,
      if (live.coarse)
        SceneCircle(
          center: me,
          radiusM: live.fix!.accuracyM,
          color: AppColors.mapSelf,
        ),
    ],
    pins: [
      ...base.pins,
      ScenePin(
        id: 'me',
        at: me,
        label: '',
        color: AppColors.mapSelf,
        style: PinStyle.gps,
        headingDeg: live.headingDeg,
      ),
    ],
    clusterPins: base.clusterPins,
    hillshade: base.hillshade,
    tilted: base.tilted,
  );
}

/// D13: "Cao nhất" ignores pins; "Gần tôi" by distance from [me] (falls back
/// to "Cao nhất" without a position); "Đẹp lúc này" the matching ones first.
List<PublicViewpoint> sortViewpoints(
  List<PublicViewpoint> vps,
  VpSort sort, {
  MapPoint? me,
  required DateTime nowUtc,
  required List<SpotFloor> floors,
}) {
  final highest = orderViewpoints(vps, floors, pinnedFirst: false);
  switch (sort) {
    case VpSort.highest:
      return highest;
    case VpSort.nearMe:
      if (me == null) return highest;
      return [...vps]..sort((a, b) {
        final c = distanceM(me, a.point).compareTo(distanceM(me, b.point));
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    case VpSort.bestNow:
      return [
        ...highest.where((v) => bestNow(v.bestTimes, nowUtc)),
        ...highest.where((v) => !bestNow(v.bestTimes, nowUtc)),
      ];
  }
}

/// Lowest and highest elevation of [vps]; null when none has one.
({int min, int max})? elevationRange(List<PublicViewpoint> vps) {
  int? lo, hi;
  for (final v in vps) {
    final e = v.elevationM;
    if (e == null) continue;
    lo = lo == null || e < lo ? e : lo;
    hi = hi == null || e > hi ? e : hi;
  }
  return lo == null ? null : (min: lo, max: hi!);
}
