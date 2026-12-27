// lib/data/spot_walks/queue/walk_sync_engine.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:photobooking/core/vn_time.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';
import 'package:photobooking/data/offline_queue/backoff.dart';
import 'package:photobooking/data/offline_queue/photo_upload.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/offline_queue/queue_runner.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';

Future<bool> _nothingToSync(String uid) async => true;

double _defaultRandom() => math.Random().nextDouble();

/// The user deleted the walk while it was being sent.
class _Gone implements Exception {
  const _Gone();
}

/// Somebody else (or nobody) is signed in: a call now would carry their token.
class _NotOwner implements Exception {
  const _NotOwner();
}

/// Sends the walks the user asked to send: the photo, then the walk, one item
/// at a time, oldest first. The request is kept on disk and carries the item's
/// `clientId`, so sending it again after a lost answer makes no second walk.
/// Items nobody asked to send are never touched.
class WalkSyncEngine extends QueueRunner<WalkItem> {
  WalkSyncEngine({
    required this._walks,
    required this._files,
    required WalkQueueStore store,
    required this._currentUser,
    this._consentSynced = _nothingToSync,
    super.now,
    this._random = _defaultRandom,
    super.resumes,
    super.tick,
  }) : _store = store,
       super(store: store, label: 'walk queue');

  final SpotWalksRepository _walks;
  final QueueFileApi _files;
  final WalkQueueStore _store;
  final AuthUser? Function() _currentUser;

  /// Whether the server has the latest answer of a uid to collecting walks;
  /// tries to send it first. No walk goes before it.
  final Future<bool> Function(String uid) _consentSynced;
  final double Function() _random;

  /// The user pressed "Gửi" on [item], confirming that the place is public.
  /// What they trimmed is gone from the phone before anything is sent. Does
  /// nothing for a walk that is gone or already on its way; throws an
  /// [ArgumentError] when the trims leave no walk.
  Future<void> sendWalk(WalkItem item) async {
    if (await _store.enqueue(item, now: now())) poke();
  }

  /// After a sign-in: the walks of [uid] the end of a session stopped are
  /// sent again.
  Future<void> resume(String uid) async {
    for (final item in await _store.list(uid)) {
      if (item.state != WalkItemState.pausedAuth) continue;
      await _store.update(
        item.copyWith(
          state: WalkItemState.queued,
          attempts: 0,
          nextAttemptAt: now(),
          clearLastError: true,
        ),
      );
    }
    poke();
  }

  @override
  Future<QueueOutcome> process(String uid, WalkItem item) async {
    try {
      return await _send(uid, item.clientId);
    } on _Gone {
      return QueueOutcome.next;
    } on _NotOwner {
      return QueueOutcome.stop;
    }
  }

  Future<QueueOutcome> _send(String uid, String id) async {
    // The pass works from a snapshot; the item may have changed since.
    var item = await _store.read(id);
    if (item == null || !item.isQueued) return QueueOutcome.next;

    Future<void> save(WalkItem next) async {
      if (!await _store.update(next)) throw const _Gone();
      item = next;
    }

    void checkOwner() {
      if (_currentUser()?.uid != uid) throw const _NotOwner();
    }

    /// Saves the result of a successful call (clears the failure counters).
    Future<void> ok(WalkItem next) =>
        save(next.copyWith(attempts: 0, clearLastError: true));

    Future<QueueOutcome> needsFix(QueueError error) async {
      await save(
        item!.copyWith(state: WalkItemState.needsFix, lastError: error),
      );
      return QueueOutcome.next;
    }

    try {
      checkOwner();
      if (!await _consentSynced(uid)) {
        // Waits like a walk without a network.
        throw const ApiException(0, ApiException.network);
      }
      final photo = item!.photo;
      if (item!.step == WalkItemStep.photo) {
        if (photo != null) {
          await uploadQueuedPhoto(
            api: _OwnerFiles(_files, checkOwner),
            purpose: ImagePurpose.spotPhoto,
            clientId: id,
            photo: photo,
            file: _store.photoFile(item!, photo),
            save: (next) => ok(item!.copyWith(photo: next)),
            now: now,
          );
        }
        await ok(item!.copyWith(step: WalkItemStep.submit));
      }
      final body = await _store.body(id, (track) => _bodyOf(item!, track));
      if (body == null) return QueueOutcome.next;
      checkOwner();
      await _walks.submit(body, clientId: id);
      await _store.remove(id);
      return QueueOutcome.sent;
    } on QueueFix catch (f) {
      return needsFix(f.error);
    } on ApiException catch (e) {
      return _failed(uid, item!, e, save, needsFix);
    } on Object catch (e) {
      if (e is! FormatException &&
          e is! TypeError &&
          e is! StateError &&
          e is! ArgumentError) {
        rethrow;
      }
      // An unreadable walk must not block the ones behind it. Only the type
      // is logged: the message may quote the track.
      debugPrint('walk queue item $id: ${e.runtimeType}');
      return needsFix(const QueueError('client_error'));
    }
  }

