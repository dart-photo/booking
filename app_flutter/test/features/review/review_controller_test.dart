import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_providers.dart';
import 'package:photobooking/data/review/review_repository.dart';
import 'package:photobooking/features/review/review_controller.dart';

import '../../support/fake_review_repository.dart';

void main() {
  group('ReviewController', () {
    late FakeReviewRepository fakeReviews;
    late FakeMediaUploader fakeUploader;
    late FakeImagePicker fakePicker;
    late FakeAuthRepository fakeAuth;

    ProviderContainer createContainer({FakeImagePicker? picker}) {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
          reviewRepositoryProvider.overrideWithValue(fakeReviews),
          mediaUploaderProvider.overrideWithValue(fakeUploader),
          imagePickerProvider.overrideWithValue(picker ?? fakePicker),
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AuthUser(uid: 'c1')),
          ),
        ],
      );
      final sub = container.listen(reviewControllerProvider('b1'), (_, _) {});
      addTearDown(sub.close);
      addTearDown(container.dispose);
      return container;
    }

    setUp(() {
      fakeReviews = FakeReviewRepository(currentUserId: 'c1');
      fakeUploader = FakeMediaUploader();
      fakePicker = FakeImagePicker();
      fakeAuth = FakeAuthRepository(initialUser: const AuthUser(uid: 'c1'));
    });

    test('setVerdict(tomato, 3) stores side and hits', () async {
      final container = createContainer();
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );

      controller.setVerdict(Verdict.tomato, 3);
      final state = container.read(reviewControllerProvider('b1'));
      expect(state.verdict, Verdict.tomato);
      expect(state.hits, 3);

      controller.setVerdict(null, 0);
      final cleared = container.read(reviewControllerProvider('b1'));
      expect(cleared.verdict, isNull);
      expect(cleared.hits, 0);
    });

    test('reset clears side and hits and keeps text', () async {
      final container = createContainer();
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.tomato, 4);
      controller.setText('Một nhận xét dài hơn mười ký tự');

      controller.reset();

      final state = container.read(reviewControllerProvider('b1'));
      expect(state.verdict, isNull);
      expect(state.hits, 0);
      expect(state.text, 'Một nhận xét dài hơn mười ký tự');
    });

    test('toggleReason adds and removes', () async {
      final container = createContainer();
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );

      controller.toggleReason(ReviewReason.late);
      controller.toggleReason(ReviewReason.attitude);
      expect(container.read(reviewControllerProvider('b1')).reasons, {
        ReviewReason.late,
        ReviewReason.attitude,
      });

      controller.toggleReason(ReviewReason.late);
      expect(container.read(reviewControllerProvider('b1')).reasons, {
        ReviewReason.attitude,
      });
    });

    test('missing is verdict, then reason (brick without reasons), then '
        'text (< 10)', () async {
      final container = createContainer();
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      ReviewState read() => container.read(reviewControllerProvider('b1'));

      expect(read().missing, ReviewBlock.verdict);
      expect(read().canSubmitReviewOnly, isFalse);

      controller.setVerdict(Verdict.brick, 2);
      expect(read().missing, ReviewBlock.reason);

      controller.toggleReason(ReviewReason.late);
      expect(read().missing, ReviewBlock.text);
      controller.setText('Ngắn'); // 4 chars < 10
      expect(read().missing, ReviewBlock.text);
      expect(read().canSubmitReviewOnly, isFalse);

      controller.setText('Một nhận xét dài hơn mười ký tự');
      expect(read().missing, isNull);
      expect(read().canSubmitReviewOnly, isTrue);

      controller.setVerdict(Verdict.tomato, 1); // reasons not needed
      controller.toggleReason(ReviewReason.late);
      expect(read().missing, isNull);

      controller.reset();
      expect(read().missing, ReviewBlock.verdict);
      expect(read().canSubmitReviewOnly, isFalse);
    });

    test('brick reasons survive a switch to tomato and back', () async {
      final container = createContainer();
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.brick, 3);
      controller.toggleReason(ReviewReason.late);
      controller.toggleReason(ReviewReason.slowDelivery);

      controller.setVerdict(Verdict.tomato, 1);
      controller.setVerdict(Verdict.brick, 1);

      expect(container.read(reviewControllerProvider('b1')).reasons, {
        ReviewReason.late,
        ReviewReason.slowDelivery,
      });
    });

    test(
      'submit sends verdict, hits and reasons; tomato sends no reasons',
      () async {
        final container = createContainer();
        await pumpEventQueue();
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );
        controller.setText('Một nhận xét dài hơn mười ký tự');

        controller.setVerdict(Verdict.brick, 4);
        controller.toggleReason(ReviewReason.slowDelivery);
        controller.toggleReason(ReviewReason.late);
        expect(await controller.submit(share: false), isTrue);
        var call = fakeReviews.submitCalls.single;
        expect(call['verdict'], Verdict.brick);
        expect(call['hits'], 4);
        expect(call['reasons'], [ReviewReason.late, ReviewReason.slowDelivery]);

        // A second booking-less submit: fresh container, tomato after brick.
        fakeReviews.reviews.clear();
        fakeReviews.submitCalls.clear();
        final other = createContainer();
        await pumpEventQueue();
        final c2 = other.read(reviewControllerProvider('b1').notifier);
        c2.setText('Một nhận xét dài hơn mười ký tự');
        c2.setVerdict(Verdict.brick, 2);
        c2.toggleReason(ReviewReason.late);
        c2.setVerdict(Verdict.tomato, 7);
        expect(await c2.submit(share: false), isTrue);
        call = fakeReviews.submitCalls.single;
        expect(call['verdict'], Verdict.tomato);
        expect(call['hits'], 7);
        expect(call['reasons'], isEmpty);
      },
    );

    test('the counter goes past 10, the review sends at most 10', () async {
      final container = createContainer();
      await pumpEventQueue();
      final provider = reviewControllerProvider('b1');
      final controller = container.read(provider.notifier);
      controller.setText('Một nhận xét dài hơn mười ký tự');
      controller.setVerdict(Verdict.tomato, 27);
      controller.setStudioText('Studio tư vấn rất nhanh và kỹ');
      controller.setStudioVerdict(Verdict.tomato, 14);
      expect(container.read(provider).hits, 27);
      expect(container.read(provider).studioHits, 14);
      expect(await controller.submit(share: false, studio: true), isTrue);
      final call = fakeReviews.submitCalls.single;
      expect(call['hits'], 10);
      expect((call['studio'] as StudioReviewDraft).hits, 10);
    });

    test(
      'picking photos uploads each with progress under posts/{uid}/{postId}/',
      () async {
        final picker = FakeImagePicker([
          const [
            PickedImage(path: '/tmp/1.jpg', name: '1.jpg'),
            PickedImage(path: '/tmp/2.jpg', name: '2.jpg'),
          ],
        ]);

        final container = createContainer(picker: picker);
        await pumpEventQueue();
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );

        await controller.pickPhotos();

        final state = container.read(reviewControllerProvider('b1'));
        expect(state.photos, hasLength(2));
        expect(state.postId, isNotNull);

        // Verify each storage path starts with posts/c1/{postId}/
        for (final p in state.photos) {
          expect(p.photo, isNotNull);
          expect(p.photo!.storagePath, startsWith('posts/c1/${state.postId}/'));
          expect(p.status, SharedPhotoStatus.done);
        }
        expect(fakeUploader.uploadCalls, 2);
      },
    );

    test('review share photos use the share purpose', () async {
      final picker = FakeImagePicker([
        const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
      ]);
      final container = createContainer(picker: picker);
      await pumpEventQueue();
      await container
          .read(reviewControllerProvider('b1').notifier)
          .pickPhotos();
      expect(fakeUploader.purposes, hasLength(1));
      expect(fakeUploader.purposes.values.single, ImagePurpose.share);
    });

    test('a failed tile blocks sharing but not review-only', () async {
      fakeUploader.failNames.add('fail.jpg');
      final picker = FakeImagePicker([
        const [PickedImage(path: '/tmp/fail.jpg', name: 'fail.jpg')],
      ]);

      final container = createContainer(picker: picker);
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.tomato, 1);
      controller.setText('Dịch vụ rất tốt và chuyên nghiệp');

      await controller.pickPhotos();

      final state = container.read(reviewControllerProvider('b1'));
      expect(state.photos.first.status, SharedPhotoStatus.failed);
      expect(state.canSubmitWithShare, isFalse);
      expect(state.canSubmitReviewOnly, isTrue);
    });

    test('review-only deletes uploaded files and sends no photos', () async {
      final picker = FakeImagePicker([
        const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
      ]);

      final container = createContainer(picker: picker);
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.tomato, 1);
      controller.setText('Nhận xét không gửi kèm ảnh');

      await controller.pickPhotos();
      expect(fakeUploader.uploaded, hasLength(1));

      final success = await controller.submit(share: false);
      expect(success, isTrue);

      expect(fakeReviews.submitCalls, hasLength(1));
      final call = fakeReviews.submitCalls.first;
      expect(call['photos'], isEmpty);
      expect(call['postId'], isNull);
      expect(container.read(ownPostsChangedProvider), 0, reason: 'no post');

      // Verify file deleted
      expect(fakeUploader.deleted, hasLength(1));
    });

    test('a failed review-only submit keeps the uploaded files', () async {
      final picker = FakeImagePicker([
        const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
      ]);
      final container = createContainer(picker: picker);
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.tomato, 1);
      controller.setText('Nhận xét không gửi kèm ảnh');
      await controller.pickPhotos();

      fakeReviews.nextError = ReviewErrorCode.network;
      expect(await controller.submit(share: false), isFalse);

      expect(fakeUploader.deleted, isEmpty);
      expect(fakeUploader.uploaded, hasLength(1));
      final state = container.read(reviewControllerProvider('b1'));
      expect(state.photos.single.status, SharedPhotoStatus.done);
      expect(state.error, isNotNull);
    });

    test(
      'review-only treats a conflict as success and deletes the files',
      () async {
        final picker = FakeImagePicker([
          const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
        ]);
        final container = createContainer(picker: picker);
        await pumpEventQueue();
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );
        controller.setVerdict(Verdict.tomato, 1);
        controller.setText('Nhận xét không gửi kèm ảnh');
        await controller.pickPhotos();

        fakeReviews.nextError = ReviewErrorCode.conflict;
        expect(await controller.submit(share: false), isTrue);
        expect(fakeUploader.deleted, hasLength(1));
      },
    );

    group('uploads that outlive the listener', () {
      late _ManualUploader manual;

      ProviderContainer manualContainer() {
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            reviewRepositoryProvider.overrideWithValue(fakeReviews),
            mediaUploaderProvider.overrideWithValue(manual),
            imagePickerProvider.overrideWithValue(
              FakeImagePicker([
                const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
              ]),
            ),
            authStateProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(uid: 'c1')),
            ),
          ],
        );
        container.listen(reviewControllerProvider('b1'), (_, _) {});
        addTearDown(container.dispose);
        return container;
      }

      Future<void> startUpload(ProviderContainer container) async {
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );
        controller.setVerdict(Verdict.tomato, 1);
        controller.setText('Nhận xét không gửi kèm ảnh');
        unawaited(controller.pickPhotos());
        while (manual.pending.isEmpty) {
          await Future<void>.delayed(Duration.zero);
        }
      }

      setUp(() => manual = _ManualUploader());

      test('review-only with an upload in flight: the file is deleted when it '
          'finishes after the screen is gone', () async {
        final container = manualContainer();
        await pumpEventQueue();
        await startUpload(container);
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );
        expect(
          container.read(reviewControllerProvider('b1')).photos.single.status,
          SharedPhotoStatus.uploading,
        );

        expect(await controller.submit(share: false), isTrue);
        container.dispose();

        final path = manual.pending.keys.single;
        manual.finish(path);
        await pumpEventQueue();
        expect(manual.deleted, [path]);
      });

      test('leaving the screen with an upload in flight deletes the file '
          'when it finishes', () async {
        final container = manualContainer();
        await pumpEventQueue();
        await startUpload(container);

        container.dispose();
        final path = manual.pending.keys.single;
        manual.finish(path);
        await pumpEventQueue();
        expect(manual.deleted, [path]);
      });

      test('removing a tile while it uploads deletes the file when it '
          'finishes, and progress after the removal is ignored', () async {
        final container = manualContainer();
        await pumpEventQueue();
        await startUpload(container);
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );
        final key = container
            .read(reviewControllerProvider('b1'))
            .photos
            .single
            .key;

        await controller.removePhoto(key);
        final path = manual.pending.keys.single;
        manual.progress(path, 0.5);
        manual.finish(path);
        await pumpEventQueue();

        expect(manual.deleted, [path]);
        expect(container.read(reviewControllerProvider('b1')).photos, isEmpty);
      });

      test('progress events update the tile while it is on screen', () async {
        final container = manualContainer();
        await pumpEventQueue();
        await startUpload(container);
        manual.progress(manual.pending.keys.single, 0.5);
        await pumpEventQueue();
        expect(
          container.read(reviewControllerProvider('b1')).photos.single.progress,
          0.5,
        );
      });
    });

    test(
      'leaving the screen deletes finished files that were not shared',
      () async {
        final picker = FakeImagePicker([
          const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
        ]);
        final container = createContainer(picker: picker);
        await pumpEventQueue();
        await container
            .read(reviewControllerProvider('b1').notifier)
            .pickPhotos();
        expect(fakeUploader.uploaded, hasLength(1));

        container.dispose();
        await pumpEventQueue();
        expect(fakeUploader.deleted, hasLength(1));
      },
    );

    test('files attached by a successful share are kept on leaving', () async {
      final picker = FakeImagePicker([
        const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
      ]);
      final container = createContainer(picker: picker);
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.tomato, 1);
      controller.setText('Nhận xét kèm ảnh chia sẻ');
      await controller.pickPhotos();
      expect(await controller.submit(share: true), isTrue);
      // The server created the real-shoot post: S09.01 reloads.
      expect(container.read(ownPostsChangedProvider), 1);

      container.dispose();
      await pumpEventQueue();
      expect(fakeUploader.deleted, isEmpty);
    });

    test(
      'a conflict on share means the files were not attached: deleted',
      () async {
        final picker = FakeImagePicker([
          const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
        ]);
        final container = createContainer(picker: picker);
        await pumpEventQueue();
        final controller = container.read(
          reviewControllerProvider('b1').notifier,
        );
        controller.setVerdict(Verdict.tomato, 1);
        controller.setText('Nhận xét kèm ảnh chia sẻ');
        await controller.pickPhotos();

        fakeReviews.nextError = ReviewErrorCode.conflict;
        expect(await controller.submit(share: true), isTrue);
        expect(fakeUploader.deleted, hasLength(1));

        container.dispose();
        await pumpEventQueue();
        expect(fakeUploader.deleted, hasLength(1)); // not deleted twice
      },
    );

    test('the text limits count characters, not UTF-16 units', () async {
      final container = createContainer();
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );
      controller.setVerdict(Verdict.tomato, 1);

      // 5 emoji = 10 UTF-16 units but only 5 characters: too short.
      controller.setText('😀😀😀😀😀');
      expect(
        container.read(reviewControllerProvider('b1')).canSubmitReviewOnly,
        isFalse,
      );

      // 1000 emoji = 2000 units but 1000 characters: allowed.
      controller.setText('😀' * 1000);
      expect(
        container.read(reviewControllerProvider('b1')).canSubmitReviewOnly,
        isTrue,
      );
      controller.setText('😀' * 1001);
      expect(
        container.read(reviewControllerProvider('b1')).canSubmitReviewOnly,
        isFalse,
      );
    });

    test(
      'without a signed-in user nothing is uploaded and the tile fails',
      () async {
        fakeAuth = FakeAuthRepository();
        final picker = FakeImagePicker([
          const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
        ]);
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            reviewRepositoryProvider.overrideWithValue(fakeReviews),
            mediaUploaderProvider.overrideWithValue(fakeUploader),
            imagePickerProvider.overrideWithValue(picker),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
          ],
        );
        final sub = container.listen(reviewControllerProvider('b1'), (_, _) {});
        addTearDown(sub.close);
        addTearDown(container.dispose);
        await pumpEventQueue();

        await container
            .read(reviewControllerProvider('b1').notifier)
            .pickPhotos();

        expect(fakeUploader.uploadCalls, 0);
        expect(
          container.read(reviewControllerProvider('b1')).photos.single.status,
          SharedPhotoStatus.failed,
        );
      },
    );

    test('remove deletes that file', () async {
      final picker = FakeImagePicker([
        const [PickedImage(path: '/tmp/1.jpg', name: '1.jpg')],
      ]);

      final container = createContainer(picker: picker);
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );

      await controller.pickPhotos();
      final state = container.read(reviewControllerProvider('b1'));
      final key = state.photos.first.key;

      await controller.removePhoto(key);

      expect(container.read(reviewControllerProvider('b1')).photos, isEmpty);
      expect(fakeUploader.deleted, hasLength(1));
    });

    test('at most 10 photos', () async {
      final picker = FakeImagePicker([
        List.generate(
          12,
          (i) => PickedImage(path: '/tmp/$i.jpg', name: '$i.jpg'),
        ),
      ]);

      final container = createContainer(picker: picker);
      await pumpEventQueue();
      final controller = container.read(
        reviewControllerProvider('b1').notifier,
      );

      await controller.pickPhotos();

      final state = container.read(reviewControllerProvider('b1'));
      expect(state.photos, hasLength(10));
    });
  });
}

/// An uploader whose uploads are driven by the test and keep running after the
/// listener is gone, like a real upload task.
class _ManualUploader implements MediaUploader {
  final Map<String, StreamController<UploadEvent>> pending = {};
  final List<String> deleted = [];

  @override
  Stream<UploadEvent> upload(PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) {
    final controller = StreamController<UploadEvent>();
    pending[storagePath] = controller;
    return controller.stream;
  }

  void progress(String path, double fraction) =>
      pending[path]!.add(UploadEvent.progress(fraction));

  void finish(String path) {
    pending[path]!
      ..add(
        UploadEvent.done(
          UploadedMedia(url: 'https://storage.test/$path', storagePath: path),
        ),
      )
      ..close();
  }

  @override
  Future<void> delete(String storagePath) async => deleted.add(storagePath);
}
