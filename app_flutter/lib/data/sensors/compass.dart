// lib/data/sensors/compass.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// The shooting direction from the device's compass, in whole degrees
/// (0 to 359, magnetic north = 0).
abstract interface class CompassPort {
  /// A heading about ten times a second while listened to; null while the
  /// sensors give no usable reading. Cancelling stops the sensors.
  Stream<int?> headings();
}

/// Tilt-compensated azimuth of the way the phone points, from the gravity
/// vector [accel] and the magnetic field [mag] (device axes, Android
/// convention: x right, y up the screen, z out of the screen; a phone lying
/// flat reads `accel = (0, 0, +g)`). Up to 45 degrees from flat it is the
/// direction of the top edge; held more upright it is the direction the back
/// camera looks. [screenQuarterTurns] adds 90 degrees per quarter turn of the
/// screen. Null when there is no gravity or field reading, or when the two are
/// parallel.
int? headingFrom({
  required List<double> accel,
  required List<double> mag,
  int screenQuarterTurns = 0,
}) {
  double norm(List<double> v) =>
      math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
  List<double> cross(List<double> a, List<double> b) => [
    a[1] * b[2] - a[2] * b[1],
    a[2] * b[0] - a[0] * b[2],
    a[0] * b[1] - a[1] * b[0],
  ];
  List<double> unit(List<double> v) {
    final n = norm(v);
    return [v[0] / n, v[1] / n, v[2] / n];
  }

  final g = norm(accel);
  if (g < 1 || norm(mag) < 1) return null;
  final east = cross(mag, accel);
  if (norm(east) < 1e-6 * norm(mag) * g || norm(east) == 0) return null;
  final e = unit(east);
  final n = unit(cross(accel, e));
  final flat = accel[2].abs() / g;
  // The direction the phone points: its top edge when near flat, else the
  // back camera (-z).
  final (double along, double across) = flat >= math.cos(math.pi / 4)
      ? (n[1], e[1])
      : (-n[2], -e[2]);
  final azimuth = math.atan2(across, along) * 180 / math.pi;
  final deg = (azimuth + 90 * screenQuarterTurns).round() % 360;
  return deg < 0 ? deg + 360 : deg;
}

/// The phone's accelerometer and magnetometer (`sensors_plus`) at 10 Hz,
/// smoothed, turned into a heading by [headingFrom].
class SensorsCompass implements CompassPort {
  SensorsCompass({this.screenQuarterTurns = 0});

  final int screenQuarterTurns;

  static const _period = Duration(milliseconds: 100);
  static const _alpha = 0.25;

  @override
  Stream<int?> headings() {
    late StreamController<int?> out;
    StreamSubscription<AccelerometerEvent>? a;
    StreamSubscription<MagnetometerEvent>? m;
    List<double>? accel;
    List<double>? mag;
    int? last;
    var started = false;
    List<double> smooth(List<double>? old, double x, double y, double z) =>
        old == null
        ? [x, y, z]
        : [
            old[0] + _alpha * (x - old[0]),
            old[1] + _alpha * (y - old[1]),
            old[2] + _alpha * (z - old[2]),
          ];
    void emit() {
      final acc = accel;
      final field = mag;
      if (acc == null || field == null) return;
      final h = headingFrom(
        accel: acc,
        mag: field,
        screenQuarterTurns: screenQuarterTurns,
      );
      if (started && h == last) return;
      started = true;
      last = h;
      if (!out.isClosed) out.add(h);
    }

    out = StreamController<int?>(
      onListen: () {
        a = accelerometerEventStream(samplingPeriod: _period).listen((e) {
          accel = smooth(accel, e.x, e.y, e.z);
          emit();
        }, onError: (Object _) {});
        m = magnetometerEventStream(samplingPeriod: _period).listen((e) {
          mag = smooth(mag, e.x, e.y, e.z);
        }, onError: (Object _) {});
      },
      onCancel: () async {
        await a?.cancel();
        await m?.cancel();
      },
    );
    return out.stream;
  }
}

/// A compass the tests drive with [emit].
class FakeCompass implements CompassPort {
  final _heading = StreamController<int?>.broadcast();
  int listens = 0;

  /// Whether anyone listens to [headings] now.
  bool get listened => _heading.hasListener;

  void emit(int? deg) => _heading.add(deg);

  @override
  Stream<int?> headings() {
    listens++;
    return _heading.stream;
  }
}

final compassProvider = Provider<CompassPort>((ref) => SensorsCompass());
