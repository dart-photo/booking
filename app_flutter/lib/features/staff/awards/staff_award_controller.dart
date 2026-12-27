// lib/features/staff/awards/staff_award_controller.dart
import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_award.dart';
import 'package:photobooking/data/staff/staff_award_repository.dart';
import 'package:photobooking/data/staff/staff_error.dart';

/// What a decision came to.
enum StaffAwardOutcome {
  /// It went through.
  done,

  /// Someone else decided first, or the award is gone.
  handledElsewhere,

  /// The award is the staff member's own.
  own,

  /// The server says it never arrived: the user may try again.
  notSent,

  /// Not known yet: the next try reads the award before it sends anything.
  unconfirmed,

  /// Refused; the award is still on screen.
  failed;

  /// The walk has moved on to the next award.
  bool get movedOn => this == done || this == handledElsewhere || this == own;
}

/// [action] is the decision the outcome is about: after a lost answer, that
/// may be an earlier one than the user just made.
typedef StaffAwardAnswer = ({
  StaffAwardOutcome outcome,
  StaffAwardAction action,
  Object? error,
});

@immutable
class StaffAwardReviewState {
  const StaffAwardReviewState({
    this.queue,
    this.index = 0,
    this.award,
    this.error,
    this.busy = false,
    this.proofSeen = false,
    this.unconfirmed,
  });

  /// The ids of the walk, null until they are read.
  final List<String>? queue;
  final int index;

  /// The award on screen, null while it loads.
  final StaffAward? award;

  /// The last failed read, or a decision whose answer was lost.
  final Object? error;
  final bool busy;

  /// A proof was opened, or the user approves without one.
  final bool proofSeen;

  /// A decision that may or may not have arrived.
  final StaffAwardAction? unconfirmed;

  bool get finished => queue != null && index >= queue!.length;
  String? get currentId => queue?.elementAtOrNull(index);

  /// [error] and [unconfirmed] are always replaced.
  StaffAwardReviewState _with({
    StaffAward? award,
    bool? busy,
    bool? proofSeen,
    required Object? error,
    required StaffAwardAction? unconfirmed,
  }) => StaffAwardReviewState(
    queue: queue,
    index: index,
    award: award ?? this.award,
    error: error,
    busy: busy ?? this.busy,
    proofSeen: proofSeen ?? this.proofSeen,
    unconfirmed: unconfirmed,
  );
}

/// The walk of S23.07: from the award that waits longest to the last, without
/// going back to a list. In memory only and dropped with the screen.
class StaffAwardController extends Notifier<StaffAwardReviewState> {
  StaffAwardController(this._uid);

  final String _uid;
  bool _loading = false;

  StaffAwardRepository get _repo => ref.read(staffAwardRepositoryProvider);

  @override
  StaffAwardReviewState build() => const StaffAwardReviewState();

  /// Reads what is missing: the queue, then the award on screen.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    try {
      if (state.queue == null) {
        final queue = await _repo.pending();
        if (!ref.mounted) return;
        state = StaffAwardReviewState(queue: queue);
      }
      while (state.award == null) {
        final id = state.currentId;
        if (id == null) return;
        try {
          final award = await _repo.award(id);
          if (!ref.mounted) return;
          state = state._with(award: award, error: null, unconfirmed: null);
        } on Object catch (e) {
          if (!ref.mounted) return;
          if (staffFailureOf(e) != StaffFailure.handledElsewhere) rethrow;
          // Withdrawn since the queue was read.
          state = StaffAwardReviewState(
            queue: state.queue,
            index: state.index + 1,
          );
        }
      }
    } on Object catch (e) {
      if (ref.mounted) state = state._with(error: e, unconfirmed: null);
    } finally {
      _loading = false;
    }
  }

  void markProofSeen() => state = state._with(
    proofSeen: true,
    error: state.error,
    unconfirmed: state.unconfirmed,
  );

  /// Leaves the award on screen undecided.
  void next() {
    if (!state.busy) _advance();
  }

  void _advance() {
    state = StaffAwardReviewState(queue: state.queue, index: state.index + 1);
    unawaited(load());
  }

  /// Null when nothing was started. The review has no idempotency key, so a
  /// lost answer is looked up on the award, never sent again by itself.
  Future<StaffAwardAnswer?> decide(
    StaffAwardAction action, {
    String? note,
  }) async {
    final id = state.award?.id;
    if (id == null || state.busy) return null;
    final earlier = state.unconfirmed;
    state = state._with(busy: true, error: null, unconfirmed: earlier);

    if (earlier != null) {
      final answer = await _lookUp(id, earlier);
      if (answer.outcome != StaffAwardOutcome.notSent || !ref.mounted) {
        return answer;
      }
      state = state._with(busy: true, error: null, unconfirmed: null);
    }
    try {
      await _repo.review(id, action, note: note);
    } on Object catch (e) {
      if (!ref.mounted) {
        return (outcome: StaffAwardOutcome.failed, action: action, error: e);
      }
      if (_answerLost(e)) return _lookUp(id, action);
      return switch (e) {
        ApiException(code: 'permission_denied') => _close(
          StaffAwardOutcome.own,
          action,
        ),
        _ when staffFailureOf(e) == StaffFailure.handledElsewhere => _close(
          StaffAwardOutcome.handledElsewhere,
          action,
        ),
        _ => _keep(StaffAwardOutcome.failed, action, error: e),
      };
    }
    return _close(StaffAwardOutcome.done, action);
  }

  /// Whether the server may have stored the review all the same.
  static bool _answerLost(Object e) =>
      staffFailureOf(e) == StaffFailure.offline ||
      e is ApiException &&
          (e.status >= 500 || e.code == ApiException.malformed);

  /// Asks the award whether [action] arrived.
  Future<StaffAwardAnswer> _lookUp(String id, StaffAwardAction action) async {
    try {
      final award = await _repo.award(id);
      if (award.status == StaffAwardStatus.pending) {
        return _keep(StaffAwardOutcome.notSent, action, award: award);
      }
      final ours = award.status == action.result && award.reviewedBy == _uid;
      return _close(
        ours ? StaffAwardOutcome.done : StaffAwardOutcome.handledElsewhere,
        action,
      );
    } on Object catch (e) {
      return staffFailureOf(e) == StaffFailure.handledElsewhere
          ? _close(StaffAwardOutcome.handledElsewhere, action)
          : _keep(
              StaffAwardOutcome.unconfirmed,
              action,
              error: e,
              unconfirmed: action,
            );
    }
  }

  StaffAwardAnswer _close(StaffAwardOutcome outcome, StaffAwardAction action) {
    if (ref.mounted) _advance();
    return (outcome: outcome, action: action, error: null);
  }

  StaffAwardAnswer _keep(
    StaffAwardOutcome outcome,
    StaffAwardAction action, {
    StaffAward? award,
    Object? error,
    StaffAwardAction? unconfirmed,
  }) {
    if (ref.mounted) {
      final offline =
          error != null && staffFailureOf(error) == StaffFailure.offline;
      state = state._with(
        award: award,
        busy: false,
        error: offline ? error : null,
        unconfirmed: unconfirmed,
      );
    }
    return (outcome: outcome, action: action, error: error);
  }
}

/// Keyed by the signed-in user, who also tells whether a decision was theirs.
final staffAwardReviewProvider = NotifierProvider.autoDispose
    .family<StaffAwardController, StaffAwardReviewState, String>(
      StaffAwardController.new,
    );
