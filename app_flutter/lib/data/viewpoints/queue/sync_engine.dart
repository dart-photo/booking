// lib/data/viewpoints/queue/sync_engine.dart
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/viewpoints/queue/backoff.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// Why the whole queue of a user is waiting.
enum QueuePause { auth, mfa, forbidden }

/// What S29.10 and the queue badge show.
@immutable
class SyncStatus {
  const SyncStatus({
    required this.pending,
    required this.needsFix,
    required this.running,
    this.pause,
    this.waitingPhotos = false,
  });

  /// Items still to send (queued or paused).
  final int pending;
  final int needsFix;
  final bool running;
  final QueuePause? pause;

  /// An item waits for the server to finish processing its photos.
  final bool waitingPhotos;

  @override
  bool operator ==(Object other) =>
      other is SyncStatus &&
      other.pending == pending &&
      other.needsFix == needsFix &&
      other.running == running &&
      other.pause == pause &&
      other.waitingPhotos == waitingPhotos;

  @override
  int get hashCode =>
      Object.hash(pending, needsFix, running, pause, waitingPhotos);

  @override
  String toString() =>
      'SyncStatus(pending: $pending, needsFix: $needsFix, running: $running, '
      'pause: $pause, waitingPhotos: $waitingPhotos)';
}

/// Whether [i] still waits to be sent (not a local draft, not refused).
bool isPendingItem(QueueItem i) =>
    i.state != QueueState.localOnly && i.state != QueueState.needsFix;

/// What S29.10 and the queue badge show for [items]; the one rule of the
/// engine's `status` stream and of the list, which needs no engine to draw.
SyncStatus syncStatusOf(List<QueueItem> items, {required bool running}) {
  QueuePause? pause;
  for (final i in items) {
    final p = switch (i.state) {
      QueueState.pausedForbidden => QueuePause.forbidden,
      QueueState.pausedMfa => QueuePause.mfa,
      QueueState.pausedAuth => QueuePause.auth,
      _ => null,
    };
    if (p != null && (pause == null || p.index > pause.index)) {
      pause = p;
    }
  }
  return SyncStatus(
    pending: items.where(isPendingItem).length,
    needsFix: items.where((i) => i.state == QueueState.needsFix).length,
    running: running,
    pause: pause,
    waitingPhotos: items.any(
      (i) =>
          i.state == QueueState.queued &&
          i.step == QueueStep.submit &&
          i.notReadyCount > 0,
    ),
  );
}

/// The result of [ViewpointSyncEngine.runOnce].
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

double _defaultRandom() => math.Random().nextDouble();

/// A presign is valid 600 s; older than this it is not worth trying.
const _presignFresh = Duration(seconds: 540);

/// An item-level problem the collector has to fix.
class _Fix implements Exception {
  const _Fix(this.error);
  final QueueError error;
}

/// The collector deleted the item while it was being sent.
class _Gone implements Exception {
  const _Gone();
}

/// A store or processing hiccup that is retried with the backoff.
const _retry = ApiException(0, 'retry');

enum _Outcome { sent, next, stop }

/// The item being worked on; every change goes to disk before the next call.
class _Job {
  _Job(this.item, this._store, this._now);
  QueueItem item;
  final ViewpointQueueStore _store;
  final DateTime Function() _now;

  /// Saves the result of a successful call (clears the failure counters).
  Future<void> ok(QueueItem next) =>
      save(next.copyWith(attempts: 0, clearLastError: true));

  Future<void> save(QueueItem next) async {
    item = next.copyWith(updatedAt: _now());
    if (!await _store.update(item)) throw const _Gone();
  }

  Future<void> photo(int i, QueuedPhoto p) =>
      ok(item.copyWith(photos: [...item.photos]..[i] = p));
}

/// Sends the offline capture queue: photos, then create (or PATCH), then
/// submit, one item at a time, oldest first, persisting after every
/// sub-step so a killed app resumes where it stopped. The create carries
/// the item's `clientId` in its body and as `Idempotency-Key`, so a replay
/// answers the stored row (be#77 R5). Runs only while the app is open:
/// on [start], on every app resume, every [tick] while an item is due, and
/// on [poke].
class ViewpointSyncEngine {
  ViewpointSyncEngine({
    required this._api,
    required this._store,
    required this._currentUser,
    this._now = DateTime.now,
    this._random = _defaultRandom,
    this._resumes = const Stream.empty(),
    this._tick = const Duration(seconds: 30),
  });

