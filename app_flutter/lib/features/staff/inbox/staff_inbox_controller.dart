// lib/features/staff/inbox/staff_inbox_controller.dart
import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/data/staff/staff_support_repository.dart';

@immutable
class StaffInboxState {
  const StaffInboxState({
    this.filter = StaffInboxFilter.awaiting,
    this.rows,
    this.next,
    this.counts,
    this.error,
    this.readAt,
  });

  final StaffInboxFilter filter;

  /// Null until the first page of [filter] is here.
  final List<StaffThread>? rows;

  /// The `after` of the next page; null when every row is here.
  final String? next;

  /// Null until the server counted; the last answer when it later fails.
  final StaffSupportCounts? counts;

  /// The last failed request, null once one succeeds. [rows] stay.
  final Object? error;

  /// UTC, when [rows] were read.
  final DateTime? readAt;
}

/// The conversations of one staff user, one tab at a time. In memory only and
/// dropped with the screen.
class StaffInboxController extends Notifier<StaffInboxState> {
  StaffInboxController(this._key);

  final StaffInboxKey _key;

  /// Requests run one after the other, so a refresh and a next page cannot
  /// overwrite each other.
  Future<void> _tail = Future.value();
  int _generation = 0;
  int _pages = 1;
  bool _loadingMore = false;

  @override
  StaffInboxState build() => const StaffInboxState();

  void show(StaffInboxFilter filter) {
    if (filter == state.filter) return;
    // Answers of the previous tab are dropped, and not waited for.
    _generation++;
    _tail = Future.value();
    _pages = 1;
    _loadingMore = false;
    state = StaffInboxState(filter: filter, counts: state.counts);
    unawaited(refresh());
  }

  /// Reads again every page that is on screen, and the counts.
  Future<void> refresh() => _queue(() async {
    final generation = _generation;
    final repo = ref.read(staffSupportRepositoryProvider);
    final counting = _counts(repo);
    try {
      final rows = <StaffThread>[];
      String? next;
      for (var page = 0; page < _pages; page++) {
        final answer = await _page(repo, after: next);
        if (!_current(generation)) return;
        rows.addAll(answer.items);
        next = answer.next;
        if (next == null) break;
      }
      final counts = await counting;
      if (!_current(generation)) return;
      state = StaffInboxState(
        filter: state.filter,
        rows: _once(rows),
        next: next,
        counts: counts ?? state.counts,
        readAt: ref.read(clockProvider)(),
      );
    } on Object catch (e) {
      if (_current(generation)) _fail(e);
    }
  });

  /// The next page, after the rows already here.
  Future<void> loadMore() {
    if (_loadingMore || state.next == null) return Future.value();
    _loadingMore = true;
    final generation = _generation;
    return _queue(() async {
      try {
        final after = state.next;
        if (!_current(generation) || after == null) return;
        final answer = await _page(
          ref.read(staffSupportRepositoryProvider),
          after: after,
        );
        if (!_current(generation)) return;
        _pages++;
        state = StaffInboxState(
          filter: state.filter,
          rows: _once([...?state.rows, ...answer.items]),
          next: answer.next,
          counts: state.counts,
          readAt: state.readAt,
        );
      } on Object catch (e) {
        if (_current(generation)) _fail(e);
      } finally {
        if (_current(generation)) _loadingMore = false;
      }
    });
  }

  bool _current(int generation) => ref.mounted && generation == _generation;

  Future<void> _queue(Future<void> Function() request) =>
      _tail = _tail.then((_) => ref.mounted ? request() : null);

  Future<StaffThreadPage> _page(
    StaffSupportRepository repo, {
    required String? after,
  }) => repo.threads(state.filter, helpOnly: _key.helpOnly, after: after);

  /// A tab without its number is no reason to hide the list.
  Future<StaffSupportCounts?> _counts(StaffSupportRepository repo) async {
    try {
      return await repo.counts();
    } on Object {
      return null;
    }
  }

  void _fail(Object error) {
    // Nothing stays on screen that the user may no longer read.
    final refused = staffFailureOf(error) == StaffFailure.forbidden;
    state = StaffInboxState(
      filter: state.filter,
      rows: refused ? null : state.rows,
      next: refused ? null : state.next,
      counts: state.counts,
      error: error,
      readAt: state.readAt,
    );
  }

  /// A thread that moved between two pages is in both.
  static List<StaffThread> _once(List<StaffThread> rows) {
    final ids = <String>{};
    return [
      for (final row in rows)
        if (ids.add(row.id)) row,
    ];
  }
}

/// Keyed by user, so one account never shows another's conversations.
typedef StaffInboxKey = ({String uid, bool helpOnly});

final staffInboxProvider = NotifierProvider.autoDispose
    .family<StaffInboxController, StaffInboxState, StaffInboxKey>(
      StaffInboxController.new,
    );
