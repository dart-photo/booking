// test/data/booking/booking_queue_config_test.dart
//
// #430: the `bookingQueue` section of GET /v1/config (booking-be
// `bookingQueueSection()`). The app reads it field by field and falls back to
// the server's defaults (2 backups, 120 min, nudge 15, warn 60) when the
// section or a field is missing or has the wrong type.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking_queue_config.dart';
import 'package:photobooking/data/config/app_config.dart';

import '../../support/test_config.dart';

void main() {
  group('BookingQueueConfig', () {
    test('parses the snapshot section', () {
      final c = BookingQueueConfig.parse({
        'maxBackups': 1,
        'backupAcceptMinutes': 90,
        'nudgeMinutes': 10,
        'warnBeforeMinutes': 30,
      });
      expect(c.maxBackups, 1);
      expect(c.backupAcceptMinutes, 90);
      expect(c.nudgeMinutes, 10);
      expect(c.warnBeforeMinutes, 30);
    });

    test('falls back per field on a missing or wrong-typed value', () {
      final c = BookingQueueConfig.parse({
        'maxBackups': '2',
        'backupAcceptMinutes': 0,
        'nudgeMinutes': 20,
      });
      expect(c.maxBackups, BookingQueueConfig.defaults.maxBackups);
      expect(
        c.backupAcceptMinutes,
        BookingQueueConfig.defaults.backupAcceptMinutes,
      );
      expect(c.nudgeMinutes, 20);
      expect(c.warnBeforeMinutes, BookingQueueConfig.defaults.warnBeforeMinutes);
    });

    test('falls back entirely when the section is absent', () {
      for (final raw in <Object?>[null, 'x', 3, const <Object?>[]]) {
        expect(
          BookingQueueConfig.parse(raw),
          BookingQueueConfig.defaults,
          reason: '$raw',
        );
      }
      const d = BookingQueueConfig.defaults;
      expect(
        [d.maxBackups, d.backupAcceptMinutes, d.nudgeMinutes, d.warnBeforeMinutes],
        [2, 120, 15, 60],
      );
      final json = snapshotConfigJson()..remove('bookingQueue');
      expect(
        BookingQueueConfig.fromConfig(AppConfig.fromJson(json)),
        BookingQueueConfig.defaults,
      );
    });

    test('reads the section of the config', () {
      final json = snapshotConfigJson()
        ..['bookingQueue'] = {
          'maxBackups': 2,
          'backupAcceptMinutes': 60,
          'nudgeMinutes': 15,
          'warnBeforeMinutes': 60,
        };
      expect(
        BookingQueueConfig.fromConfig(AppConfig.fromJson(json))
            .backupAcceptMinutes,
        60,
      );
    });
  });
}
