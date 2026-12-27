// lib/data/staff/staff_report_repository.dart
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_report.dart';

abstract interface class StaffReportRepository {
  /// One page of [tab]; [after] is the `next` of the page before.
  Future<StaffReportPage> list(StaffReportTab tab, {String? after});

  Future<StaffReportDetail> detail(String targetKey);

  /// The 5 messages before and after a reported message, oldest first. The
  /// server logs every call: only when the user asks for it.
  Future<List<ReportContextMessage>> context(String targetKey);

  /// Decides for every open report of the content. [reason] goes with an
  /// action that locks the owner, and only with one. A retry of the same
  /// decision must reuse [idempotencyKey]; another decision needs another key.
  ///
  /// False when someone else had already decided: nothing changed.
  Future<bool> decide(
    String targetKey,
    ReportAction action, {
    ViolationReason? reason,
    required String note,
    required String idempotencyKey,
  });
}

class HttpStaffReportRepository implements StaffReportRepository {
  const HttpStaffReportRepository(this._api);

  final ApiClient _api;

  @override
  Future<StaffReportPage> list(StaffReportTab tab, {String? after}) async =>
      StaffReportPage.fromJson(
        await _api.get(
          StaffPaths.reports,
          query: {'tab': tab.name, 'after': ?after},
        ),
      );

  @override
  Future<StaffReportDetail> detail(String targetKey) async =>
      StaffReportDetail.fromJson(await _api.get(StaffPaths.report(targetKey)));

  @override
  Future<List<ReportContextMessage>> context(String targetKey) async =>
      StaffJson(await _api.get(StaffPaths.reportContext(targetKey)))
          .list('items', ReportContextMessage.fromJson);

  @override
  Future<bool> decide(
    String targetKey,
    ReportAction action, {
    ViolationReason? reason,
    required String note,
    required String idempotencyKey,
  }) async {
    if (action.locksOwner != (reason != null)) {
      throw ArgumentError.value(action, 'action', 'needs a reason to lock');
    }
    final json = StaffJson(
      await _api.post(StaffPaths.reportDecide(targetKey), {
        'action': action == ReportAction.dismiss ? 'dismiss' : 'takedown',
        if (reason != null)
          'suspend': {'level': 'd${action.lockDays}', 'reason': reason.code},
        'note': note,
      }, idempotencyKey: idempotencyKey),
    );
    return !json.boolean('alreadyDecided');
  }
}

final staffReportRepositoryProvider = Provider<StaffReportRepository>(
  (ref) => HttpStaffReportRepository(ref.watch(apiClientProvider)),
);

/// The pages of one tab read so far.
@immutable
class StaffReportList {
  const StaffReportList({
    required this.items,
    this.next,
    this.loadingMore = false,
    this.moreError,
  });

  final List<StaffReportRow> items;
  final String? next;
  final bool loadingMore;

  /// Why the last [StaffReportsController.more] failed; what was read stays.
  final Object? moreError;
}

/// One tab of S23.05 for the staff user `uid`. In memory only, dropped with
/// the screen.
class StaffReportsController extends AsyncNotifier<StaffReportList> {
  StaffReportsController(this.key);

  final ({String uid, StaffReportTab tab}) key;

  @override
  Future<StaffReportList> build() async {
    final page = await ref.watch(staffReportRepositoryProvider).list(key.tab);
    return StaffReportList(items: page.items, next: page.next);
  }

  Future<void> more() async {
    final last = state.value;
    if (last?.next == null || last!.loadingMore || state.isLoading) return;
    final loading = StaffReportList(
      items: last.items,
      next: last.next,
      loadingMore: true,
    );
    state = AsyncData(loading);
    StaffReportList result;
    try {
      final page = await ref
          .read(staffReportRepositoryProvider)
          .list(key.tab, after: last.next);
      // A group that moved between pages is shown once.
      final known = {for (final row in last.items) row.targetKey};
      result = StaffReportList(
        items: [
          ...last.items,
          ...page.items.where((r) => !known.contains(r.targetKey)),
        ],
        next: page.next,
      );
    } on Object catch (e) {
      result = StaffReportList(
        items: last.items,
        next: last.next,
        moreError: e,
      );
    }
    // A refresh meanwhile started the list over.
    if (ref.mounted && identical(state.value, loading) && !state.isLoading) {
      state = AsyncData(result);
    }
  }
}

final staffReportsProvider = AsyncNotifierProvider.autoDispose
    .family<
      StaffReportsController,
      StaffReportList,
      ({String uid, StaffReportTab tab})
    >(StaffReportsController.new, retry: (_, _) => null);

/// One report for the staff user `uid`. In memory only, dropped with the
/// screen; never read again behind the screen's back.
final staffReportProvider = FutureProvider.autoDispose
    .family<StaffReportDetail, ({String uid, String targetKey})>(
      (ref, key) =>
          ref.watch(staffReportRepositoryProvider).detail(key.targetKey),
      retry: (_, _) => null,
    );
