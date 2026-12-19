// lib/data/viewpoints/queue/backoff.dart
import 'dart:math' as math;

const _baseMs = 5000;
const _capMs = 600000;

/// Wait before the next try after [attempts] failures in a row:
/// `min(600 s, 5 s × 2^attempts) × (0.5 + random / 2)`, [random] in [0, 1].
Duration nextDelay(int attempts, double random) {
  // 5 s × 2^7 already passes the cap; avoids shifting into overflow.
  final raw = attempts >= 7 ? _capMs : math.min(_capMs, _baseMs << attempts);
  return Duration(milliseconds: (raw * (0.5 + random / 2)).round());
}
