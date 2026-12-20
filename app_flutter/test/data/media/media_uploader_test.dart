import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

const _img = PickedImage(path: '/tmp/a.jpg', name: 'a.jpg');

void main() {
  test(
    'a successful upload reports progress and ends with one done event',
    () async {
      final up = FakeMediaUploader();
      final events = await up
          .upload(
            _img,
            storagePath: 'posts/u1/p1/a.jpg',
            purpose: ImagePurpose.portfolio,
          )
          .toList();
      expect(
        events
            .where((e) => !e.isDone)
            .every((e) => e.fraction >= 0 && e.fraction <= 1),
        isTrue,
      );
      expect(events.where((e) => e.isDone), hasLength(1));
      expect(events.last.isDone, isTrue);
      expect(events.last.media!.storagePath, 'posts/u1/p1/a.jpg');
      expect(events.last.media!.url, startsWith('https://'));
      expect(up.uploaded, ['posts/u1/p1/a.jpg']);
      expect(up.uploadCalls, 1);
    },
  );

  test('a failing image gives a stream error after some progress and stores nothing', () async {
    final up = FakeMediaUploader()..failNames.add('a.jpg');
    final seen = <UploadEvent>[];
    await expectLater(
      up
          .upload(
            _img,
            storagePath: 'posts/u1/p1/a.jpg',
            purpose: ImagePurpose.portfolio,
          )
          .map((e) {
            seen.add(e);
            return e;
          })
          .drain<void>(),
      throwsStateError,
    );
    expect(seen, isNotEmpty);
    expect(seen.any((e) => e.isDone), isFalse);
    expect(up.uploaded, isEmpty);
  });

  test('the fake records each path\'s purpose', () async {
    final up = FakeMediaUploader();
    await up
        .upload(
          _img,
          storagePath: 'avatars/u1/a.jpg',
          purpose: ImagePurpose.avatar,
        )
        .drain<void>();
    await up
        .upload(
          _img,
          storagePath: 'chats/c1/u1/b.jpg',
          purpose: ImagePurpose.chat,
        )
        .drain<void>();
    expect(up.purposes, {
      'avatars/u1/a.jpg': ImagePurpose.avatar,
      'chats/c1/u1/b.jpg': ImagePurpose.chat,
    });
  });

  test('delete removes the object, is idempotent, and is recorded', () async {
    final up = FakeMediaUploader();
    await up
        .upload(
          _img,
          storagePath: 'posts/u1/p1/a.jpg',
          purpose: ImagePurpose.portfolio,
        )
        .drain<void>();
    await up.delete('posts/u1/p1/a.jpg');
    await up.delete('posts/u1/p1/a.jpg');
    expect(up.uploaded, isEmpty);
    expect(up.deleted, ['posts/u1/p1/a.jpg', 'posts/u1/p1/a.jpg']);
  });

  test('the fake records the most uploads open at once', () async {
    final up = FakeMediaUploader();
    await up
        .upload(_img, storagePath: 'a', purpose: ImagePurpose.portfolio)
        .drain<void>();
    await up
        .upload(_img, storagePath: 'b', purpose: ImagePurpose.portfolio)
        .drain<void>();
    expect(up.maxConcurrent, 1);
    await Future.wait([
      up
          .upload(_img, storagePath: 'c', purpose: ImagePurpose.portfolio)
          .drain<void>(),
      up
          .upload(_img, storagePath: 'd', purpose: ImagePurpose.portfolio)
          .drain<void>(),
    ]);
    expect(up.maxConcurrent, 2);
  });

  test('flutter_image_compress is imported only by the native compressor', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where(
          (f) =>
              f.readAsStringSync().contains('package:flutter_image_compress/'),
        )
        .map((f) => f.path)
        .toList();
    expect(offenders, ['lib/data/media/native_image_compressor.dart']);
  });
}