  final StaffViewpointsRepository _api;
  final ViewpointQueueStore _store;
  final AuthUser? Function() _currentUser;
  final DateTime Function() _now;
  final double Function() _random;
  final Stream<void> _resumes;
  final Duration _tick;

  bool _running = false;
  final _runningChanges = StreamController<bool>.broadcast();
  final Set<String> _profiled = {};
  String? _uid;
  Timer? _timer;
  StreamSubscription<void>? _resumeSub;
  bool _again = false;

  /// One pass over the due items of [uid]; [SyncBusy] when a pass is
  /// already running. Errors of the queue store propagate.
  Future<SyncRun> runOnce(String uid) async {
    if (_running) return const SyncBusy();
    _setRunning(true);
    try {
      var sent = 0;
      for (final item in await _store.list(uid)) {
        if (item.state != QueueState.queued) continue;
        if (item.nextAttemptAt.isAfter(_now())) {
          // A network backoff holds the items behind it; a not_ready wait
          // (no failed attempt) lets them go.
          if (item.attempts > 0) break;
          continue;
        }
        final outcome = await _process(uid, _Job(item, _store, _now));
        if (outcome == _Outcome.sent) sent++;
        if (outcome == _Outcome.stop) break;
      }
      final left = await _store.list(uid);
      return SyncDone(sent: sent, pending: left.where(isPendingItem).length);
    } finally {
      _setRunning(false);
      if (_again) {
        _again = false;
        poke();
      }
    }
  }

  /// Watches app resumes and runs every [tick] while an item of [uid] is
  /// due; also runs now.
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

  /// After a successful sign-in, step-up or role refresh: items paused for
  /// auth, MFA or a lost role are queued again and sent (a role that is
  /// still missing pauses them again on the first call).
  Future<void> resume(String uid) async {
    for (final item in await _store.list(uid)) {
      if (item.state == QueueState.pausedAuth ||
          item.state == QueueState.pausedMfa ||
          item.state == QueueState.pausedForbidden) {
        await _store.update(
          item.copyWith(
            state: QueueState.queued,
            attempts: 0,
            nextAttemptAt: _now(),
            clearLastError: true,
            updatedAt: _now(),
          ),
        );
      }
    }
    poke();
  }

  Stream<SyncStatus> status(String uid) {
    late StreamController<SyncStatus> out;
    StreamSubscription<List<QueueItem>>? items;
    StreamSubscription<bool>? running;
    List<QueueItem>? last;
    void emit() {
      final l = last;
      if (l != null && !out.isClosed) {
        out.add(syncStatusOf(l, running: _running));
      }
    }

    out = StreamController<SyncStatus>(
      onListen: () {
        items = _store.watch(uid).listen((l) {
          last = l;
          emit();
        });
        running = _runningChanges.stream.listen((_) => emit());
      },
      onCancel: () async {
        await items?.cancel();
        await running?.cancel();
      },
    );
    return out.stream;
  }

  void _setRunning(bool value) {
    _running = value;
    _runningChanges.add(value);
  }

  Future<void> _onTick() async {
    final uid = _uid;
    if (uid == null || _running) return;
    try {
      final now = _now();
      final due = (await _store.list(uid)).any(
        (i) => i.state == QueueState.queued && !i.nextAttemptAt.isAfter(now),
      );
      if (due && _uid == uid) await _safeRun(uid);
    } on Object catch (e) {
      debugPrint('viewpoint queue tick: $e');
    }
  }

  Future<void> _safeRun(String uid) async {
    try {
      await runOnce(uid);
    } on Object catch (e) {
      debugPrint('viewpoint queue run: $e');
    }
  }

  Future<_Outcome> _process(String uid, _Job job) async {
    try {
      // The pass works from a snapshot: an item deleted (or paused, or
      // edited) since then is read again before any call is made for it.
      final fresh = await _store.read(job.item.clientId);
      if (fresh == null || fresh.state != QueueState.queued) {
        return _Outcome.next;
      }
      job.item = fresh;
      if (!_profiled.contains(uid)) {
        final user = _currentUser();
        if (user == null || user.uid != uid) {
          throw const ApiException(401, ApiException.unauthenticated);
        }
        await _api.ensureProfile(user);
        _profiled.add(uid);
      }
      while (true) {
        switch (job.item.step) {
          case QueueStep.photos:
            await _photos(job);
          case QueueStep.create:
            await _create(job);
          case QueueStep.patch:
            await _patch(job);
          case QueueStep.submit:
            if (!await _submit(job)) return _Outcome.next;
          case QueueStep.done:
            await _store.remove(job.item.clientId);
            return _Outcome.sent;
        }
      }
    } on _Gone {
      return _Outcome.next;
    } on _Fix catch (f) {
      return _fixed(job, f.error);
    } on ApiException catch (e) {
      return _failOrGone(uid, job, e);
    } on Object catch (e) {
      if (e is! FormatException &&
          e is! TypeError &&
          e is! StateError &&
          e is! ArgumentError) {
        rethrow;
      }
      // A corrupt item (e.g. a frozen body that no longer parses) must not
      // block the queue behind it.
      debugPrint('viewpoint queue item ${job.item.clientId}: $e');
      return _fixed(job, const QueueError('client_error'));
    }
  }

