// test/battery/create_post_battery_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/create_post/create_post_screen.dart';
import 'package:photobooking/features/create_post/post_composer.dart';

import '../support/blur.dart';
import '../support/content_fixtures.dart';
import '../support/discovery_world.dart';
import '../support/idle.dart';
import '../support/screen_host.dart';

PickedImage _img(int i) =>
    PickedImage(path: '/tmp/none-$i.jpg', name: '$i.jpg');

Future<(DiscoveryWorld, FakeMediaUploader)> _open(
  WidgetTester tester, {
  int photos = 3,
  MediaUploader? uploader,
}) async {
  tester.view.physicalSize = const Size(390, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final w = DiscoveryWorld(role: UserRole.photographer);
  await w.init();
  w.services.add(fixtureService('s1', photographerId: w.uid));
  final fake = FakeMediaUploader();
  final publisher = FakePostPublisher(posts: w.posts, clock: () => fixtureNow);
  await tester.pumpWidget(
    screenApp(
      home: CreatePostScreen(onAddService: () {}, onPublished: (_) {}),
      overrides: [
        ...w.overrides,
        imagePickerProvider.overrideWithValue(
          FakeImagePicker([
            [for (var i = 0; i < photos; i++) _img(i)],
          ]),
        ),
        mediaUploaderProvider.overrideWithValue(uploader ?? fake),
        postPublisherProvider.overrideWithValue(publisher),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return (w, fake);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CreatePostScreen)));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _pickAndChoosePackage(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('create-add')));
  await _tap(tester, find.byKey(const Key('create-service')));
  await _tap(tester, find.textContaining('Chân dung 2 giờ'));
}

void main() {
  group('the form is idle at rest', () {
    testWidgets('empty', (tester) async {
      await _open(tester);
      await expectIdle(tester);
      expectBlurBudget(max: 0);
    });

    testWidgets('with photos, one failed and one uploaded', (tester) async {
      final (_, uploader) = await _open(tester);
      await _pickAndChoosePackage(tester);
      uploader.failNames.add('1.jpg');
      await _tap(tester, find.byKey(const Key('create-publish')));
      final statuses = _container(tester)
          .read(postComposerProvider)
          .images
          .map((i) => i.status)
          .toList();
      expect(statuses, [
        ComposerImageStatus.uploaded,
        ComposerImageStatus.failed,
        ComposerImageStatus.local,
      ]);
      await expectIdle(tester);
      expectBlurBudget(max: 0);
    });

    testWidgets('with the package sheet open', (tester) async {
      await _open(tester);
      await tester.ensureVisible(find.byKey(const Key('create-service')));
      await tester.tap(find.byKey(const Key('create-service')));
      await expectIdle(tester);
      expectBlurBudget(max: 1);
    });
  });

  testWidgets(
    'while a photo uploads: determinate progress and one spinner, nothing else moves',
    (tester) async {
      final slow = _Slow();
      await _open(tester, photos: 1, uploader: slow);
      await _pickAndChoosePackage(tester);
      await tester.ensureVisible(find.byKey(const Key('create-publish')));
      await tester.tap(find.byKey(const Key('create-publish')));
      // Let the tap ripple and the button's switch to its loader finish.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(
        bar.value,
        isNotNull,
        reason: 'an indeterminate bar would animate forever',
      );
      expect(
        tester.binding.transientCallbackCount,
        lessThanOrEqualTo(1),
        reason: 'only the button spinner',
      );
      slow.finish();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ten photos upload strictly one at a time with a bounded number of state changes',
    (tester) async {
      final (_, uploader) = await _open(tester, photos: 10);
      await _pickAndChoosePackage(tester);
      var states = 0;
      _container(tester).listen(postComposerProvider, (_, _) => states++);
      await _tap(tester, find.byKey(const Key('create-publish')));
      expect(uploader.maxConcurrent, 1);
      expect(uploader.uploaded, hasLength(10));
      // per photo: start, two progress steps, done; plus publishing on/off and
      // the reset.
      expect(states, lessThanOrEqualTo(10 * 4 + 6));
    },
  );

  group('source audit', () {
    String read(String path) => File(path).readAsStringSync();
    final feature = Directory('lib/features/create_post')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    test('previews are decoded at tile size and no image bytes are held', () {
      final screen = read('lib/features/create_post/create_post_screen.dart');
      expect(screen, contains('Image.file('));
      expect(screen, contains('cacheWidth: cacheWidth'));
      // Only the feature files are audited: lib/data/media legitimately reads
      // bytes inside the compressor (jpeg_tools), never in the screen or composer.
      for (final f in feature) {
        final src = f.readAsStringSync();
        expect(src, isNot(contains('readAsBytes')), reason: f.path);
        expect(src, isNot(contains('Uint8List')), reason: f.path);
      }
    });

    test('no timer, ticker or stream provider in the feature', () {
      for (final f in feature) {
        final src = f.readAsStringSync();
        for (final banned in [
          'Timer',
          'AnimationController',
          'StreamProvider',
          '.snapshots(',
          'Stream.periodic',
        ]) {
          expect(src, isNot(contains(banned)), reason: '${f.path}: $banned');
        }
      }
    });

    test('Create post never requests location or opens the camera', () {
      for (final f in feature) {
        final src = f.readAsStringSync();
        for (final banned in [
          'LocationRepository',
          'requestPermission',
          'Geolocator',
          'ImageSource.camera',
          'takePhoto',
        ]) {
          expect(src, isNot(contains(banned)), reason: '${f.path}: $banned');
        }
      }
    });

    test('the picker scales and re-encodes before the app sees the file', () {
      final src = read('lib/data/media/plugin_image_picker.dart');
      expect(src, contains('_longSide = 2048'));
      expect(src, contains('imageQuality'));
      expect(src, contains('maxWidth'));
      expect(src, contains('maxHeight'));
    });

    test('the permission files are checked by the platform test', () {
      expect(
        File('test/platform/media_platform_config_test.dart').existsSync(),
        isTrue,
      );
    });
  });
}

class _Slow implements MediaUploader {
  final _gate = Completer<void>();
  void finish() => _gate.complete();

  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    yield const UploadEvent.progress(0.4);
    await _gate.future;
    yield UploadEvent.done(
      UploadedMedia(
        url: 'https://storage.test/$storagePath',
        storagePath: storagePath,
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async {}
}
