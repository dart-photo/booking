// lib/data/checkins/http_checkin_repository.dart
import 'dart:math' as math;

import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/checkin_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `CheckinRepository` over the booking-be API (be#64). The density call
/// carries only the viewport, the zoom and the filters: never the user's own
/// position. Refusals leave as [CheckinError] with the server code.
class HttpCheckinRepository implements CheckinRepository {
  HttpCheckinRepository(this.api);

  final ApiClient api;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw CheckinError(e.code);
    }
  }

  /// Shortest decimal of [v] with at most 2 places (the snapped grid).
  static String _deg(double v) {
    final s = v.toStringAsFixed(2);
    return s.contains('.')
        ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
        : s;
  }

  /// Floor / ceiling of [v] on the 0.01° grid; the tolerance keeps a value
  /// already on the grid (0.29 is 28.999…/100 in binary) where it is.
  static double _down(double v) => (v * 100 + 1e-7).floorToDouble() / 100;
  static double _up(double v) => (v * 100 - 1e-7).ceilToDouble() / 100;

  /// [b] as the server accepts it (`-180 ≤ west ≤ east ≤ 180`, latitudes in
  /// -90..90). MapLibre reports an unwrapped region when zoomed far out or
  /// across the antimeridian; such a box asks for every longitude. The box is
  /// widened to the 0.01° grid (about 1 km) so request logs never hold the
  /// exact view, which starts at the user's position (spec 12-12 §3); the
  /// server counts per cell or spot, so the answer is the same.
  static GeoBounds serverBounds(GeoBounds b) {
    double lat(double v) => v.isFinite ? v.clamp(-90.0, 90.0) : 0;
    final wraps =
        !b.west.isFinite ||
        !b.east.isFinite ||
        b.west < -180 ||
        b.east > 180 ||
        b.west > b.east;
    return GeoBounds(
      west: wraps ? -180 : math.max(-180, _down(b.west)),
      south: math.max(-90, _down(lat(b.south))),
      east: wraps ? 180 : math.min(180, _up(b.east)),
      north: math.min(90, _up(lat(b.north))),
    );
  }

  @override
  Future<DensityPage> density({
    required GeoBounds bounds,
    required double zoom,
    int days = 90,
    bool inSeason = false,
  }) => _guard(() async {
    final b = serverBounds(bounds);
    final z = zoom.isFinite ? zoom.clamp(0, 22).toDouble() : 0.0;
    return checkinDensityFromJson(
      await api.get(
        ApiPaths.checkinDensity,
        query: {
          'bbox': [b.west, b.south, b.east, b.north].map(_deg).join(','),
          // The server floors it; two places keep it inside the pattern,
          // truncated so 14.996 never reads as zoom 15.
          'zoom': ((z * 100).floor() / 100).toStringAsFixed(2),
          'days': '$days',
          'inSeason': '$inSeason',
        },
      ),
    );
  });

  Map<String, String> _page(String? cursor, int limit) => {
    'after': ?cursor,
    'limit': '$limit',
  };

  @override
  Future<TimelinePage> myCheckins({String? cursor, int limit = 20}) =>
      _guard(
        () async => checkinPageFromJson(
          await api.get(ApiPaths.myCheckins, query: _page(cursor, limit)),
        ),
      );

  @override
  Future<TimelinePage> userCheckins(
    String uid, {
    String? cursor,
    int limit = 20,
  }) => _guard(
    () async => checkinPageFromJson(
      await api.get(ApiPaths.userCheckins(uid), query: _page(cursor, limit)),
    ),
  );

  @override
  Future<bool> timelinePublic() => _guard(
    () async => checkinSettingsFromJson(await api.get(ApiPaths.checkinSettings)),
  );

  @override
  Future<void> setTimelinePublic(bool value) => _guard(() async {
    await api.put(ApiPaths.checkinSettings, checkinSettingsBody(value));
  });
}
