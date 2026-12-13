// lib/features/spots/checkin_timeline_analytics.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// No analytics layer exists yet; S29.12 reports through this hook
/// (`checkin_timeline_view{view: list|map, own}`,
/// `checkin_visibility_set{public}`, spec 12-12 §5) and a later plan points
/// it at the real sink.
typedef CheckinTimelineEventLogger = void Function(
  String name,
  Map<String, Object> params,
);

final checkinTimelineAnalyticsProvider = Provider<CheckinTimelineEventLogger>(
  (ref) => (_, _) {},
);
