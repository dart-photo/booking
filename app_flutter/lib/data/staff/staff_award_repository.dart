// lib/data/staff/staff_award_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_award.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/staff/staff_paths.dart';

/// The award queue (S23.07).
abstract interface class StaffAwardRepository {
  /// The ids of every award that waits, the oldest first.
  Future<List<String>> pending();

  Future<StaffAward> award(String id);

  /// [note] goes to the photographer; none when approving. Not safe to repeat
  /// after a lost answer: read the award first.
  Future<void> review(String id, StaffAwardAction action, {String? note});
}

class HttpStaffAwardRepository implements StaffAwardRepository {
  const HttpStaffAwardRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<String>> pending() async {
    // An award may move to the next page while the pages are read.
    final ids = <String>{};
    String? after;
    do {
      final page = StaffJson(
        await _api.get(
          StaffPaths.awards,
          query: {'tab': 'pending', 'limit': '100', 'after': ?after},
        ),
      );
      ids.addAll(page.list('items', (row) => StaffJson(row).str('id')));
      after = page.optStr('next');
    } while (after != null);
    return [...ids];
  }

  @override
  Future<StaffAward> award(String id) async =>
      StaffAward.fromJson(await _api.get(StaffPaths.award(id)));

  @override
  Future<void> review(String id, StaffAwardAction action, {String? note}) =>
      _api.post(StaffPaths.awardReview(id), {
        'action': action.code,
        if (action != StaffAwardAction.approve) 'note': ?note,
      });
}

final staffAwardRepositoryProvider = Provider<StaffAwardRepository>(
  (ref) => HttpStaffAwardRepository(ref.watch(apiClientProvider)),
);
