// lib/data/staff/staff_providers.dart
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_overview_repository.dart';
import 'package:photobooking/data/staff/staff_queue.dart';

final staffOverviewRepositoryProvider = Provider<StaffOverviewRepository>(
  (ref) => HttpStaffOverviewRepository(ref.watch(apiClientProvider)),
);

/// The queue cards and when they were read.
@immutable
class StaffOverview {
  const StaffOverview({required this.cards, required this.readAt});

  final List<StaffQueueCard> cards;

  /// UTC.
  final DateTime readAt;
}

/// The queues of the staff user [uid] (S23.09). In memory only and dropped
/// with the screen; keyed by user, so one account never shows another's. A
/// failed refresh keeps the last answer next to the error, and is not retried
/// behind the screen's back.
final staffOverviewProvider = FutureProvider.autoDispose
    .family<StaffOverview, String>((ref, uid) async {
      final now = ref.read(clockProvider);
      final cards = await ref.watch(staffOverviewRepositoryProvider).queues();
      return StaffOverview(cards: cards, readAt: now());
    }, retry: (_, _) => null);
