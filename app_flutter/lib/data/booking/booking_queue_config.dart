// lib/data/booking/booking_queue_config.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/config/app_config.dart';

/// The backup queue and response SLA of a booking ahead (#430): the
/// `bookingQueue` section of `GET /v1/config` (booking-be
/// `bookingQueueSection()`, schema `BookingQueueConfig`).
@immutable
class BookingQueueConfig {
  const BookingQueueConfig({
    required this.maxBackups,
    required this.backupAcceptMinutes,
    required this.nudgeMinutes,
    required this.warnBeforeMinutes,
  });

  /// The server's values (`booking_queue.ts`), used when the section or one of
  /// its fields is missing.
  static const defaults = BookingQueueConfig(
    maxBackups: 2,
    backupAcceptMinutes: 120,
    nudgeMinutes: 15,
    warnBeforeMinutes: 60,
  );

  /// At most this many backup photographers per booking.
  final int maxBackups;

  /// Answer window of each photographer of a booking with backups.
  final int backupAcceptMinutes;

  /// The photographer is nudged this long after the request reached them.
  final int nudgeMinutes;

  /// The photographer is warned this long before the deadline.
  final int warnBeforeMinutes;

  /// Parses the section field by field: a missing or wrong-typed field reads
  /// its default.
  static BookingQueueConfig parse(Object? raw) {
    if (raw is! Map) return defaults;
    int pick(String key, int fallback, {int min = 1}) {
      final v = raw[key];
      return v is int && v >= min ? v : fallback;
    }

    return BookingQueueConfig(
      maxBackups: pick('maxBackups', defaults.maxBackups, min: 0),
      backupAcceptMinutes: pick(
        'backupAcceptMinutes',
        defaults.backupAcceptMinutes,
      ),
      nudgeMinutes: pick('nudgeMinutes', defaults.nudgeMinutes),
      warnBeforeMinutes: pick('warnBeforeMinutes', defaults.warnBeforeMinutes),
    );
  }

  /// The section of [config]; [defaults] when the server sends none.
  static BookingQueueConfig fromConfig(AppConfig config) =>
      parse(config.section('bookingQueue'));

  @override
  bool operator ==(Object other) =>
      other is BookingQueueConfig &&
      other.maxBackups == maxBackups &&
      other.backupAcceptMinutes == backupAcceptMinutes &&
      other.nudgeMinutes == nudgeMinutes &&
      other.warnBeforeMinutes == warnBeforeMinutes;

  @override
  int get hashCode =>
      Object.hash(maxBackups, backupAcceptMinutes, nudgeMinutes, warnBeforeMinutes);

  @override
  String toString() =>
      'BookingQueueConfig($maxBackups, $backupAcceptMinutes, $nudgeMinutes, '
      '$warnBeforeMinutes)';
}
