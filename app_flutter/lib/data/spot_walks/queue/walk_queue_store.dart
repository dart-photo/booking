// lib/data/spot_walks/queue/walk_queue_store.dart
import 'dart:convert';
import 'dart:io';

import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';

/// The walks kept on this phone, `<root>/spot_walks/<clientId>/`: `item.json`,
/// `track.jsonl`, the photo, and once it was first sent `body.json`, the
/// request a retry repeats byte for byte.
class WalkQueueStore extends FolderQueueStore<WalkItem> {
  WalkQueueStore(super.root)
    : super(folder: 'spot_walks', fromJson: WalkItem.fromJson);

  File photoFile(WalkItem item, QueuedPhoto p) =>
      _file(item.clientId, p.fileName);

  Future<WalkTrack?> track(String clientId) =>
      WalkTrackFile.read(_track(clientId));

  /// Keeps what the user typed or trimmed so far. The state and the photo on
  /// disk stay what they are, whatever [item] says. False, with nothing written,
  /// when the walk is gone or not waiting for the user.
  Future<bool> saveDraft(WalkItem item) => serial(() async {
    final stored = await readInStep(item.clientId);
    if (stored == null || !stored.state.isEditable) return false;
    await write(
      item.copyWith(
        state: stored.state,
        photo: stored.photo,
        clearPhoto: stored.photo == null,
      ),
    );
    return true;
  });

  /// Copies [jpeg] into the walk as its cover, in place of the one before.
  /// Each cover takes the next `n`: the upload's idempotency key is made of
  /// it, so the server never answers the file of an older cover. The file name
  /// carries it too, so a kill half-way never pairs one photo with the upload
  /// of another. Null when the walk is gone or not waiting for the user.
  Future<QueuedPhoto?> setCover(
    String clientId,
    File jpeg, {
    required DateTime now,
  }) => serial(() async {
    final stored = await readInStep(clientId);
    if (stored == null || !stored.state.isEditable) return null;
    final old = stored.photo;
    final n = old == null ? 0 : old.n + 1;
    final photo = QueuedPhoto(
      n: n,
      fileName: 'cover-$n.jpg',
      sizeBytes: await jpeg.length(),
      capturedAt: now,
    );
    await jpeg.copy(photoFile(stored, photo).path);
    await write(stored.copyWith(photo: photo));
    if (old != null) {
      try {
        await photoFile(stored, old).delete();
      } on FileSystemException {
        // It goes with the folder.
      }
    }
    return photo;
  });

  /// Queues [item] as the user edited it: its trims are cut off the track on
  /// disk for good and the old request is dropped. False, with nothing
  /// changed, when it is gone or not waiting for the user. Throws an
  /// [ArgumentError] when the trims leave no walk.
  ///
  /// `item.json` comes last: a kill before it leaves an item that was not
  /// sent, never one that is sent with what the user cut off.
  Future<bool> enqueue(WalkItem item, {required DateTime now}) =>
      serial(() async {
        final id = item.clientId;
        final stored = (await readInStep(id))?.state;
        if (stored == null || !stored.isEditable) return false;
        final full = await track(id);
        final kept = full == null
            ? null
            : trimWalk(full, headM: item.trimHeadM, tailM: item.trimTailM);
        if (kept == null || kept.points.length < 2) {
          throw ArgumentError('the walk has no track left to send');
        }
        await WalkTrackFile(_track(id)).replace(kept);
        final body = _body(id);
        if (body.existsSync()) await body.delete();
        await write(
          item.copyWith(
            state: WalkItemState.queued,
            step: WalkItemStep.photo,
            lengthM: kept.lengthM,
            trimHeadM: 0,
            trimTailM: 0,
            attempts: 0,
            nextAttemptAt: now,
            clearLastError: true,
          ),
        );
        return true;
      });

  /// The request of [clientId], made by [build] the first time and read back
  /// afterwards. Null when the item is gone.
  Future<Map<String, Object?>?> body(
    String clientId,
    Map<String, Object?> Function(WalkTrack track) build,
  ) => serial(() async {
    if (await readInStep(clientId) == null) return null;
    final file = _body(clientId);
    if (!file.existsSync()) {
      final walk = await track(clientId);
      if (walk == null) throw StateError('the walk has no track');
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(build(walk)), flush: true);
      await tmp.rename(file.path);
    }
    return jsonDecode(await file.readAsString()) as Map<String, Object?>;
  });

  File _track(String clientId) => _file(clientId, 'track.jsonl');
  File _body(String clientId) => _file(clientId, 'body.json');
  File _file(String clientId, String name) =>
      File('${folderOf(clientId).path}/$name');
}
