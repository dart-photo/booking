// lib/data/location/fix_source.dart
import 'package:photobooking/data/location/location_repository.dart';

/// How closely the photographer's position is followed. Two modes while they
/// wait for a job, three on the way to one (far to near).
enum FixMode {
  waitStill,
  waitMoving,
  routeFar,
  routeMid,
  routeNear;

  /// On the way to a job.
  bool get isRoute => index >= routeFar.index;
}

/// Why a [FixSource] ended by itself.
enum FixStop {
  /// The location permission is gone, or the device's location is off.
  permission,

  /// "Tắt" on the ongoing notification.
  stoppedByUser,

  /// The OS ended the service.
  stoppedBySystem,
}

/// The ongoing notification a background source shows while it runs.
class FixNotice {
  const FixNotice({required this.title, required this.body});

  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is FixNotice && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(title, body);
}

/// Where the presence tracker's positions come from: the OS service (screen
/// off) or `ForegroundFixSource` (app open only).
abstract class FixSource {
  Stream<LocationFix> get fixes;

  /// The source ended by itself; it takes no fix until the next [start].
  Stream<FixStop> get stops;

  Future<void> start(FixMode mode, FixNotice notice);

  /// Changes the cadence of a running source; never stops the service.
  Future<void> setMode(FixMode mode, FixNotice notice);

  Future<void> stop();

  /// A notification made on the device (nothing goes through the server).
  Future<void> prompt({required String title, required String body});

  /// One fix has been handled, so Android may release the CPU.
  Future<void> done();
}
