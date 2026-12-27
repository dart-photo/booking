// test/data/offline_queue/photo_upload_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';
import 'package:photobooking/data/offline_queue/photo_upload.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';

import 'fake_entry.dart';

/// Answers from lists; the last completion answer repeats.
class _Api implements QueueFileApi {
  final log = <String>[];
  final purposes = <ImagePurpose>[];
  final storeStatuses = <int>[];
  List<Object> completions = [FileState.ready];

  @override
  Future<FileTicket> createPhotoFile({
    required ImagePurpose purpose,
    required int sizeBytes,
    required String idempotencyKey,
  }) async {
    log.add('presign $idempotencyKey');
    purposes.add(purpose);
    return FileTicket(
      fileId: 'f-$idempotencyKey',
      url: Uri.parse('https://store.fake/up'),
      fields: const {},
    );
  }

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) async {
    log.add('post ${ticket.fileId}');
    await jpeg.length();
    return storeStatuses.isEmpty ? 204 : storeStatuses.removeAt(0);
  }

  @override
  Future<FileState> completeFile(String fileId) async {
    log.add('complete $fileId');
    final a = completions.length > 1
        ? completions.removeAt(0)
        : completions.single;
    if (a is FileState) return a;
    throw a;
  }
}

const _notReady = ApiException(422, 'not_ready');

Matcher _fix(String code) => throwsA(
  isA<QueueFix>().having(
    (f) => f.error,
    'error',
    QueueError(code, field: 'photos.2'),
  ),
);

void main() {
  late Directory dir;
  late File file;
  late _Api api;
  late List<QueuedPhoto> saved;
  final photo = QueuedPhoto(
    n: 2,
    fileName: 'p2.jpg',
    sizeBytes: 3,
    capturedAt: t0,
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('photo_upload_');
    file = File('${dir.path}/p2.jpg')..writeAsBytesSync([1, 2, 3]);
    api = _Api();
    saved = [];
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<QueuedPhoto> upload(QueuedPhoto p, {DateTime? now}) =>
      uploadQueuedPhoto(
        api: api,
        purpose: ImagePurpose.viewpointPhoto,
        clientId: 'c1',
        photo: p,
        file: file,
        save: (next) async => saved.add(next),
        now: () => now ?? t0,
      );

  test('presign, POST, complete; saved after each sub-step', () async {
    final done = await upload(photo);
    expect(api.log, [
      'presign c1-p2-0',
      'post f-c1-p2-0',
      'complete f-c1-p2-0',
    ]);
    expect(api.purposes, [ImagePurpose.viewpointPhoto]);
    final presigned = photo.copyWith(fileId: 'f-c1-p2-0', presignedAt: t0);
    expect(saved, [
      presigned,
      presigned.copyWith(uploaded: true),
      presigned.copyWith(uploaded: true, completed: true),
    ]);
    expect(done, saved.last);
  });

  test('a completed photo makes no call', () async {
    final p = photo.copyWith(fileId: 'f', uploaded: true, completed: true);
    expect(await upload(p), p);
    expect(api.log, isEmpty);
    expect(saved, isEmpty);
  });

  test('an uploaded photo only completes', () async {
    final done = await upload(photo.copyWith(fileId: 'f', uploaded: true));
    expect(api.log, ['complete f']);
    expect(done.completed, isTrue);
  });

  test('killed after the POST: complete finds the object, no second '
      'POST', () async {
    final done = await upload(photo.copyWith(fileId: 'f', presignedAt: t0));
    expect(api.log, ['complete f']);
    expect(done.uploaded && done.completed, isTrue);
  });

  group('a presign that was never used', () {
    final p = photo.copyWith(
      fileId: 'f-c1-p2-4',
      fileAttempt: 4,
      presignedAt: t0,
    );
    setUp(() => api.completions = [_notReady, FileState.processing]);

    test('is replayed with the same key up to 540 s', () async {
      await upload(p, now: t0.add(const Duration(seconds: 540)));
      expect(api.log, [
        'complete f-c1-p2-4',
        'presign c1-p2-4',
        'post f-c1-p2-4',
        'complete f-c1-p2-4',
      ]);
    });

    test('takes the next key when older', () async {
      final now = t0.add(const Duration(seconds: 541));
      final done = await upload(p, now: now);
      expect(api.log.skip(1), [
        'presign c1-p2-5',
        'post f-c1-p2-5',
        'complete f-c1-p2-5',
      ]);
      expect(done.fileAttempt, 5);
      expect(done.presignedAt, now);
    });
  });

  test('a store 403 asks for a new presign exactly once', () async {
    api.storeStatuses.add(403);
    await upload(photo);
    expect(api.log.where((l) => l.startsWith('presign')), [
      'presign c1-p2-0',
      'presign c1-p2-1',
    ]);

    api.log.clear();
    api.storeStatuses.addAll([403, 403]);
    await expectLater(upload(photo), throwsA(queueRetry));
    expect(api.log.where((l) => l.startsWith('presign')), hasLength(2));
  });

  test('a store 429 or 5xx is retried later, another 4xx is '
      'photo_failed', () async {
    for (final status in [429, 500, 503]) {
      api.storeStatuses.add(status);
      await expectLater(upload(photo), throwsA(queueRetry), reason: '$status');
    }
    api.storeStatuses.add(400);
    await expectLater(upload(photo), _fix('photo_failed'));
  });

  test('a missing file is photo_missing', () async {
    file.deleteSync();
    await expectLater(upload(photo), _fix('photo_missing'));
  });

  test('a failed file is photo_failed, fresh or after a kill', () async {
    api.completions = [FileState.failed];
    await expectLater(upload(photo), _fix('photo_failed'));
    await expectLater(
      upload(photo.copyWith(fileId: 'f', presignedAt: t0)),
      _fix('photo_failed'),
    );
  });

  test('an object the server does not see yet is retried later', () async {
    api.completions = [_notReady];
    await expectLater(upload(photo), throwsA(queueRetry));
    api.completions = [FileState.pending];
    await expectLater(upload(photo), throwsA(queueRetry));
  });

  test('another API error passes through', () async {
    const denied = ApiException(401, 'unauthenticated');
    api.completions = [denied];
    await expectLater(upload(photo), throwsA(denied));
  });

  test('when save throws (item deleted) no further call is made', () async {
    final gone = Exception('gone');
    await expectLater(
      uploadQueuedPhoto(
        api: api,
        purpose: ImagePurpose.viewpointPhoto,
        clientId: 'c1',
        photo: photo,
        file: file,
        save: (_) async => throw gone,
        now: () => t0,
      ),
      throwsA(gone),
    );
    expect(api.log, ['presign c1-p2-0']);
  });
}
