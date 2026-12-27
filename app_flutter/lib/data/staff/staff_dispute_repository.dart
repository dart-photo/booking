// lib/data/staff/staff_dispute_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_dispute.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/staff/staff_paths.dart';

/// Disputes on the phone (S23.01): read only. Deciding one moves money and
/// stays on the dashboard.
abstract interface class StaffDisputeRepository {
  /// How many disputes are open.
  Future<int> openCount();

  /// Open: the oldest first. Resolved: the last 30 days, the newest first.
  Future<StaffDisputePage> disputes(StaffDisputeTab tab, {String? after});

  Future<StaffDisputeDetail> dispute(String id);
}

class HttpStaffDisputeRepository implements StaffDisputeRepository {
  const HttpStaffDisputeRepository(this._api);

  final ApiClient _api;

  @override
  Future<int> openCount() async =>
      StaffJson(await _api.get(StaffPaths.disputeCounts)).integer('open');

  @override
  Future<StaffDisputePage> disputes(
    StaffDisputeTab tab, {
    String? after,
  }) async {
    final json = StaffJson(
      await _api.get(
        StaffPaths.disputes,
        query: {'tab': tab.name, 'after': ?after},
      ),
    );
    return StaffDisputePage(
      items: json.list('items', StaffDispute.fromJson),
      next: json.optStr('next'),
    );
  }

  @override
  Future<StaffDisputeDetail> dispute(String id) async =>
      StaffDisputeDetail.fromJson(await _api.get(StaffPaths.dispute(id)));
}

final staffDisputeRepositoryProvider = Provider<StaffDisputeRepository>(
  (ref) => HttpStaffDisputeRepository(ref.watch(apiClientProvider)),
);

/// Keyed by user, so one account never shows another's cases.
typedef StaffDisputeKey = ({String uid, String disputeId});

/// One dispute, in memory only and dropped with the screen. A failed refresh
/// keeps the last answer next to the error.
final staffDisputeProvider = FutureProvider.autoDispose
    .family<StaffDisputeDetail, StaffDisputeKey>(
      (ref, key) =>
          ref.watch(staffDisputeRepositoryProvider).dispute(key.disputeId),
      retry: (_, _) => null,
    );
