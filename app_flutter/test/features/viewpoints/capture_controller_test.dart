import 'dart:convert';

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';

import '../../support/capture_world.dart';

const _args = CaptureArgs(spotId: 's1');

/// A queue store whose `enqueue` fails while [fail] is set.
class _FailingStore extends ViewpointQueueStore {
  _FailingStore(super.root);
  bool fail = true;

  @override
  Future<void> enqueue(QueueItem item, List<File> photos) async {
    if (fail) throw StateError('disk full');
    return super.enqueue(item, photos);
  }
}

Future<(CaptureWorld, ProviderContainer, CaptureController)> _open({
  CaptureArgs args = _args,
  bool admin = false,
  void Function(CaptureWorld)? seed,
}) async {
  final w = CaptureWorld(admin: admin);
  seed?.call(w);
  final c = ProviderContainer(overrides: w.overrides);
  addTearDown(() {
    c.dispose();
    w.dispose();
  });
  c.listen(captureControllerProvider(args), (_, _) {});
  final n = c.read(captureControllerProvider(args).notifier);
  await n.load();
  return (w, c, n);
}

CaptureState _s(ProviderContainer c, [CaptureArgs args = _args]) =>
    c.read(captureControllerProvider(args));

Future<QueueItem> _only(CaptureWorld w) async {
  final items = await w.store.list('u-me');
  expect(items, hasLength(1));
  return items.single;
}

Future<void> _fillAndAddPhoto(CaptureWorld w, CaptureController n) async {
  n.setName('Góc lan can phía đông');
  w.picker.cameraAnswers.add(w.photo());
  await n.addFromCamera();
}

