// lib/data/staff/staff_payout_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_feed.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_payout.dart';

/// S23.02 on the phone: look, and stop a payout. Nothing here can make money
/// leave.
abstract interface class StaffPayoutRepository {
  Future<StaffPage<StaffPayout>> list(StaffPayoutTab tab, {String? after});
  Future<StaffPayoutCounts> counts();
  Future<StaffPayoutDetail> payout(String id);

  /// [reason] is 5 to 500 characters, trimmed. Send the same
  /// [idempotencyKey] again with the same reason when the answer was lost.
  Future<void> hold(
    String id, {
    required String reason,
    required String idempotencyKey,
  });
}

class HttpStaffPayoutRepository implements StaffPayoutRepository {
  const HttpStaffPayoutRepository(this._api);

  final ApiClient _api;

  @override
  Future<StaffPage<StaffPayout>> list(
    StaffPayoutTab tab, {
    String? after,
  }) async => StaffPage.fromJson(
    await _api.get(
      StaffPaths.payouts,
      query: {'tab': tab.code, 'after': ?after},
    ),
    StaffPayout.fromJson,
  );

  @override
  Future<StaffPayoutCounts> counts() async =>
      StaffPayoutCounts.fromJson(await _api.get(StaffPaths.payoutCounts));

  @override
  Future<StaffPayoutDetail> payout(String id) async =>
      StaffPayoutDetail.fromJson(await _api.get(StaffPaths.payout(id)));

  @override
  Future<void> hold(
    String id, {
    required String reason,
    required String idempotencyKey,
  }) => _api.post(StaffPaths.payoutHold(id), {
    'reason': reason,
  }, idempotencyKey: idempotencyKey);
}

final staffPayoutRepositoryProvider = Provider<StaffPayoutRepository>(
  (ref) => HttpStaffPayoutRepository(ref.watch(apiClientProvider)),
);
