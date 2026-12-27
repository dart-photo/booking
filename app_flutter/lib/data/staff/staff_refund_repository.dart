// lib/data/staff/staff_refund_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_feed.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_refund.dart';

/// S23.03 on the phone: read only.
abstract interface class StaffRefundRepository {
  Future<StaffPage<StaffRefund>> list(StaffRefundList list, {String? after});
  Future<StaffRefundCounts> counts();
  Future<StaffRefundDetail> refund(String id);
}

class HttpStaffRefundRepository implements StaffRefundRepository {
  const HttpStaffRefundRepository(this._api);

  final ApiClient _api;

  @override
  Future<StaffPage<StaffRefund>> list(
    StaffRefundList list, {
    String? after,
  }) async {
    final status = switch (list) {
      StaffRefundList.failed => StaffRefundStatus.failed,
      StaffRefundList.stale => StaffRefundStatus.pending,
      StaffRefundList.awaitingAccount => StaffRefundStatus.awaitingAccount,
    };
    return StaffPage.fromJson(
      await _api.get(
        StaffPaths.refunds,
        query: {'tab': list.code, 'after': ?after},
      ),
      (json) => StaffRefund.fromJson(json, status: status),
    );
  }

  @override
  Future<StaffRefundCounts> counts() async =>
      StaffRefundCounts.fromJson(await _api.get(StaffPaths.refundCounts));

  @override
  Future<StaffRefundDetail> refund(String id) async =>
      StaffRefundDetail.fromJson(await _api.get(StaffPaths.refund(id)));
}

final staffRefundRepositoryProvider = Provider<StaffRefundRepository>(
  (ref) => HttpStaffRefundRepository(ref.watch(apiClientProvider)),
);