  Future<QueueOutcome> _failed(
    String uid,
    WalkItem item,
    ApiException e,
    Future<void> Function(WalkItem) save,
    Future<QueueOutcome> Function(QueueError) needsFix,
  ) async {
    if (e.status == 401) {
      await save(
        item.copyWith(
          state: WalkItemState.pausedAuth,
          lastError: QueueError(e.code),
        ),
      );
      for (final other in await _store.list(uid)) {
        if (other.isQueued) {
          await _store.update(other.copyWith(state: WalkItemState.pausedAuth));
        }
      }
      return QueueOutcome.stop;
    }
    if (e.status == 429 && e.code == 'limit_exceeded') {
      // No attempts: a wait with some would hold the items behind it.
      await save(
        item.copyWith(
          attempts: 0,
          nextAttemptAt: _tomorrow(now()),
          lastError: QueueError(e.code),
        ),
      );
      return QueueOutcome.next;
    }
    // An unreadable success (200 `malformed`) may be a captive portal, so the
    // walk is kept and sent again: the server dedups it.
    final serverDown = e.status == 0 || e.status == 429 || e.status >= 500;
    final retry =
        serverDown ||
        e.status < 300 ||
        (e.status == 409 && e.code == 'conflict');
    if (!retry) return needsFix(QueueError(e.code, field: e.field));
    final attempts = item.attempts + 1;
    await save(
      item.copyWith(
        attempts: attempts,
        nextAttemptAt: now().add(nextDelay(attempts, _random())),
        lastError: QueueError(e.code),
      ),
    );
    // Only this walk is refused, so the ones behind it still get their turn.
    return serverDown ? QueueOutcome.stop : QueueOutcome.next;
  }
}

/// 00:05 of the next day in Vietnam, when the server counts from zero again.
DateTime _tomorrow(DateTime now) {
  final vn = toVn(now);
  return fromVnWallClock(DateTime.utc(vn.year, vn.month, vn.day + 1, 0, 5));
}

/// The `POST /v1/spot-walks` body of [item].
Map<String, Object?> _bodyOf(WalkItem item, WalkTrack track) => {
  'clientId': item.clientId,
  'kind': item.kind.code,
  if (item.kind == SpotWalkKind.newSpot) ...{
    'name': ?item.name,
    if (item.description case final d? when d.isNotEmpty) 'description': d,
    'areaCode': ?item.areaCode,
  } else
    'targetSpotId': ?item.targetSpotId,
  'coverFileId': ?item.photo?.fileId,
  'publicPlace': true,
  ...walkTrackBody(track),
};

/// Checks who is signed in right before each call.
class _OwnerFiles implements QueueFileApi {
  const _OwnerFiles(this._api, this._check);

  final QueueFileApi _api;
  final void Function() _check;

  @override
  Future<FileTicket> createPhotoFile({
    required ImagePurpose purpose,
    required int sizeBytes,
    required String idempotencyKey,
  }) {
    _check();
    return _api.createPhotoFile(
      purpose: purpose,
      sizeBytes: sizeBytes,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) {
    _check();
    return _api.postToStore(ticket, jpeg);
  }

  @override
  Future<FileState> completeFile(String fileId) {
    _check();
    return _api.completeFile(fileId);
  }
}
