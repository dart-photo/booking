// test/support/nav_world.dart
//
// Places around Bà Nà Hills in metres, for the S29.07 guiding tests.
import 'dart:math' as math;

import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot.dart';

const navCenter = MapPoint(lat: 15.9979, lng: 107.9877);

/// [east] and [north] metres from [navCenter].
MapPoint navPoint({double east = 0, double north = 0}) => MapPoint(
  lat: navCenter.lat + north / GeoBounds.metersPerDegree,
  lng:
      navCenter.lng +
      east /
          GeoBounds.metersPerDegree /
          math.cos(navCenter.lat * math.pi / 180),
);

LocationFix navFix(MapPoint at, {double accuracyM = 5}) =>
    LocationFix(lat: at.lat, lng: at.lng, accuracyM: accuracyM);

Spot navSpot({
  String id = 's1',
  String name = 'Bà Nà Hills',
  int radiusM = 1000,
}) => Spot(
  id: id,
  name: name,
  city: 'Đà Nẵng',
  areaCode: 'dn',
  lat: navCenter.lat,
  lng: navCenter.lng,
  radiusM: radiusM,
  cover: null,
  pinned: false,
  hidden: false,
  archived: false,
  description: 'Mô tả.',
  tips: const [],
  seasonMonths: const [],
  stats: const SpotStats(
    posts14d: 0,
    events: 0,
    bookings14d: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
  ),
);
