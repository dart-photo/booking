// lib/data/offline_queue/queue_runner.dart
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';

/// The result of [QueueRunner.runOnce].
sealed class SyncRun {
  const SyncRun();
}

/// Another run was in progress; nothing was done.
final class SyncBusy extends SyncRun {
  const SyncBusy();
}

final class SyncDone extends SyncRun {
  const SyncDone({required this.sent, required this.pending});

  /// Items that reached their last step in this run.
  final int sent;

  /// Items still to send after it.
  final int pending;
}

/// What a pass does after an item: count it as sent, go on with the next
/// one, or end the pass (no network, or the whole queue is paused).
enum QueueOutcome { sent, next, stop }

/// Sends the items of a [FolderQueueStore] one at a time, oldest first.
/// Runs only while the app is open: on [start], on every app resume, every
/// tick while an item is due, and on [poke]. A subclass says how one item
/// is sent ([process]).
abstract class QueueRunner<T extends QueueEntry> {
  QueueRunner({
    required this._store,
    required this._label,
    this.now = DateTime.now,
    this._resumes = const Stream.empty(),
    this._tick = const Duration(seconds: 30),
  });

  final FolderQueueStore<T> _store;

  /// Names the queue in debug messages.
  final String _label;

  @protected
  final DateTime Function() now;
  final Stream<void> _resumes;
  final Duration _tick;

  bool _running = false;
  final _runningChanges = StreamController<bool>.broadcast();
  String? _uid;
  Timer? _timer;
  StreamSubscription<void>? _resumeSub;
  bool _again = false;

  /// Whether a pass is in progress.
  @protected
  bool get running => _running;

  @protected
  Stream<bool> get runningChanges => _runningChanges.stream;

  /// Sends [item], persisting every sub-step. [item] comes from a snapshot
  /// taken when the pass began: read it again before the first call. The
  /// implementation handles its own failures; an exception ends the pass.
  @protected
  Future<QueueOutcome> process(String uid, T item);

  /// Whether [item] counts in [SyncDone.pending].
  @protected
  bool isPending(T item) => item.isQueued;

  /// One pass over the due items of [uid]; [SyncBusy] when a pass is
  /// already running. Errors of the queue store propagate.
  Future<SyncRun> runOnce(String uid) async {
    if (_running) return const SyncBusy();
    _setRunning(true);
    try {
      var sent = 0;
      for (final item in await _store.list(uid)) {
        if (!item.isQueued) continue;
        if (item.nextAttemptAt.isAfter(now())) {
          // A network backoff holds the items behind it; a wait without a
          // failed attempt lets them go.
          if (item.attempts > 0) break;
          continue;
        }
        final outcome = await process(uid, item);
        if (outcome == QueueOutcome.sent) sent++;
        if (outcome == QueueOutcome.stop) break;
      }
      final left = await _store.list(uid);
      return SyncDone(sent: sent, pending: left.where(isPending).length);
    } finally {
      _setRunning(false);
      if (_again) {
        _again = false;
        poke();
      }
    }
  }

  /// Watches app resumes and runs every tick while an item of [uid] is due;
  /// also runs now.
  void start(String uid) {
    stop();
    _uid = uid;
    _resumeSub = _resumes.listen((_) => poke());
    _timer = Timer.periodic(_tick, (_) => _onTick());
    poke();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    unawaited(_resumeSub?.cancel());
    _resumeSub = null;
    _uid = null;
    _again = false;
  }

  /// Runs now (after an enqueue, on "Gửi lại"); a run in progress is
  /// followed by another one.
  void poke() {
    final uid = _uid;
    if (uid == null) return;
    if (_running) {
      _again = true;
      return;
    }
    unawaited(_safeRun(uid));
  }

  void _setRunning(bool value) {
    _running = value;
    _runningChanges.add(value);
  }

  Future<void> _onTick() async {
    final uid = _uid;
    if (uid == null || _running) return;
    try {
      final at = now();
      final due = (await _store.list(uid))
          .any((i) => i.isQueued && !i.nextAttemptAt.isAfter(at));
      if (due && _uid == uid) await _safeRun(uid);
    } on Object catch (e) {
      debugPrint('$_label tick: $e');
    }
  }

  Future<void> _safeRun(String uid) async {
    try {
      await runOnce(uid);
    } on Object catch (e) {
      debugPrint('$_label run: $e');
    }
  }
}
