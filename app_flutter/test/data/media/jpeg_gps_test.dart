import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/media/jpeg_tools.dart';

import '../../support/jpeg_fixtures.dart';

void main() {
  test('reads 15°59\'51.7"N 107°59\'17.2"E', () {
    final p = jpegGps(jpegWithGps(15.99769, 107.98811))!;
    expect(p.lat, closeTo(15.99769, 1e-4));
    expect(p.lng, closeTo(107.98811, 1e-4));
  });

  test('big-endian Exif is read too', () {
    final p = jpegGps(jpegWithGps(15.99769, 107.98811, bigEndian: true))!;
    expect(p.lat, closeTo(15.99769, 1e-4));
    expect(p.lng, closeTo(107.98811, 1e-4));
  });

  test('southern and western refs negate', () {
    final p = jpegGps(jpegWithGps(-33.8568, -151.2153))!;
    expect(p.lat, closeTo(-33.8568, 1e-4));
    expect(p.lng, closeTo(-151.2153, 1e-4));
  });

  test('no APP1 is null', () {
    expect(jpegGps(jpegWith(app0: true)), isNull);
  });

  test('an Exif without GPS is null', () {
    expect(jpegGps(jpegWith(exif: true)), isNull);
  });

  test('a truncated IFD is null and never throws', () {
    final whole = jpegWithGps(15.99769, 107.98811);
    for (final cut in [12, 20, 30, 40, 60, 90, whole.length - 4]) {
      final broken = Uint8List.fromList(whole.sublist(0, cut));
      expect(() => jpegGps(broken), returnsNormally, reason: 'cut $cut');
      expect(jpegGps(broken), isNull, reason: 'cut $cut');
    }
    expect(jpegGps(Uint8List(0)), isNull);
    expect(jpegGps(Uint8List.fromList([1, 2, 3, 4, 5])), isNull);
  });
}
