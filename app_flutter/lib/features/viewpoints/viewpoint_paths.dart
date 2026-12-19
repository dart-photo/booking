// lib/features/viewpoints/viewpoint_paths.dart
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// D15: the first path that names [v] as its target, in the order the server
/// sends them (the wire has no position field, so that order is all there
/// is); null when none does, also when the server sends no `viewpointId`.
SpotPath? pathTo(PublicViewpoint v, List<SpotPath> paths) {
  for (final p in paths) {
    if (p.viewpointId == v.id) return p;
  }
  return null;
}

/// D15: 4 km/h plus one minute per 10 m climbed, rounded.
int walkMinutes(PathProfile p) =>
    (p.lengthM / (4000 / 60) + p.ascentM / 10).round();

/// The device's maps app at [p] (same form as S29.02 "Chỉ đường").
Uri deviceMapsUri(MapPoint p) => Uri.parse(
  'https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lng}',
);

/// The text before " → " (the start of the walk), else the whole name.
String pathStartName(SpotPath p) {
  final i = p.name.indexOf(' → ');
  return i < 0 ? p.name : p.name.substring(0, i);
}