  Future<_Outcome> _fixed(_Job job, QueueError error) async {
    try {
      await _needsFix(job, error);
    } on _Gone {
      // Deleted meanwhile.
    }
    return _Outcome.next;
  }

  Future<_Outcome> _failOrGone(String uid, _Job job, ApiException e) async {
    try {
      return await _fail(uid, job, e);
    } on _Gone {
      return _Outcome.next;
    }
  }

  Future<void> _photos(_Job job) async {
    for (var i = 0; i < job.item.photos.length; i++) {
      var p = job.item.photos[i];
      if (p.completed) continue;
      final fix = QueueError('photo_failed', field: 'photos.${p.n}');

      // Killed after the store POST: the object may already be there.
      if (p.fileId != null && !p.uploaded) {
        final state = await _complete(p.fileId!);
        if (state == FileState.failed) throw _Fix(fix);
        if (state == FileState.processing || state == FileState.ready) {
          await job.photo(i, p.copyWith(uploaded: true, completed: true));
          continue;
        }
      }

      if (!p.uploaded) await _upload(job, i, fix);

      p = job.item.photos[i];
      final state = await _complete(p.fileId!);
      switch (state) {
        case FileState.processing || FileState.ready:
          await job.photo(i, p.copyWith(completed: true));
        case FileState.failed:
          throw _Fix(fix);
        case FileState.pending || null:
          throw _retry;
      }
    }
    await job.ok(
      job.item.copyWith(
        step: job.item.viewpointId == null ? QueueStep.create : QueueStep.patch,
      ),
    );
  }

  /// Presign (or replay the presign of the current key) and POST the file.
  /// A 403 from the store (expired) takes the next key once.
  Future<void> _upload(_Job job, int i, QueueError fix) async {
    var retried = false;
    while (true) {
      var p = job.item.photos[i];
      final presigned = p.presignedAt;
      if (p.fileId != null &&
          (presigned == null || _now().difference(presigned) > _presignFresh)) {
        await job.photo(
          i,
          p.copyWith(clearFileId: true, fileAttempt: p.fileAttempt + 1),
        );
        p = job.item.photos[i];
      }
      final ticket = await _api.createPhotoFile(
        sizeBytes: p.sizeBytes,
        idempotencyKey: '${job.item.clientId}-p${p.n}-${p.fileAttempt}',
      );
      if (p.fileId != ticket.fileId) {
        await job.photo(
          i,
          p.copyWith(fileId: ticket.fileId, presignedAt: _now()),
        );
        p = job.item.photos[i];
      }
      final int status;
      try {
        status = await _api.postToStore(ticket, _store.photoFile(job.item, p));
      } on FileSystemException {
        throw _Fix(QueueError('photo_missing', field: 'photos.${p.n}'));
      }
      if (status >= 200 && status < 300) {
        await job.photo(i, p.copyWith(uploaded: true));
        return;
      }
      if (status == 403 && !retried) {
        retried = true;
        await job.photo(
          i,
          p.copyWith(clearFileId: true, fileAttempt: p.fileAttempt + 1),
        );
        continue;
      }
      if (status == 403 || status == 429 || status >= 500) throw _retry;
      throw _Fix(fix);
    }
  }

  /// `complete`; null while the object is not in the store (422 not_ready).
  Future<FileState?> _complete(String fileId) async {
    try {
      return await _api.completeFile(fileId);
    } on ApiException catch (e) {
      if (e.code == 'not_ready') return null;
      rethrow;
    }
  }

