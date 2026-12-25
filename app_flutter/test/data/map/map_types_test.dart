import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';

void main() {
  const m = 111194.93;

  test('GeoBounds.around spans twice the radius in latitude', () {
    final b = GeoBounds.around(const MapPoint(lat: 16, lng: 108), 1000);
    expect(b.north - b.south, closeTo(2000 / m, 0.0005));
    expect(b.center.lat, closeTo(16, 1e-9));
  });

  test('GeoBounds.of contains each point', () {
    const pts = [
      MapPoint(lat: 16, lng: 108),
      MapPoint(lat: 16.01, lng: 108.02),
      MapPoint(lat: 15.99, lng: 107.99),
    ];
    final b = GeoBounds.of(pts);
    for (final p in pts) {
      expect(b.contains(p), isTrue);
    }
    expect(b.contains(const MapPoint(lat: 17, lng: 108)), isFalse);
  });

  test('padded grows every side by the given metres', () {
    final b = GeoBounds.around(const MapPoint(lat: 16, lng: 108), 500);
    final p = b.padded(300);
    expect((b.south - p.south) * m, closeTo(300, 1));
    expect((p.north - b.north) * m, closeTo(300, 1));
    const lngM = m * 0.96126; // cos(16 deg)
    expect((b.west - p.west) * lngM, closeTo(300, 1));
    expect((p.east - b.east) * lngM, closeTo(300, 1));
  });

  test('distanceM is metres', () {
    final d = distanceM(
      const MapPoint(lat: 16, lng: 108),
      const MapPoint(lat: 16 + 30 / m, lng: 108),
    );
    expect(d, closeTo(30, 0.01));
  });
}
