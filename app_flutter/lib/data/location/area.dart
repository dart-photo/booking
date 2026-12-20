import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/config/app_config.dart';

/// A district or city the user can pick when location is off (S02.05).
class AreaOption {
  const AreaOption({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;

  /// Centre of the district; a public constant, not the user's position.
  final double lat;
  final double lng;

  String get geohash5 => encodeGeohash(lat, lng, precision: 5);

  SavedArea toSaved() => SavedArea(id: id, name: name, geohash5: geohash5);

  @override
  bool operator ==(Object other) =>
      other is AreaOption &&
      other.id == id &&
      other.name == name &&
      other.lat == lat &&
      other.lng == lng;

  @override
  int get hashCode => Object.hash(id, name, lat, lng);
}

/// What is remembered on the device: the area's name and its geohash cell.
class SavedArea {
  const SavedArea({
    required this.id,
    required this.name,
    required this.geohash5,
  });

  final String id;
  final String name;
  final String geohash5;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'geohash5': geohash5,
  };

  factory SavedArea.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final hash = json['geohash5'];
    if (id is! String || name is! String || hash is! String) {
      throw const FormatException('saved area is incomplete');
    }
    if (hash.length != 5) {
      throw const FormatException('geohash5 must have 5 characters');
    }
    try {
      decodeGeohash(hash);
    } on ArgumentError {
      throw const FormatException('geohash5 is not a geohash');
    }
    return SavedArea(id: id, name: name, geohash5: hash);
  }

  /// Centre of the cell, used as the origin for distances.
  ({double lat, double lng}) get center => decodeGeohash(geohash5);

  @override
  bool operator ==(Object other) =>
      other is SavedArea &&
      other.id == id &&
      other.name == name &&
      other.geohash5 == geohash5;

  @override
  int get hashCode => Object.hash(id, name, geohash5);
}

abstract class AreaRepository {
  Future<List<AreaOption>> list();
}

class BuiltInAreaRepository implements AreaRepository {
  const BuiltInAreaRepository();

  @override
  Future<List<AreaOption>> list() async => builtInAreas;
}

final _builtInAreas = ConfigDerived<List<AreaOption>>(
  (c) => List.unmodifiable(
    c.areas.map(
      (a) => AreaOption(id: a.code, name: a.name, lat: a.lat, lng: a.lng),
    ),
  ),
);

/// The area catalogue of the API config (`GET /v1/config` `areas`, be#65): the
/// 12 built-in districts until booking-be#66 registers its catalogue. May be
/// empty; area pickers then show their empty state.
List<AreaOption> get builtInAreas => _builtInAreas.value;
