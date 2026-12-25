import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/photographer/http_availability_repository.dart';

final availabilityRepositoryProvider = Provider<AvailabilityRepository>(
  (ref) => HttpAvailabilityRepository(
    ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  ),
);

/// Whose calendar and which month (any day of it).
typedef AvailabilityMonth = ({String uid, DateTime month});

/// The non-free days of one photographer's month. Listens only while a
/// screen shows that month (S06.04, S03.01 "Lịch", later S04.02).
final availabilityMonthProvider = StreamProvider.autoDispose
    .family<Map<DateTime, AvailabilityDay>, AvailabilityMonth>((ref, key) {
      final m = monthOf(key.month);
      return ref
          .watch(availabilityRepositoryProvider)
          .watchRange(key.uid, from: m, to: lastDayOfMonth(m));
    });

/// Today on the Vietnamese calendar; tests override it.
final calendarTodayProvider = Provider.autoDispose<DateTime>(
  (ref) => vnToday(DateTime.now().toUtc()),
);
