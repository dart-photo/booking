// lib/data/viewpoints/queue/sync_engine.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/offline_queue/backoff.dart';
import 'package:photobooking/data/offline_queue/photo_upload.dart';
import 'package:photobooking/data/offline_queue/queue_runner.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

export 'package:photobooking/data/offline_queue/queue_runner.dart'
    show SyncBusy, SyncDone, SyncRun;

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

double _defaultRandom() => math.Random().nextDouble();

/// The collector deleted the item while it was being sent.
class _Gone implements Exception {
  const _Gone();
}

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
class ViewpointSyncEngine extends QueueRunner<QueueItem> {
  ViewpointSyncEngine({
    required this._api,
    required ViewpointQueueStore store,
    required this._currentUser,
    super.now,
    this._random = _defaultRandom,
    super.resumes,
    super.tick,
  }) : _store = store,
       super(store: store, label: 'viewpoint queue');

  final StaffViewpointsRepository _api;
  final ViewpointQueueStore _store;
  final AuthUser? Function() _currentUser;
  final double Function() _random;
  final Set<String> _profiled = {};

  /// Paused items still count: they are sent after a [resume].
  @override
  bool isPending(QueueItem item) => isPendingItem(item);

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
            nextAttemptAt: now(),
            clearLastError: true,
            updatedAt: now(),
          ),
        );
      }
    }
    poke();
  }

  Stream<SyncStatus> status(String uid) {
    late StreamController<SyncStatus> out;
    StreamSubscription<List<QueueItem>>? items;
    StreamSubscription<bool>? runs;
    List<QueueItem>? last;
    void emit() {
      final l = last;
      if (l != null && !out.isClosed) {
        out.add(syncStatusOf(l, running: running));
      }
    }

    out = StreamController<SyncStatus>(
      onListen: () {
        items = _store.watch(uid).listen((l) {
          last = l;
          emit();
        });
        runs = runningChanges.listen((_) => emit());
      },
      onCancel: () async {
        await items?.cancel();
        await runs?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<QueueOutcome> process(String uid, QueueItem item) async {
    final job = _Job(item, _store, now);
    try {
      // The pass works from a snapshot: an item deleted (or paused, or
      // edited) since then is read again before any call is made for it.
      final fresh = await _store.read(job.item.clientId);
      if (fresh == null || fresh.state != QueueState.queued) {
        return QueueOutcome.next;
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
            if (!await _submit(job)) return QueueOutcome.next;
          case QueueStep.done:
            await _store.remove(job.item.clientId);
            return QueueOutcome.sent;
        }
      }
    } on _Gone {
      return QueueOutcome.next;
    } on QueueFix catch (f) {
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

  Future<QueueOutcome> _fixed(_Job job, QueueError error) async {
    try {
      await _needsFix(job, error);
    } on _Gone {
      // Deleted meanwhile.
    }
    return QueueOutcome.next;
  }

  Future<QueueOutcome> _failOrGone(String uid, _Job job, ApiException e) async {
    try {
      return await _fail(uid, job, e);
    } on _Gone {
      return QueueOutcome.next;
    }
  }

  Future<void> _photos(_Job job) async {
    for (var i = 0; i < job.item.photos.length; i++) {
      final p = job.item.photos[i];
      if (p.completed) continue;
      await uploadQueuedPhoto(
        api: _api,
        purpose: ImagePurpose.viewpointPhoto,
        clientId: job.item.clientId,
        photo: p,
        file: _store.photoFile(job.item, p),
        save: (next) => job.photo(i, next),
        now: now,
      );
    }
    await job.ok(
      job.item.copyWith(
        step: job.item.viewpointId == null ? QueueStep.create : QueueStep.patch,
      ),
    );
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
          (throw queueRetry);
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
            nextAttemptAt: now().add(nextDelay(count, _random())),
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
          throw QueueFix(QueueError(row!.status.name));
        case ViewpointStatus.draft:
          throw queueRetry;
        case null:
          throw const QueueFix(QueueError('not_found'));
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

  Future<QueueOutcome> _fail(String uid, _Job job, ApiException e) async {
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
          await _store.update(other.copyWith(state: pause, updatedAt: now()));
        }
      }
      return QueueOutcome.stop;
    }
    if (e.status == 0 || e.status == 429 || e.status >= 500) {
      final attempts = job.item.attempts + 1;
      await job.save(
        job.item.copyWith(
          attempts: attempts,
          nextAttemptAt: now().add(nextDelay(attempts, _random())),
          lastError: QueueError(e.code),
        ),
      );
      return QueueOutcome.stop;
    }
    await _needsFix(job, QueueError(e.code, field: e.field));
    return QueueOutcome.next;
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
