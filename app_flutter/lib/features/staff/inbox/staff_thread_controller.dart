// lib/features/staff/inbox/staff_thread_controller.dart
import 'dart:async';

import 'package:flutter/widgets.dart' show StringCharacters, immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/data/staff/staff_support_repository.dart';

enum StaffReplyStatus { sending, sent, failed }

/// A reply of this phone that the thread does not show yet.
@immutable
class StaffReply {
  const StaffReply({
    required this.id,
    required this.body,
    this.status = StaffReplyStatus.sending,
  });

  /// Message id and idempotency key, the same for every try.
  final String id;
  final String body;
  final StaffReplyStatus status;
}

/// What the signed-in staff member may do in the thread.
enum StaffThreadMode {
  /// Nobody handles it: take it first.
  unclaimed,

  /// Reply. A closed help thread opens again with the reply.
  mine,

  /// A colleague handles it: read only.
  others,

  /// A dispute thread that closed with its dispute.
  ended,
}

@immutable
class StaffThreadState {
  const StaffThreadState({
    this.detail,
    this.replies = const [],
    this.error,
    this.busy = false,
    this.unsure = false,
    this.lostRace = false,
    this.readAt,
  });

  /// Null until the first answer.
  final StaffThreadDetail? detail;

  /// Oldest first.
  final List<StaffReply> replies;

  /// The last failed read, or an action the server was not reached for. Null
  /// once a read succeeds.
  final Object? error;

  /// Taking, releasing or closing right now.
  final bool busy;

  /// Such an action failed, and the thread was not read since: it may have
  /// gone through all the same.
  final bool unsure;

  /// Someone else took the thread just before this user did.
  final bool lostRace;

  /// UTC.
  final DateTime? readAt;

  bool get offline =>
      error != null && staffFailureOf(error!) == StaffFailure.offline;

  /// Whether the buttons that change something are on.
  bool get canWrite => detail != null && !busy && !unsure && !offline;

  StaffThreadMode? modeFor(String uid) {
    final thread = detail?.thread;
    return switch (thread) {
      null => null,
      _ when lostRace && thread.assigneeId == null => StaffThreadMode.others,
      _ when !thread.open && thread.isDispute => StaffThreadMode.ended,
      _ when thread.assigneeId == uid => StaffThreadMode.mine,
      _ when thread.assigneeId != null => StaffThreadMode.others,
      // A closed thread cannot be taken, only opened again by a reply.
      _ => thread.open ? StaffThreadMode.unclaimed : StaffThreadMode.mine,
    };
  }

  StaffThreadState _copy({
    StaffThreadDetail? detail,
    List<StaffReply>? replies,
    Object? error,
    bool? busy,
    bool? unsure,
    bool? lostRace,
  }) => StaffThreadState(
    detail: detail ?? this.detail,
    replies: replies ?? this.replies,
    error: error ?? this.error,
    busy: busy ?? this.busy,
    unsure: unsure ?? this.unsure,
    lostRace: lostRace ?? this.lostRace,
    readAt: readAt,
  );
}

/// One support thread, read by the staff user of the key. In memory only and
/// dropped with the screen.
///
/// The actions answer with the error, or null when they went through or were
/// not allowed to start; the screen passes it to `handleStaffFailure`.
class StaffThreadController extends Notifier<StaffThreadState> {
  StaffThreadController(this._key);

  final StaffThreadKey _key;
  Future<void>? _reading;

  /// Goes up after every write: a read that began before it may still carry
  /// the state from before, so its answer is not used.
  int _writes = 0;

  StaffSupportRepository get _repo => ref.read(staffSupportRepositoryProvider);

  @override
  StaffThreadState build() => const StaffThreadState();

  /// Reads what is new. One request at a time.
  Future<void> refresh() =>
      _reading ??= _read().whenComplete(() => _reading = null);

  Future<void> _read() async {
    while (true) {
      final writes = _writes;
      try {
        final detail = await _newest();
        if (!ref.mounted) return;
        if (writes != _writes) continue;
        final here = {for (final m in detail.messages) m.id};
        state = StaffThreadState(
          detail: detail,
          replies: [
            for (final r in state.replies)
              if (!here.contains(r.id)) r,
          ],
          busy: state.busy,
          lostRace:
              state.lostRace &&
              detail.thread.assigneeId != null &&
              detail.thread.assigneeId != _key.uid,
          readAt: ref.read(clockProvider)(),
        );
        return;
      } on Object catch (e) {
        if (!ref.mounted) return;
        if (writes != _writes) continue;
        state = switch (staffFailureOf(e)) {
          // Nothing stays on screen that the user may no longer read.
          StaffFailure.forbidden ||
          StaffFailure.handledElsewhere => StaffThreadState(error: e),
          _ => state._copy(error: e),
        };
        return;
      }
    }
  }

  /// What is here, followed by everything created since.
  Future<StaffThreadDetail> _newest() async {
    var known = state.detail;
    while (true) {
      final since = known?.messages.lastOrNull?.createdAt;
      final answer = await _repo.thread(_key.threadId, since: since);
      known = known?.followedBy(answer) ?? answer;
      final last = answer.messages.lastOrNull?.createdAt;
      final more =
          since != null &&
          last != null &&
          last.isAfter(since) &&
          answer.messages.length >= staffThreadPageSize;
      if (!more || !ref.mounted) return known;
    }
  }

