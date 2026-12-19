// test/support/capture_world.dart
//
// S29.09 on fakes: a collector at Bà Nà Hills with a temp queue folder, a fake
// camera, gallery, compressor and compass, the spot repository and the
// viewpoints world.
import 'dart:io';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/viewpoint_image_picker.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';

import 'fake_map_engine.dart';
import 'fake_spot_repository.dart';
import 'fake_viewpoints_repository.dart';
import 'jpeg_fixtures.dart';
import 'viewpoints_world.dart';

/// The centre of the S29.09 mock: Bà Nà Hills.
const capturePoint = MapPoint(lat: 15.9977, lng: 107.9881);

MapPoint northOf(MapPoint p, double m) =>
    MapPoint(lat: p.lat + m / GeoBounds.metersPerDegree, lng: p.lng);

LocationFix fixAt(MapPoint p, double accuracyM) =>
    LocationFix(lat: p.lat, lng: p.lng, accuracyM: accuracyM);

Spot baNaSpot({int radiusM = 1000}) => Spot(
  id: 's1',
  name: 'Bà Nà Hills',
  city: 'Đà Nẵng',
  areaCode: 'dn',
  lat: capturePoint.lat,
  lng: capturePoint.lng,
  radiusM: radiusM,
  cover: null,
  description: '',
  tips: const [],
  seasonMonths: const [],
  pinned: false,
  hidden: false,
  archived: false,
  stats: const SpotStats(
    posts14d: 0,
    events: 0,
    bookings14d: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
  ),
);

/// A square zone of [halfDeg] degrees around [c].
SpotZone squareZone(String id, String name, MapPoint c, double halfDeg) =>
    SpotZone(
      id: id,
      name: name,
      color: const Color(0xFFE8603C),
      area: [
        MapPoint(lat: c.lat - halfDeg, lng: c.lng - halfDeg),
        MapPoint(lat: c.lat - halfDeg, lng: c.lng + halfDeg),
        MapPoint(lat: c.lat + halfDeg, lng: c.lng + halfDeg),
        MapPoint(lat: c.lat + halfDeg, lng: c.lng - halfDeg),
      ],
    );

StaffViewpoint serverRow(
  String id, {
  String spotId = 's1',
  String name = 'Cầu Vàng · đầu cầu phía tây',
  ViewpointStatus status = ViewpointStatus.approved,
  String createdBy = 'u-me',
  MapPoint point = capturePoint,
  int version = 1,
  String? rejectReason,
  List<StaffPhoto> photos = const [],
}) {
  final at = DateTime.utc(2026, 11, 28, 9);
  return StaffViewpoint(
    id: id,
    spotId: spotId,
    name: name,
    point: point,
    status: status,
    source: 'app',
    createdBy: createdBy,
    capturedAt: at,
    version: version,
    createdAt: at,
    updatedAt: at,
    rejectReason: rejectReason,
    photos: photos,
  );
}

class CaptureWorld {
  CaptureWorld({
    bool admin = false,
    ViewpointQueueStore Function(Directory)? makeStore,
  }) : w = ViewpointsWorld() {
    w.asCreator(admin: admin);
    spots.seedSpot(baNaSpot());
    w.staff.layouts['s1'] = SpotLayout(
      spotId: 's1',
      zones: [
        squareZone('z_cv', 'Cầu Vàng · Debay', capturePoint, 0.0006),
        squareZone('z_tl', 'Tâm linh', northOf(capturePoint, 400), 0.0006),
      ],
      floors: const [],
      paths: const [],
      attribution: '',
    );
    store = makeStore?.call(dir) ?? ViewpointQueueStore(dir);
  }

  final ViewpointsWorld w;
  final dir = Directory.systemTemp.createTempSync('capture_world');
  late final ViewpointQueueStore store;
  final spots = FakeSpotRepository();
  final picker = FakeImagePicker();
  final compressor = FakeImageCompressor();
  final compass = FakeCompass();
  DateTime now = DateTime.utc(2026, 12, 1, 7);

  /// How long a save waits for the engine to send the item (zero: not at all).
  Duration sentWait = Duration.zero;

  FakeStaffViewpointsRepository get staff => w.staff;
  FakeLocationRepository get location => w.location;
  FakeMapEngine get map => w.map;
  RecordingSyncEngine get engine => w.engine;

  List<Override> get overrides => [
    ...w.overrides,
    spotRepositoryProvider.overrideWithValue(spots),
    imagePickerProvider.overrideWithValue(picker),
    viewpointImagePickerProvider.overrideWithValue(picker),
    imageCompressorProvider.overrideWithValue(compressor),
    compassProvider.overrideWithValue(compass),
    viewpointQueueStoreProvider.overrideWithValue(store),
    captureSentWaitProvider.overrideWithValue(sentWait),
    clockProvider.overrideWithValue(() => now),
  ];

  int _n = 0;

  /// A JPEG on disk for the picker to hand out; [gps] puts an EXIF position
  /// in it.
  PickedImage photo({MapPoint? gps, String ext = 'jpg'}) {
    final f = File('${dir.path}/pick${_n++}.$ext');
    f.writeAsBytesSync(
      gps == null ? jpegWith() : jpegWithGps(gps.lat, gps.lng),
    );
    return PickedImage(
      path: f.path,
      name: f.uri.pathSegments.last,
      sizeBytes: f.lengthSync(),
      // What the originals picker read before any re-encode.
      exifGps: gps,
    );
  }

  void dispose() {
    try {
      dir.deleteSync(recursive: true);
    } on Object {
      // Gone already.
    }
  }
}
