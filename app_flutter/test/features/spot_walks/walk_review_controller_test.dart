import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';
import 'package:photobooking/features/spot_walks/walk_review_controller.dart';

import '../../support/test_config.dart';
import '../../support/walk_world.dart';

void main() {
  late Directory dir;
  late WalkQueueStore store;
  late WalkWorld w;
  late ProviderContainer container;

  ProviderContainer open() =>
      ProviderContainer(retry: (_, _) => null, overrides: w.overrides);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('walk_review_');
    store = WalkQueueStore(dir);
    w = await WalkWorld.create(store: store);
    container = open();
  });
  tearDown(() async {
    container.dispose();
    // Behind the last draft, written as the screen goes.
    await store.read('w1');
    dir.deleteSync(recursive: true);
  });

  Future<void> put(WalkItem item) async {
    await store.put(item);
    await WalkTrackFile(
      File('${store.folderOf(item.clientId).path}/track.jsonl'),
    ).replace(straightWalk());
  }

  Future<WalkReviewState?> load([String id = 'w1']) async {
    // A stream nobody listens to is paused.
    container.listen(authStateProvider, (_, _) {});
    await container.read(authStateProvider.future);
    container.listen(walkReviewProvider(id), (_, _) {});
    return container.read(walkReviewProvider(id).future);
  }

  WalkReviewController c() => container.read(walkReviewProvider('w1').notifier);
  WalkReviewState s() => container.read(walkReviewProvider('w1')).value!;

  void photoAnswer(String bytes) {
    final file = File('${dir.path}/picked-$bytes.jpg')
      ..writeAsStringSync(bytes);
    w.picker.galleryAnswers.add([PickedImage(path: file.path, name: 'p.jpg')]);
  }

  List<String> covers() => [
    for (final f in store.folderOf('w1').listSync())
      if (f.uri.pathSegments.last.startsWith('cover')) f.uri.pathSegments.last,
  ];

  /// Restarts the app: what is on the disk is all there is.
  Future<void> restart([WalkItem Function(WalkItem)? change]) async {
    container.dispose();
    final item = await store.read('w1');
    if (change != null) await store.put(change(item!));
    container = open();
    await load();
  }

  test('a new spot needs a name, a photo, the area and the tick', () async {
    await put(w.item());
    expect((await load())!.item.areaName, nearArea.name);
    expect(s().areaSuggested, isTrue);
    expect(s().canSend, isFalse);

    photoAnswer('a');
    await c().pickPhoto(camera: false);
    c()
      ..setName('Hồ thông')
      ..setPublicPlace(true);
    expect(s().canSend, isTrue);

    c().setPublicPlace(false);
    expect(s().canSend, isFalse);
    c().setPublicPlace(true);

    // Characters as the reader counts them, without the spaces around.
    c().setName(' 👨‍👩‍👧🌲 ');
    expect(s().canSend, isFalse);
    c().setName('👨‍👩‍👧🌲🌊');
    expect(s().canSend, isTrue);
    c().setName('ă' * 60);
    expect(s().canSend, isTrue);
    c().setName('ă' * 61);
    expect(s().canSend, isFalse);

    c().setName('Hồ thông 0903123456');
    expect(s().nameLeaks, isTrue);
    expect(s().canSend, isFalse);
    c()
      ..setName('Hồ thông')
      ..setDescription('Zalo 0903 123 456');
    expect(s().descriptionLeaks, isTrue);
    expect(s().canSend, isFalse);
  });

  test('without any area the user has to pick one', () async {
    // The config's areas stand in for an empty list, so it has none either.
    useEditedConfig((json) => json['areas'] = <Object?>[]);
    w.areas = const [];
    container.dispose();
    container = open();
    await put(w.item(name: 'Hồ thông'));
    await load();
    photoAnswer('a');
    await c().pickPhoto(camera: false);
    c().setPublicPlace(true);
    expect(s().item.areaCode, isNull);
    expect(s().canSend, isFalse);
    c().setArea(farArea);
    expect(s().item.areaCode, 'far');
    expect(s().areaSuggested, isFalse);
    expect(s().canSend, isTrue);
  });

  test('a known spot can be sent at once', () async {
    await put(w.item(fill: true));
    expect((await load())!.canSend, isTrue);
    expect(s().item.areaCode, isNull);
  });

  test('what is cut never reaches the queue', () async {
    await put(w.item(fill: true));
    await load();
    c()
      ..trimHead(210)
      ..trimTail(60);
    expect(s().kept.lengthM, closeTo(330, 15));
    final item = (await c().prepare())!;
    await container.read(walkSyncEngineProvider).sendWalk(item);
    final sent = (await store.read('w1'))!;
    expect(sent.state, WalkItemState.queued);
    expect(await store.track('w1'), s().kept);
    // A late draft must not take it out of the queue again.
    expect(await store.saveDraft(item), isFalse);
    expect((await store.read('w1'))!.state, WalkItemState.queued);
  });

  test('the cuts stop at each other and may leave too little', () async {
    await put(w.item(fill: true));
    await load();
    c().trimTail(100);
    c().trimHead(10000);
    expect(s().item.trimHeadM, closeTo(s().totalM - 100, .001));
    expect(s().tooShort, isTrue);
    expect(s().canSend, isFalse);
    expect(await c().prepare(), isNull);
    c().trimHead(-5);
    expect(s().item.trimHeadM, 0);
    expect(s().canSend, isTrue);
  });

  test('another photo takes the place of the first and its upload', () async {
    await put(w.item(name: 'Hồ thông'));
    await load();
    photoAnswer('a');
    await c().pickPhoto(camera: false);
    expect(covers(), ['cover-0.jpg']);
    // The first cover was uploaded before the server refused the walk.
    await restart(
      (i) => i.copyWith(
        state: WalkItemState.needsFix,
        photo: i.photo!.copyWith(
          fileId: 'old',
          uploaded: true,
          completed: true,
        ),
        lastError: const QueueError('photo_failed', field: 'photos.0'),
      ),
    );
    c().setPublicPlace(true);
    expect(s().canSend, isFalse, reason: 'the refused photo');

    photoAnswer('b');
    await c().pickPhoto(camera: false);
    expect(covers(), ['cover-1.jpg']);
    expect(s().photoFile!.readAsStringSync(), 'b');
    expect(s().item.photo!.n, 1);
    expect(s().item.photo!.fileId, isNull);
    expect(s().item.lastError, isNull);
    expect(s().canSend, isTrue);

    final item = (await c().prepare())!;
    final engine = container.read(walkSyncEngineProvider);
    await engine.sendWalk(item);
    await engine.runOnce(walkUid);
    expect(w.files.fileKeys, ['w1-p1-0']);
    expect(w.walks.submits.single.body['coverFileId'], isNot('old'));
  });

  test('an unusable photo says so and keeps the one before', () async {
    await put(w.item());
    await load();
    photoAnswer('a');
    await c().pickPhoto(camera: false);
    w.compressor.failWith = ImageCompressError.unreadable;
    photoAnswer('b');
    await c().pickPhoto(camera: false);
    expect(s().photoFailed, isTrue);
    expect(s().photoBusy, isFalse);
    expect(s().photoFile!.readAsStringSync(), 'a');
  });

  test('closing the app keeps the text, the photo and the cuts', () async {
    await put(w.item());
    await load();
    photoAnswer('a');
    await c().pickPhoto(camera: false);
    c()
      ..setName('Hồ thông Tà Nung')
      ..setDescription('Sương sớm')
      ..setArea(farArea)
      ..setPublicPlace(true)
      ..trimHead(50);
    await restart();
    expect(s().item.name, 'Hồ thông Tà Nung');
    expect(s().item.description, 'Sương sớm');
    expect(s().item.areaCode, 'far');
    expect(s().item.trimHeadM, 50);
    expect(s().photoFile!.readAsStringSync(), 'a');
    // Confirmed anew each time.
    expect(s().publicPlace, isFalse);
  });

  test('editing the refused field clears what the server said', () async {
    await put(
      w.item(
        name: 'Hồ',
        state: WalkItemState.needsFix,
        lastError: const QueueError('contact_leak', field: 'name'),
      ),
    );
    await load();
    c().setDescription('Sương sớm');
    expect(s().item.lastError, isNotNull);
    c().setName('Hồ thông');
    expect(s().item.lastError, isNull);
  });

  test('an empty description is not sent', () async {
    await put(w.item());
    await load();
    photoAnswer('a');
    await c().pickPhoto(camera: false);
    c()
      ..setName(' Hồ thông ')
      ..setDescription('  ')
      ..setPublicPlace(true);
    final engine = container.read(walkSyncEngineProvider);
    await engine.sendWalk((await c().prepare())!);
    await engine.runOnce(walkUid);
    final body = w.walks.submits.single.body;
    expect(body['name'], 'Hồ thông');
    expect(body, isNot(contains('description')));
  });

  test('only a walk of the user that waits for them opens', () async {
    await put(w.item(id: 'queued', state: WalkItemState.queued));
    await put(w.item(id: 'other', uid: 'b'));
    expect(await load('queued'), isNull);
    expect(await load('other'), isNull);
    expect(await load('missing'), isNull);
    expect(await load(''), isNull);
  });

  test('a walk that went away meanwhile is not sent', () async {
    await put(w.item(fill: true));
    await load();
    c().trimHead(20);
    await store.remove('w1');
    expect(await c().prepare(), isNull);
    expect(await container.read(walkReviewProvider('w1').future), isNull);
  });
}
