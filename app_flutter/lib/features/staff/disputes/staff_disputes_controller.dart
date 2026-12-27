// lib/features/staff/disputes/staff_disputes_controller.dart
import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/staff_dispute.dart';
import 'package:photobooking/data/staff/staff_dispute_repository.dart';
import 'package:photobooking/data/staff/staff_error.dart';

@immutable
class StaffDisputesState {
  const StaffDisputesState({
    this.tab = StaffDisputeTab.open,
    this.rows,
    this.next,
    this.openCount,
    this.error,
    this.readAt,
  });

  final StaffDisputeTab tab;

  /// Null until the first page of [tab] is here.
  final List<StaffDispute>? rows;

  /// The `after` of the next page; null when every row is here.
  final String? next;

  /// Null until the server counted; the last answer when it later fails.
  final int? openCount;

  /// The last failed request, null once one succeeds. [rows] stay.
  final Object? error;

  /// UTC, when [rows] were read.
  final DateTime? readAt;
}

/// The disputes one staff user sees, one tab at a time. In memory only and
/// dropped with the screen.
class StaffDisputesController extends Notifier<StaffDisputesState> {
  /// Requests run one after the other, so a refresh and a next page cannot
  /// overwrite each other.
  Future<void> _tail = Future.value();
  int _generation = 0;
  int _pages = 1;
  bool _loadingMore = false;

  StaffDisputeRepository get _repo => ref.read(staffDisputeRepositoryProvider);

  @override
  StaffDisputesState build() => const StaffDisputesState();

  void show(StaffDisputeTab tab) {
    if (tab == state.tab) return;
    // Answers of the previous tab are dropped, and not waited for.
    _generation++;
    _tail = Future.value();
    _pages = 1;
    _loadingMore = false;
    state = StaffDisputesState(tab: tab, openCount: state.openCount);
    unawaited(refresh());
  }

  /// Reads again every page that is on screen, and the count.
  Future<void> refresh() => _queue(() async {
    final generation = _generation;
    // A tab without its number is no reason to hide the list.
    final counting = _repo.openCount().then<int?>(
      (n) => n,
      onError: (Object _) => null,
    );
    try {
      final rows = <StaffDispute>[];
      String? next;
      for (var page = 0; page < _pages; page++) {
        final answer = await _repo.disputes(state.tab, after: next);
        if (!_current(generation)) return;
        rows.addAll(answer.items);
        next = answer.next;
        if (next == null) break;
      }
      final count = await counting;
      if (!_current(generation)) return;
      state = StaffDisputesState(
        tab: state.tab,
        rows: _once(rows),
        next: next,
        openCount: count ?? state.openCount,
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
        final answer = await _repo.disputes(state.tab, after: after);
        if (!_current(generation)) return;
        _pages++;
        state = StaffDisputesState(
          tab: state.tab,
          rows: _once([...?state.rows, ...answer.items]),
          next: answer.next,
          openCount: state.openCount,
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

  void _fail(Object error) {
    // Nothing stays on screen that the user may no longer read.
    final refused = staffFailureOf(error) == StaffFailure.forbidden;
    state = StaffDisputesState(
      tab: state.tab,
      rows: refused ? null : state.rows,
      next: refused ? null : state.next,
      openCount: state.openCount,
      error: error,
      readAt: state.readAt,
    );
  }

  /// A dispute that moved between two pages is in both.
  static List<StaffDispute> _once(List<StaffDispute> rows) {
    final ids = <String>{};
    return [
      for (final row in rows)
        if (ids.add(row.id)) row,
    ];
  }
}

/// Keyed by user, so one account never shows another's cases.
final staffDisputesProvider = NotifierProvider.autoDispose
    .family<StaffDisputesController, StaffDisputesState, String>(
      (_) => StaffDisputesController(),
    );
