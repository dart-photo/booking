// lib/data/offline_queue/photo_upload.dart
import 'dart:io';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';

/// A presign is valid 600 s; older than this it is not worth trying.
const _presignFresh = Duration(seconds: 540);

/// A store or processing hiccup that is retried with the backoff.
const queueRetry = ApiException(0, 'retry');

/// An item-level problem the user has to fix; the item is not retried.
class QueueFix implements Exception {
  const QueueFix(this.error);
  final QueueError error;
}

/// Presign → POST → complete for one photo, calling [save] after every
/// sub-step so a killed app resumes where it stopped. Answers the completed
/// photo (also when it already was). Throws [QueueFix] `photo_missing` or
/// `photo_failed` (field `photos.<n>`), [queueRetry], or the [ApiException]
/// of a call; whatever [save] throws ends the upload.
Future<QueuedPhoto> uploadQueuedPhoto({
  required QueueFileApi api,
  required ImagePurpose purpose,
  required String clientId,
  required QueuedPhoto photo,
  required File file,
  required Future<void> Function(QueuedPhoto) save,
  required DateTime Function() now,
}) async {
  if (photo.completed) return photo;
  var p = photo;
  Future<void> keep(QueuedPhoto next) async {
    await save(next);
    p = next;
  }

  final failed = QueueFix(QueueError('photo_failed', field: 'photos.${p.n}'));

  // Killed after the store POST: the object may already be there.
  if (p.fileId != null && !p.uploaded) {
    switch (await _complete(api, p.fileId!)) {
      case FileState.failed:
        throw failed;
      case FileState.processing || FileState.ready:
        await keep(p.copyWith(uploaded: true, completed: true));
        return p;
      case FileState.pending || null:
        break;
    }
  }

  // Presign (or replay the presign of the current key) and POST the file.
  // A 403 from the store (expired) takes the next key once.
  var retried = false;
  while (!p.uploaded) {
    final presigned = p.presignedAt;
    if (p.fileId != null &&
        (presigned == null || now().difference(presigned) > _presignFresh)) {
      await keep(p.copyWith(clearFileId: true, fileAttempt: p.fileAttempt + 1));
    }
    final ticket = await api.createPhotoFile(
      purpose: purpose,
      sizeBytes: p.sizeBytes,
      idempotencyKey: '$clientId-p${p.n}-${p.fileAttempt}',
    );
    if (p.fileId != ticket.fileId) {
      await keep(p.copyWith(fileId: ticket.fileId, presignedAt: now()));
    }
    final int status;
    try {
      status = await api.postToStore(ticket, file);
    } on FileSystemException {
      throw QueueFix(QueueError('photo_missing', field: 'photos.${p.n}'));
    }
    if (status >= 200 && status < 300) {
      await keep(p.copyWith(uploaded: true));
    } else if (status == 403 && !retried) {
      retried = true;
      await keep(p.copyWith(clearFileId: true, fileAttempt: p.fileAttempt + 1));
    } else if (status == 403 || status == 429 || status >= 500) {
      throw queueRetry;
    } else {
      throw failed;
    }
  }

  switch (await _complete(api, p.fileId!)) {
    case FileState.processing || FileState.ready:
      await keep(p.copyWith(completed: true));
      return p;
    case FileState.failed:
      throw failed;
    case FileState.pending || null:
      throw queueRetry;
  }
}

/// `complete`; null while the object is not in the store (422 not_ready).
Future<FileState?> _complete(QueueFileApi api, String fileId) async {
  try {
    return await api.completeFile(fileId);
  } on ApiException catch (e) {
    if (e.code == 'not_ready') return null;
    rethrow;
  }
}
