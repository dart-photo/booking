// lib/data/staff/staff_providers.dart
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_feed.dart';
import 'package:photobooking/data/staff/staff_overview_repository.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/data/staff/staff_payout_repository.dart';
import 'package:photobooking/data/staff/staff_queue.dart';
import 'package:photobooking/data/staff/staff_refund.dart';
import 'package:photobooking/data/staff/staff_refund_repository.dart';
import 'package:photobooking/data/staff/staff_verification.dart';
import 'package:photobooking/data/staff/staff_verification_repository.dart';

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

// The queues below follow the same rules: in memory, dropped with the screen,
// keyed by the staff user, never retried by themselves.

/// One tab of a staff queue, read for one staff user.
typedef StaffTabKey<T> = ({String uid, T tab});

/// One item of a staff queue, read for one staff user.
typedef StaffItemKey = ({String uid, String id});

/// S23.02
class StaffPayoutFeed extends StaffFeedNotifier<StaffPayout> {
  StaffPayoutFeed(this.key);

  final StaffTabKey<StaffPayoutTab> key;

  @override
  List<StaffPageLoader<StaffPayout>> get loaders => [
    (after) =>
        ref.read(staffPayoutRepositoryProvider).list(key.tab, after: after),
  ];

  @override
  String idOf(StaffPayout item) => item.id;
}

final staffPayoutFeedProvider = AsyncNotifierProvider.autoDispose
    .family<
      StaffPayoutFeed,
      StaffFeed<StaffPayout>,
      StaffTabKey<StaffPayoutTab>
    >(StaffPayoutFeed.new, retry: (_, _) => null);

final staffPayoutCountsProvider = FutureProvider.autoDispose
    .family<StaffPayoutCounts, String>(
      (ref, uid) => ref.watch(staffPayoutRepositoryProvider).counts(),
      retry: (_, _) => null,
    );

final staffPayoutProvider = FutureProvider.autoDispose
    .family<StaffPayoutDetail, StaffItemKey>(
      (ref, key) => ref.watch(staffPayoutRepositoryProvider).payout(key.id),
      retry: (_, _) => null,
    );

/// S23.03
class StaffRefundFeed extends StaffFeedNotifier<StaffRefund> {
  StaffRefundFeed(this.key);

  final StaffTabKey<StaffRefundTab> key;

  @override
  List<StaffPageLoader<StaffRefund>> get loaders => [
    for (final list in key.tab.lists)
      (after) =>
          ref.read(staffRefundRepositoryProvider).list(list, after: after),
  ];

  @override
  String idOf(StaffRefund item) => item.id;

  /// The customer who has waited longest first. The two lists of "Chờ lâu"
  /// come in orders of their own.
  @override
  Comparator<StaffRefund>? get order => key.tab.lists.length == 1
      ? null
      : (a, b) {
          final byAge = a.createdAt.compareTo(b.createdAt);
          return byAge != 0 ? byAge : a.id.compareTo(b.id);
        };
}

final staffRefundFeedProvider = AsyncNotifierProvider.autoDispose
    .family<
      StaffRefundFeed,
      StaffFeed<StaffRefund>,
      StaffTabKey<StaffRefundTab>
    >(StaffRefundFeed.new, retry: (_, _) => null);

final staffRefundCountsProvider = FutureProvider.autoDispose
    .family<StaffRefundCounts, String>(
      (ref, uid) => ref.watch(staffRefundRepositoryProvider).counts(),
      retry: (_, _) => null,
    );

final staffRefundProvider = FutureProvider.autoDispose
    .family<StaffRefundDetail, StaffItemKey>(
      (ref, key) => ref.watch(staffRefundRepositoryProvider).refund(key.id),
      retry: (_, _) => null,
    );

/// S23.04
class StaffVerificationFeed extends StaffFeedNotifier<StaffVerification> {
  StaffVerificationFeed(this.key);

  final StaffTabKey<StaffVerificationTab> key;

  @override
  List<StaffPageLoader<StaffVerification>> get loaders => [
    (after) => ref
        .read(staffVerificationRepositoryProvider)
        .list(key.tab, after: after),
  ];

  @override
  String idOf(StaffVerification item) => item.id;
}

final staffVerificationFeedProvider = AsyncNotifierProvider.autoDispose
    .family<
      StaffVerificationFeed,
      StaffFeed<StaffVerification>,
      StaffTabKey<StaffVerificationTab>
    >(StaffVerificationFeed.new, retry: (_, _) => null);

final staffVerificationCountsProvider = FutureProvider.autoDispose
    .family<StaffVerificationCounts, String>(
      (ref, uid) => ref.watch(staffVerificationRepositoryProvider).counts(),
      retry: (_, _) => null,
    );
