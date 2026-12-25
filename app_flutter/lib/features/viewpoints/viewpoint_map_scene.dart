// lib/features/viewpoints/viewpoint_map_scene.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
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
