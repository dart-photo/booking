import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/sensors/compass.dart';

// Earth field in the north-down plane: 30 uT north, 40 uT down.
const _north = 30.0;
const _down = 40.0;
const _g = 9.81;

/// The device axes after rotating the phone: [yaw] degrees clockwise seen
/// from above and then pitching its top edge up by [pitch] degrees. Returns
/// (accel, mag) in device coordinates.
({List<double> accel, List<double> mag}) _pose({
  double yaw = 0,
  double pitch = 0,
}) {
  final y = yaw * math.pi / 180;
  final p = pitch * math.pi / 180;
  // World: x east, y north, z up. Field and gravity (as accelerometer reads).
  final field = [0.0, _north, -_down];
  final up = [0.0, 0.0, _g];
  // World to device: undo the yaw (about z, clockwise = negative angle in a
  // right-handed frame), then undo the pitch (about the device x axis).
  List<double> toDevice(List<double> w) {
    final cy = math.cos(y), sy = math.sin(y);
    // Clockwise yaw by y: device x axis points (cos y, -sin y) in the world.
    final dx = w[0] * cy - w[1] * sy;
    final dy = w[0] * sy + w[1] * cy;
    final dz = w[2];
    final cp = math.cos(p), sp = math.sin(p);
    return [dx, dy * cp + dz * sp, -dy * sp + dz * cp];
  }

  return (accel: toDevice(up), mag: toDevice(field));
}

void main() {
  test('flat, top edge to the north is 0', () {
    final s = _pose();
    expect(headingFrom(accel: s.accel, mag: s.mag), 0);
  });

  test('turned 90 degrees clockwise is 90', () {
    final s = _pose(yaw: 90);
    expect(headingFrom(accel: s.accel, mag: s.mag), 90);
  });

  test('south west is 225', () {
    final s = _pose(yaw: 225);
    expect(headingFrom(accel: s.accel, mag: s.mag), 225);
  });

  test('a screen turned a quarter adds 90', () {
    final s = _pose();
    expect(headingFrom(accel: s.accel, mag: s.mag, screenQuarterTurns: 1), 90);
    expect(
      headingFrom(accel: s.accel, mag: s.mag, screenQuarterTurns: -1),
      270,
    );
  });

  test('tilted 30 degrees keeps the azimuth within 2 degrees', () {
    for (final yaw in [0.0, 40.0, 135.0, 300.0]) {
      final s = _pose(yaw: yaw, pitch: 30);
      final h = headingFrom(accel: s.accel, mag: s.mag)!;
      final d = (h - yaw).abs();
      expect(math.min(d, 360 - d), lessThanOrEqualTo(2), reason: '$yaw -> $h');
    }
  });

  test('held upright it is the way the back camera looks', () {
    for (final yaw in [0.0, 90.0, 225.0]) {
      final s = _pose(yaw: yaw, pitch: 90);
      final h = headingFrom(accel: s.accel, mag: s.mag)!;
      final d = (h - yaw).abs();
      expect(math.min(d, 360 - d), lessThanOrEqualTo(2), reason: '$yaw -> $h');
    }
  });

  test('no gravity reading is null', () {
    expect(headingFrom(accel: [0, 0, 0.2], mag: [0, 30, -40]), isNull);
  });

  test('field parallel to gravity is null', () {
    expect(headingFrom(accel: [0, 0, 9.81], mag: [0, 0, -40]), isNull);
  });

  test('the fake compass emits what the test says', () async {
    final c = FakeCompass();
    final got = <int?>[];
    final sub = c.headings().listen(got.add);
    c.emit(225);
    c.emit(null);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(got, [225, null]);
  });
}