  Future<void> _create(_Job job) async {
    var body = job.item.frozenBody;
    if (body == null) {
      body = createViewpointBody(
        job.item.fields,
        job.item.photoRefs,
        clientId: job.item.clientId,
      );
      await job.save(job.item.copyWith(frozenBody: body));
    }
    StaffViewpoint row;
    try {
      row = await _api.create(
        job.item.spotId,
        ViewpointFields.fromJson(body),
        _refsOf(body['photos']),
        clientId: job.item.clientId,
      );
    } on ApiException catch (e) {
      if (e.status != 409 || e.code != 'conflict') rethrow;
      row =
          await _find(
            job.item.spotId,
            (r) => r.clientId == job.item.clientId,
          ) ??
          (throw _retry);
    }
    await job.ok(
      job.item.copyWith(
        viewpointId: row.id,
        version: row.version,
        step: job.item.submit ? QueueStep.submit : QueueStep.done,
      ),
    );
  }

  Future<void> _patch(_Job job) async {
    final row = await _api.update(
      job.item.viewpointId!,
      job.item.fields,
      job.item.photoRefs,
      version: job.item.version!,
    );
    await job.ok(
      job.item.copyWith(
        version: row.version,
        step: job.item.submit ? QueueStep.submit : QueueStep.done,
      ),
    );
  }

  /// False when the photos are still processing (the item waits, the next
  /// one runs).
  Future<bool> _submit(_Job job) async {
    final id = job.item.viewpointId!;
    try {
      final row = await _api.submit(id);
      await job.ok(
        job.item.copyWith(version: row.version, step: QueueStep.done),
      );
      return true;
    } on ApiException catch (e) {
      if (e.code == 'not_ready') {
        final count = job.item.notReadyCount + 1;
        await job.save(
          job.item.copyWith(
            notReadyCount: count,
            nextAttemptAt: _now().add(nextDelay(count, _random())),
          ),
        );
        return false;
      }
      if (e.status != 409 || e.code != 'conflict') rethrow;
      // Already submitted (a lost reply), reviewed, or edited elsewhere.
      final row = await _find(job.item.spotId, (r) => r.id == id);
      switch (row?.status) {
        case ViewpointStatus.submitted || ViewpointStatus.approved:
          await job.ok(job.item.copyWith(step: QueueStep.done));
          return true;
        case ViewpointStatus.rejected || ViewpointStatus.archived:
          throw _Fix(QueueError(row!.status.name));
        case ViewpointStatus.draft:
          throw _retry;
        case null:
          throw const _Fix(QueueError('not_found'));
      }
    }
  }

  Future<StaffViewpoint?> _find(
    String spotId,
    bool Function(StaffViewpoint) test,
  ) async {
    String? after;
    do {
      final page = await _api.listSpot(spotId, after: after);
      for (final r in page.items) {
        if (test(r)) return r;
      }
      after = page.next;
    } while (after != null);
    return null;
  }

  Future<void> _needsFix(_Job job, QueueError error) =>
      job.save(job.item.copyWith(state: QueueState.needsFix, lastError: error));

  Future<_Outcome> _fail(String uid, _Job job, ApiException e) async {
    final pause = switch (e) {
      ApiException(status: 401) ||
      ApiException(code: ApiException.unauthenticated) => QueueState.pausedAuth,
      ApiException(code: 'mfa_required') => QueueState.pausedMfa,
      ApiException(code: 'staff_forbidden') => QueueState.pausedForbidden,
      _ => null,
    };
    if (pause != null) {
      await job.save(
        job.item.copyWith(state: pause, lastError: QueueError(e.code)),
      );
      for (final other in await _store.list(uid)) {
        if (other.state == QueueState.queued) {
          await _store.update(other.copyWith(state: pause, updatedAt: _now()));
        }
      }
      return _Outcome.stop;
    }
    if (e.status == 0 || e.status == 429 || e.status >= 500) {
      final attempts = job.item.attempts + 1;
      await job.save(
        job.item.copyWith(
          attempts: attempts,
          nextAttemptAt: _now().add(nextDelay(attempts, _random())),
          lastError: QueueError(e.code),
        ),
      );
      return _Outcome.stop;
    }
    await _needsFix(job, QueueError(e.code, field: e.field));
    return _Outcome.next;
  }
}

List<PhotoRef> _refsOf(Object? photos) => [
  for (final p in (photos as List? ?? const []))
    PhotoRef(
      fileId: (p as Map)['fileId']! as String,
      headingDeg: (p['headingDeg'] as num?)?.toInt(),
      capturedAt: DateTime.parse(p['capturedAt']! as String).toUtc(),
    ),
];