  /// Takes the thread, only while nobody has it.
  Future<Object?> claim(String? myName) => _change(
    () => _repo.assign(_key.threadId, assigneeId: _key.uid, expected: null),
    (detail) => detail.heldBy(_key.uid, myName),
    racing: true,
  );

  Future<Object?> release() => _change(
    () => _repo.assign(_key.threadId, assigneeId: null, expected: _key.uid),
    (detail) => detail.heldBy(null, null),
    racing: true,
  );

  Future<Object?> close(String reason) => _change(
    () => _repo.close(_key.threadId, reason: reason),
    (detail) => detail.nowOpen(false),
  );

  Future<Object?> _change(
    Future<void> Function() send,
    StaffThreadDetail Function(StaffThreadDetail) result, {
    bool racing = false,
  }) async {
    if (!state.canWrite) return null;
    state = state._copy(busy: true);
    Object? error;
    try {
      await send();
    } on Object catch (e) {
      error = e;
    }
    if (!ref.mounted) return error;
    _writes++;
    if (error == null) {
      state = state._copy(
        busy: false,
        detail: result(state.detail!),
        lostRace: false,
      );
      unawaited(refresh());
      return null;
    }
    final failure = staffFailureOf(error);
    state = state._copy(
      busy: false,
      // The button stays off until the thread was read again.
      unsure: true,
      lostRace: racing && failure == StaffFailure.handledElsewhere,
      error: failure == StaffFailure.offline ? error : null,
    );
    if (failure != StaffFailure.locked) await refresh();
    return error;
  }

  /// Sends [body] to the customer; false when it may not be sent now.
  bool canReply(String body) {
    final length = body.trim().characters.length;
    return length > 0 &&
        length <= staffMessageMax &&
        state.canWrite &&
        state.modeFor(_key.uid) == StaffThreadMode.mine;
  }

  Future<Object?> reply(String body) async {
    if (!canReply(body)) return null;
    final reply = StaffReply(id: newUlid(), body: body.trim());
    state = state._copy(replies: [...state.replies, reply]);
    return _deliver(reply);
  }

  /// Sends a failed reply again, under its first id. Allowed while offline:
  /// it cannot make a second message, and it is how to find out.
  Future<Object?> retry(String id) async {
    final reply = state.replies.where((r) => r.id == id).firstOrNull;
    if (reply?.status != StaffReplyStatus.failed ||
        state.modeFor(_key.uid) != StaffThreadMode.mine) {
      return null;
    }
    _mark(id, StaffReplyStatus.sending);
    return _deliver(reply!);
  }

  Future<Object?> _deliver(StaffReply reply) async {
    Object? error;
    try {
      await _repo.reply(_key.threadId, messageId: reply.id, body: reply.body);
    } on Object catch (e) {
      error = e;
    }
    if (!ref.mounted) return error;
    _writes++;
    if (error == null) {
      _mark(reply.id, StaffReplyStatus.sent);
      state = state._copy(detail: state.detail?.nowOpen(true));
      unawaited(refresh());
      return null;
    }
    _mark(reply.id, StaffReplyStatus.failed);
    final failure = staffFailureOf(error);
    state = state._copy(
      detail: failure == StaffFailure.notEligible
          ? state.detail?.nowOpen(false)
          : null,
      error: failure == StaffFailure.offline ? error : null,
    );
    if (failure != StaffFailure.locked) unawaited(refresh());
    return error;
  }

  void _mark(String id, StaffReplyStatus status) => state = state._copy(
    replies: [
      for (final r in state.replies)
        r.id == id ? StaffReply(id: id, body: r.body, status: status) : r,
    ],
  );

  /// Adds an internal note. The caller keeps [id] for a retry of the same
  /// [body].
  Future<Object?> addNote({
    required String id,
    required String body,
    required String? myName,
  }) async {
    if (!state.canWrite || state.modeFor(_key.uid) == StaffThreadMode.others) {
      return null;
    }
    Object? error;
    try {
      await _repo.addNote(_key.threadId, noteId: id, body: body);
    } on Object catch (e) {
      error = e;
    }
    if (!ref.mounted) return error;
    _writes++;
    final offline =
        error != null && staffFailureOf(error) == StaffFailure.offline;
    state = state._copy(
      detail: error != null
          ? null
          : state.detail?.withNote(
              StaffNote(
                id: id,
                authorName: myName,
                body: body,
                createdAt: ref.read(clockProvider)(),
              ),
            ),
      error: offline ? error : null,
    );
    if (error == null || offline) unawaited(refresh());
    return error;
  }
}

/// Keyed by user, so one account never shows another's threads.
typedef StaffThreadKey = ({String uid, String threadId});

final staffThreadProvider = NotifierProvider.autoDispose
    .family<StaffThreadController, StaffThreadState, StaffThreadKey>(
      StaffThreadController.new,
    );