void main() {
  test(
    'waiting for the item to be sent leaves no store listener behind',
    () async {
      final w = CaptureWorld()..sentWait = const Duration(milliseconds: 30);
      final c = ProviderContainer(overrides: w.overrides);
      addTearDown(() {
        c.dispose();
        w.dispose();
      });
      c.listen(captureControllerProvider(_args), (_, _) {});
      final n = c.read(captureControllerProvider(_args).notifier);
      await n.load();
      n.onFix(fixAt(capturePoint, 8));
      await _fillAndAddPhoto(w, n);
      expect(await n.save(submit: true), SaveOutcome.queued);
      // The fake engine never sends: the wait timed out.
      expect(_s(c).sentNow, isFalse);
      expect(w.store.hasWatchers, isFalse);
    },
  );

  test('an item sent within the wait reports sentNow', () async {
    final w = CaptureWorld()..sentWait = const Duration(seconds: 5);
    final c = ProviderContainer(overrides: w.overrides);
    addTearDown(() {
      c.dispose();
      w.dispose();
    });
    c.listen(captureControllerProvider(_args), (_, _) {});
    final n = c.read(captureControllerProvider(_args).notifier);
    await n.load();
    n.onFix(fixAt(capturePoint, 8));
    await _fillAndAddPhoto(w, n);
    final saving = n.save(submit: true);
    // The engine finishes: the folder leaves the queue.
    for (var i = 0; i < 100 && (await w.store.list('u-me')).isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await w.store.remove((await _only(w)).clientId);
    expect(await saving, SaveOutcome.queued);
    expect(_s(c).sentNow, isTrue);
    expect(w.store.hasWatchers, isFalse);
  });

  test('weak fix warns and saves accuracyM', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 32));
    expect(_s(c).quality, FixQuality.weak);
    expect(_s(c).accuracyM, 32);
    await _fillAndAddPhoto(w, n);
    expect(await n.save(submit: true), SaveOutcome.queued);
    expect((await _only(w)).fields.accuracyM, 32);
  });

  test('a good fix is good', () async {
    final (_, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 6));
    expect(_s(c).quality, FixQuality.good);
    expect(_s(c).point, capturePoint);
  });

  test('dragged pin omits accuracyM', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    final dragged = northOf(capturePoint, 15);
    n.dragPinTo(dragged);
    expect(_s(c).accuracyM, isNull);
    expect(_s(c).pinMoved, isTrue);
    expect(_s(c).point, dragged);
    // A later fix does not pull the pin back.
    n.onFix(fixAt(capturePoint, 5));
    expect(_s(c).point, dragged);
    expect(_s(c).gps, capturePoint);
    await _fillAndAddPhoto(w, n);
    await n.save(submit: true);
    final item = await _only(w);
    expect(item.fields.accuracyM, isNull);
    final body = createViewpointBody(
      item.fields,
      const [],
      clientId: item.clientId,
    );
    expect(body.containsKey('accuracyM'), isFalse);
  });

  test('outside range disables Gửi duyệt', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(northOf(capturePoint, 1301 + 0), 8));
    await _fillAndAddPhoto(w, n);
    expect(_s(c).issues, contains(DraftIssue.outsideSpot));
    expect(_s(c).canSubmit, isFalse);
    expect(await n.save(submit: true), SaveOutcome.blocked);
    expect(await w.store.list('u-me'), isEmpty);
  });

  test('Lưu nháp without photos stays localOnly', () async {
    final (w, _, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    n.setName('Nháp');
    expect(await n.save(submit: false), SaveOutcome.localOnly);
    final item = await _only(w);
    expect(item.state, QueueState.localOnly);
    expect(w.engine.calls, isNot(contains('poke')));
  });

  test('Lưu nháp with a name and a photo is queued as a draft', () async {
    final (w, _, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    await _fillAndAddPhoto(w, n);
    expect(await n.save(submit: false), SaveOutcome.queued);
    final item = await _only(w);
    expect(item.submit, isFalse);
    expect(item.state, QueueState.queued);
  });

  test('Gửi duyệt queues a ULID item with its photos and pokes', () async {
    final (w, _, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    await _fillAndAddPhoto(w, n);
    final photo = w.photo();
    w.picker.cameraAnswers.add(photo);
    await n.addFromCamera();
    expect(await n.save(submit: true), SaveOutcome.queued);
    final item = await _only(w);
    expect(item.clientId, matches(RegExp(r'^[0-9A-HJKMNP-TV-Z]{26}$')));
    expect(item.submit, isTrue);
    expect(item.kind, QueueKind.create);
    expect(item.spotId, 's1');
    expect(item.photos.map((p) => p.n), [1, 2]);
    for (final p in item.photos) {
      expect(w.store.photoFile(item, p).existsSync(), isTrue);
    }
    expect(w.engine.calls, contains('poke'));
  });

  test(
    'camera photo records the compass heading and time, gallery none',
    () async {
      final (w, c, n) = await _open();
      n.onHeading(225);
      n.onFix(fixAt(capturePoint, 8));
      w.picker.cameraAnswers.add(w.photo());
      await n.addFromCamera();
      expect(_s(c).photos.single.headingDeg, 225);
      expect(_s(c).photos.single.capturedAt, w.now);
      await _galleryAnswer(w, [w.photo()]);
      await n.addFromGallery();
      expect(_s(c).photos, hasLength(2));
      expect(_s(c).photos.last.headingDeg, isNull);
    },
  );

  test('a gallery photo whose EXIF is 150 m away asks before adding', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    final far = w.photo(gps: northOf(capturePoint, 150));
    await _galleryAnswer(w, [far]);
    var asked = 0;
    await n.addFromGallery(
      ask: (m) async {
        asked++;
        expect(m, closeTo(150, 2));
        return true;
      },
    );
    expect(asked, 1);
    expect(_s(c).photos, hasLength(1));

    final far2 = w.photo(gps: northOf(capturePoint, 150));
    await _galleryAnswer(w, [far2]);
    await n.addFromGallery(ask: (_) async => false);
    expect(_s(c).photos, hasLength(1), reason: 'dropped');

    final near = w.photo(gps: northOf(capturePoint, 40));
    await _galleryAnswer(w, [near]);
    await n.addFromGallery(ask: (_) async => fail('within 100 m must not ask'));
    expect(_s(c).photos, hasLength(2));
  });

  test('the seventh photo is refused', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    for (var i = 0; i < 6; i++) {
      w.picker.cameraAnswers.add(w.photo());
      await n.addFromCamera();
    }
    expect(_s(c).photos, hasLength(6));
    w.picker.cameraAnswers.add(w.photo());
    await n.addFromCamera();
    expect(_s(c).photos, hasLength(6));
    expect(_s(c).photoProblem, PhotoProblem.full);
    expect(w.picker.cameraCalls, 6, reason: 'the camera is not even opened');
  });

  test('HEIC from the gallery goes through the compressor', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    final heic = w.photo(ext: 'heic');
    await _galleryAnswer(w, [heic]);
    await n.addFromGallery();
    expect(w.compressor.calls, [(heic.path, ImagePurpose.viewpointPhoto)]);
    expect(_s(c).photos, hasLength(1));
  });

  test('a photo that cannot be converted is not added', () async {
    final (w, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    w.compressor.failWith = ImageCompressError.tooLarge;
    w.picker.cameraAnswers.add(w.photo());
    await n.addFromCamera();
    expect(_s(c).photos, isEmpty);
    expect(_s(c).photoProblem, PhotoProblem.unusable);
  });

  test('duplicate within 30 m sets duplicate', () async {
    final (_, c, n) = await _open(
      seed: (w) =>
          w.staff.seed(serverRow('vp_cv', point: northOf(capturePoint, 22))),
    );
    n.onFix(fixAt(capturePoint, 8));
    expect(_s(c).duplicate!.id, 'vp_cv');
    expect(_s(c).duplicate!.meters, closeTo(22, 0.5));
    n.dragPinTo(northOf(capturePoint, -40));
    expect(_s(c).duplicate, isNull);
  });

  test('zone suggestion follows the pin', () async {
    final (_, c, n) = await _open();
    n.onFix(fixAt(capturePoint, 8));
    expect(_s(c).zoneId, 'z_cv');
    n.dragPinTo(northOf(capturePoint, 400));
    expect(_s(c).zoneId, 'z_tl');
    n.setZone('z_cv');
    n.dragPinTo(northOf(capturePoint, 400));
    expect(_s(c).zoneId, 'z_cv', reason: 'a chosen zone stays');
  });

  test('elevation preview is requested once and never stored', () async {
    final (w, c, n) = await _open(
      seed: (w) => w.staff.elevationOf = (_) => 1418.2,
    );
    n.onFix(fixAt(capturePoint, 8));
    n.onFix(fixAt(northOf(capturePoint, 1), 8));
    n.dragPinTo(northOf(capturePoint, 2));
    await Future<void>.delayed(const Duration(milliseconds: 750));
    expect(w.staff.calls.where((x) => x.contains('elevation')), hasLength(1));
    expect(_s(c).elevationPreview, 1418.2);
    await _fillAndAddPhoto(w, n);
    await n.save(submit: true);
    final json = jsonEncode((await _only(w)).toJson());
    expect(json.toLowerCase(), isNot(contains('elevation')));
  });

  test('heading: the first reading sticks until it is taken again', () async {
    final (_, c, n) = await _open();
    n.onHeading(225);
    n.onHeading(180);
    expect(_s(c).headingDeg, 225);
    n.recaptureHeading();
    expect(_s(c).headingDeg, 180);
    n.onHeading(null);
    expect(_s(c).headingDeg, 180);
  });

  test('mfa_required from layout opens the step-up', () async {
    final w = CaptureWorld();
    w.staff.failNext('layout', const ApiException(403, 'mfa_required'));
    final c = ProviderContainer(overrides: w.overrides);
    addTearDown(() {
      c.dispose();
      w.dispose();
    });
    c.listen(captureControllerProvider(_args), (_, _) {});
    final n = c.read(captureControllerProvider(_args).notifier);
    await n.load();
    expect(_s(c).needsStepUp, isTrue);
    expect(_s(c).load, CaptureLoad.loading);
    n.clearStepUp();
    await n.load();
    expect(_s(c).load, CaptureLoad.ready);
  });

  test('an unknown spot fails the load', () async {
    final w = CaptureWorld();
    final c = ProviderContainer(overrides: w.overrides);
    addTearDown(() {
      c.dispose();
      w.dispose();
    });
    const args = CaptureArgs(spotId: 'nope');
    c.listen(captureControllerProvider(args), (_, _) {});
    await c.read(captureControllerProvider(args).notifier).load();
    expect(_s(c, args).load, CaptureLoad.failed);
  });

  group('no usable GPS', () {
    test(
      'without a fix the user drags the pin and saves with no accuracy',
      () async {
        final (w, c, n) = await _open();
        expect(_s(c).point, isNull);
        expect(_s(c).canSubmit, isFalse);
        n.dragPinTo(northOf(capturePoint, 20));
        expect(_s(c).point, isNotNull);
        expect(_s(c).pinMoved, isTrue);
        await _fillAndAddPhoto(w, n);
        expect(await n.save(submit: true), SaveOutcome.queued);
        final item = await _only(w);
        expect(item.fields.accuracyM, isNull);
        final body = createViewpointBody(
          item.fields,
          const [],
          clientId: item.clientId,
        );
        expect(body.containsKey('accuracyM'), isFalse);
      },
    );

    test(
      'only fixes worse than 200 m leave the pin unset until a drag',
      () async {
        final (w, c, n) = await _open();
        n.onFix(fixAt(capturePoint, 450));
        expect(_s(c).point, isNull);
        expect(_s(c).gps, capturePoint, reason: 'the blue dot still shows');
        n.dragPinTo(northOf(capturePoint, 10));
        await _fillAndAddPhoto(w, n);
        expect(await n.save(submit: false), SaveOutcome.queued);
        expect((await _only(w)).fields.accuracyM, isNull);
      },
    );
  });

  test('step-up in the spot picker flow loads the picked spot', () async {
    const args = CaptureArgs();
    final w = CaptureWorld();
    final c = ProviderContainer(overrides: w.overrides);
    addTearDown(() {
      c.dispose();
      w.dispose();
    });
    c.listen(captureControllerProvider(args), (_, _) {});
    final n = c.read(captureControllerProvider(args).notifier);
    await n.load();
    expect(_s(c, args).spot, isNull);
    w.staff.failNext('layout', const ApiException(403, 'mfa_required'));
    await n.selectSpot(
      const ViewpointSpotRef(
        id: 's1',
        name: 'Bà Nà Hills',
        center: capturePoint,
        radiusM: 1000,
      ),
    );
    expect(_s(c, args).needsStepUp, isTrue);
    expect(_s(c, args).load, CaptureLoad.loading);
    n.clearStepUp();
    await n.load();
    expect(_s(c, args).load, CaptureLoad.ready);
    expect(_s(c, args).layout, isNotNull);
  });

  test('removed photos are only deleted after the item is on disk', () async {
    late _FailingStore broken;
    final w = CaptureWorld(makeStore: (d) => broken = _FailingStore(d));
    final item = QueueItem(
      clientId: 'c-photos',
      ownerUid: 'u-me',
      kind: QueueKind.create,
      spotId: 's1',
      spotName: 'Bà Nà Hills',
      fields: ViewpointFields(
        name: 'Hai ảnh',
        point: capturePoint,
        capturedAt: DateTime.utc(2026, 11, 28, 9),
      ),
      photos: [
        QueuedPhoto(
          n: 1,
          fileName: 'p1.jpg',
          sizeBytes: 3,
          capturedAt: DateTime.utc(2026, 11, 28, 9),
          fileId: 'srv1',
          uploaded: true,
          completed: true,
        ),
        QueuedPhoto(
          n: 2,
          fileName: 'p2.jpg',
          sizeBytes: 3,
          capturedAt: DateTime.utc(2026, 11, 28, 9),
        ),
      ],
      submit: true,
      step: QueueStep.photos,
      state: QueueState.needsFix,
      lastError: const QueueError('photo_failed', field: 'photos.2'),
      nextAttemptAt: DateTime.utc(2026, 12, 1),
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
    );
    await broken.put(item);
    for (final p in item.photos) {
      broken.photoFile(item, p).writeAsBytesSync([1, 2, 3]);
    }
    const args = CaptureArgs(viewpointId: 'c-photos');
    final c = ProviderContainer(overrides: w.overrides);
    addTearDown(() {
      c.dispose();
      w.dispose();
    });
    c.listen(captureControllerProvider(args), (_, _) {});
    final n = c.read(captureControllerProvider(args).notifier);
    await n.load();
    n.removePhoto(0);
    final firstFile = broken.photoFile(item, item.photos.first);
    await expectLater(n.save(submit: true), throwsA(isA<StateError>()));
    expect(firstFile.existsSync(), isTrue, reason: 'enqueue failed: keep it');
    expect(w.staff.calls.where((x) => x.contains('DELETE')), isEmpty);
    broken.fail = false;
    expect(await n.save(submit: true), SaveOutcome.queued);
    expect(firstFile.existsSync(), isFalse);
  });

  group('edit', () {
    final rejected = serverRow(
      'vp_rej',
      status: ViewpointStatus.rejected,
      name: 'Lâu đài Mặt Trăng',
      version: 3,
      rejectReason: 'Ảnh mờ',
      photos: [
        StaffPhoto(
          fileId: 'f1',
          position: 1,
          capturedAt: DateTime.utc(2026, 11, 28, 9),
          headingDeg: 90,
          thumbUrl: 'https://img.test/f1-t.jpg',
        ),
      ],
    );
    const editArgs = CaptureArgs(viewpointId: 'vp_rej');

    test('loads a rejected viewpoint and queues kind edit', () async {
      final (w, c, n) = await _open(
        args: editArgs,
        seed: (w) => w.staff.seed(rejected),
      );
      expect(_s(c, editArgs).name, 'Lâu đài Mặt Trăng');
      expect(_s(c, editArgs).photos.single.fileId, 'f1');
      n.setName('Lâu đài Mặt Trăng · cổng');
      expect(await n.save(submit: true), SaveOutcome.queued);
      final item = await _only(w);
      expect(item.kind, QueueKind.edit);
      expect(item.viewpointId, 'vp_rej');
      expect(item.version, 3);
      expect(item.keptPhotos.single.fileId, 'f1');
      expect(item.keptPhotos.single.headingDeg, 90);
      expect(item.photos, isEmpty);
      expect(item.fields.name, 'Lâu đài Mặt Trăng · cổng');
      expect(item.submit, isTrue);
    });

    test('a needsFix conflict item reloads the server version', () async {
      final base = QueueItem(
        clientId: 'c-conflict',
        ownerUid: 'u-me',
        kind: QueueKind.edit,
        spotId: 's1',
        spotName: 'Bà Nà Hills',
        viewpointId: 'vp_rej',
        version: 1,
        fields: ViewpointFields(
          name: 'Sửa lần trước',
          point: capturePoint,
          capturedAt: DateTime.utc(2026, 11, 28, 9),
        ),
        keptPhotos: [
          PhotoRef(fileId: 'f1', capturedAt: DateTime.utc(2026, 11, 28, 9)),
        ],
        photos: const [],
        submit: true,
        step: QueueStep.patch,
        state: QueueState.needsFix,
        lastError: const QueueError('conflict'),
        nextAttemptAt: DateTime.utc(2026, 12, 1),
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 1),
      );
      const args = CaptureArgs(viewpointId: 'c-conflict');
      final (w, c, n) = await _open(
        args: args,
        seed: (w) => w.staff.seed(rejected),
      );
      await w.store.put(base);
      // Opened before the item existed on disk: open again.
      final c2 = ProviderContainer(overrides: w.overrides);
      addTearDown(c2.dispose);
      c2.listen(captureControllerProvider(args), (_, _) {});
      final n2 = c2.read(captureControllerProvider(args).notifier);
      await n2.load();
      expect(_s(c2, args).load, CaptureLoad.ready);
      expect(_s(c2, args).locked, isFalse);
      expect(_s(c2, args).name, 'Sửa lần trước');
      n2.setName('Sửa lại');
      expect(await n2.save(submit: true), SaveOutcome.queued);
      final item = await _only(w);
      expect(item.clientId, 'c-conflict');
      expect(item.version, 3, reason: 'the current server version');
      expect(item.state, QueueState.queued);
      expect(item.step, QueueStep.photos);
      expect(item.lastError, isNull);
      expect(item.frozenBody, isNull);
      expect(item.fields.name, 'Sửa lại');
      expect(c.read(captureControllerProvider(_args)).load, isNotNull);
      expect(n, isNotNull);
    });

    test('an item the engine may be sending cannot be edited', () async {
      final item = QueueItem(
        clientId: 'c-busy',
        ownerUid: 'u-me',
        kind: QueueKind.create,
        spotId: 's1',
        spotName: 'Bà Nà Hills',
        fields: ViewpointFields(
          name: 'Đang gửi',
          point: capturePoint,
          capturedAt: DateTime.utc(2026, 11, 28, 9),
        ),
        photos: const [],
        submit: true,
        step: QueueStep.photos,
        state: QueueState.queued,
        nextAttemptAt: DateTime.utc(2026, 12, 1),
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 1),
      );
      final w = CaptureWorld();
      await w.store.put(item);
      const args = CaptureArgs(viewpointId: 'c-busy');
      final c = ProviderContainer(overrides: w.overrides);
      addTearDown(() {
        c.dispose();
        w.dispose();
      });
      c.listen(captureControllerProvider(args), (_, _) {});
      final n = c.read(captureControllerProvider(args).notifier);
      await n.load();
      expect(_s(c, args).locked, isTrue);
      n.setName('Đổi tên');
      expect(await n.save(submit: true), SaveOutcome.blocked);
      expect((await w.store.list('u-me')).single, item);
    });

    test('an item picked up after the screen opened stays untouched', () async {
      final item = QueueItem(
        clientId: 'c-fix',
        ownerUid: 'u-me',
        kind: QueueKind.create,
        spotId: 's1',
        spotName: 'Bà Nà Hills',
        fields: ViewpointFields(
          name: 'Cần sửa',
          point: capturePoint,
          capturedAt: DateTime.utc(2026, 11, 28, 9),
        ),
        keptPhotos: [
          PhotoRef(fileId: 'f1', capturedAt: DateTime.utc(2026, 11, 28, 9)),
        ],
        photos: const [],
        submit: true,
        step: QueueStep.photos,
        state: QueueState.needsFix,
        lastError: const QueueError('contact_leak', field: 'name'),
        nextAttemptAt: DateTime.utc(2026, 12, 1),
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 1),
      );
      final w = CaptureWorld();
      await w.store.put(item);
      const args = CaptureArgs(viewpointId: 'c-fix');
      final c = ProviderContainer(overrides: w.overrides);
      addTearDown(() {
        c.dispose();
        w.dispose();
      });
      c.listen(captureControllerProvider(args), (_, _) {});
      final n = c.read(captureControllerProvider(args).notifier);
      await n.load();
      expect(_s(c, args).locked, isFalse);
      // Resumed by the engine after the screen opened.
      final picked = item.copyWith(
        state: QueueState.queued,
        updatedAt: DateTime.utc(2026, 12, 1, 0, 1),
      );
      await w.store.put(picked);
      n.setName('Đã sửa');
      expect(await n.save(submit: true), SaveOutcome.blocked);
      expect(_s(c, args).locked, isTrue);
      expect((await w.store.list('u-me')).single, picked);
    });

    test('an admin edit goes straight to the API', () async {
      final submitted = serverRow(
        'vp_sub',
        status: ViewpointStatus.submitted,
        createdBy: 'u-other',
        version: 2,
        photos: [
          StaffPhoto(
            fileId: 'f9',
            position: 1,
            capturedAt: DateTime.utc(2026, 11, 28, 9),
          ),
        ],
      );
      const args = CaptureArgs(viewpointId: 'vp_sub', asReviewer: true);
      final (w, c, n) = await _open(
        args: args,
        admin: true,
        seed: (w) => w.staff.seed(submitted),
      );
      expect(_s(c, args).load, CaptureLoad.ready);
      n.setName('Cầu Vàng · sửa trước khi duyệt');
      expect(await n.save(submit: true), SaveOutcome.updated);
      expect(w.staff.rows['vp_sub']!.name, 'Cầu Vàng · sửa trước khi duyệt');
      expect(w.staff.rows['vp_sub']!.createdBy, 'u-other');
      expect(await w.store.list('u-me'), isEmpty);
      final patch = w.staff.requests.last;
      expect(patch.body!.containsKey('pinnedRank'), isFalse);
      expect(patch.body!.containsKey('shortName'), isFalse);
    });
  });
}

/// The gallery of [CaptureWorld.picker] answers [files] to the next pick.
Future<void> _galleryAnswer(CaptureWorld w, List<PickedImage> files) async {
  w.picker.galleryAnswers.add(files);
}
