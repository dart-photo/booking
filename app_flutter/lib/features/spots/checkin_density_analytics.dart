// lib/features/spots/checkin_density_analytics.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// No analytics layer exists yet; S29.13 reports through this hook
/// (`checkin_density_view{zoomBucket, days, inSeason}`,
/// `checkin_density_spot_open{spotId}`, spec 12-12 §5) and a later plan
/// points it at the real sink.
typedef CheckinDensityEventLogger = void Function(
  String name,
  Map<String, Object> params,
);

final checkinDensityAnalyticsProvider = Provider<CheckinDensityEventLogger>(
  (ref) => (_, _) {},
);

/// The zoom band of a density request, the same bands as the server's
/// geohash precision (5, 6, 7, then spots).
String checkinZoomBucket(double zoom) {
  final z = zoom.isFinite ? zoom.floor() : 0;
  if (z <= 9) return '0-9';
  if (z <= 12) return '10-12';
  if (z <= 14) return '13-14';
  return '15+';
}
