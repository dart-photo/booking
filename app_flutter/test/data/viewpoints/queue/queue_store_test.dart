// test/data/viewpoints/queue/queue_store_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

final _t0 = DateTime.utc(2026, 12, 19, 8);

QueueItem _item(
  String clientId, {
  String uid = 'u-me',
  DateTime? createdAt,
  int photos = 1,
}) {
  final at = createdAt ?? _t0;
  return QueueItem(
    clientId: clientId,
    ownerUid: uid,
    kind: QueueKind.create,
    spotId: 'spot-1',
    spotName: 'Cầu Rồng',
    fields: ViewpointFields(
      name: 'Góc lan can',
      point: const MapPoint(lat: 16.06, lng: 108.22),
      capturedAt: at,
    ),
    photos: [
      for (var n = 0; n < photos; n++)
        QueuedPhoto(n: n, fileName: 'p$n.jpg', sizeBytes: 3, capturedAt: at),
    ],
    submit: true,
    step: QueueStep.photos,
    state: QueueState.queued,
    nextAttemptAt: at,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  late Directory root;
  late ViewpointQueueStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('vp_queue_');
    store = ViewpointQueueStore(root);
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  File source(String name) =>
      File('${root.path}/$name')..writeAsBytesSync([1, 2, 3]);

  Directory folder(String clientId) =>
      Directory('${root.path}/viewpoint_queue/$clientId');

  test('enqueue writes item.json and p0.jpg and deletes the source', () async {
    final src = source('picked.jpg');
    final item = _item('c1');
    await store.enqueue(item, [src]);

    expect(File('${folder('c1').path}/item.json').existsSync(), isTrue);
    final photo = store.photoFile(item, item.photos.single);
    expect(photo.path, '${folder('c1').path}/p0.jpg');
    expect(photo.readAsBytesSync(), [1, 2, 3]);
    expect(src.existsSync(), isFalse);
    expect(await store.list('u-me'), [item]);
    expect(await store.hasItems('u-me'), isTrue);
    expect(await store.hasItems('u-other'), isFalse);
  });

  test('round-trips every field', () async {
    final item = QueueItem(
      clientId: 'c2',
      ownerUid: 'u-me',
      kind: QueueKind.edit,
      spotId: 'spot-1',
      spotName: 'Cầu Rồng',
      viewpointId: 'vp_9',
      version: 4,
      fields: ViewpointFields(
        name: 'Góc lan can',
        description: 'Sát mép cầu',
        point: const MapPoint(lat: 16.06, lng: 108.22),
        accuracyM: 4,
        floorCode: 'f2',
        zoneId: 'z1',
        headingDeg: 270,
        bestTimes: const [BestTime.sunset],
        bestMonths: const [1, 2],
        needsTicket: true,
        accessNote: 'Đi cầu thang trái',
        capturedAt: _t0,
      ),
      keptPhotos: [PhotoRef(fileId: 'f-old', capturedAt: _t0, headingDeg: 90)],
      photos: [
        QueuedPhoto(
          n: 0,
          fileName: 'p0.jpg',
          sizeBytes: 1234,
          headingDeg: 12,
          capturedAt: _t0,
          fileId: 'f-1',
          fileAttempt: 2,
          presignedAt: _t0.add(const Duration(minutes: 1)),
          uploaded: true,
          completed: true,
        ),
      ],
      submit: false,
      frozenBody: const {
        'clientId': 'c2',
        'photos': [
          {'fileId': 'f-1'},
        ],
      },
      step: QueueStep.patch,
      state: QueueState.needsFix,
      attempts: 3,
      nextAttemptAt: _t0.add(const Duration(seconds: 40)),
      lastError: const QueueError('outside_spot', field: 'point'),
      notReadyCount: 2,
      createdAt: _t0,
      updatedAt: _t0.add(const Duration(minutes: 2)),
    );
    await store.put(item);
    final back = (await store.list('u-me')).single;
    expect(back, item);
    expect(back.frozenBody, item.frozenBody);
    expect(back.photos.single.presignedAt, item.photos.single.presignedAt);
    expect(back.lastError?.field, 'point');
    // And through JSON text, as on disk.
    expect(
      QueueItem.fromJson(
        jsonDecode(jsonEncode(item.toJson())) as Map<String, Object?>,
      ),
      item,
    );
  });

  test('a torn write leaves the previous item.json', () async {
    final item = _item('c3');
    await store.put(item);
    File('${folder('c3').path}/item.json.tmp')
        .writeAsStringSync('{"clientId": "c3", "ownerUid": "u-');
    // A folder whose first write never got renamed is skipped.
    Directory('${root.path}/viewpoint_queue/c4').createSync(recursive: true);
    File('${root.path}/viewpoint_queue/c4/item.json.tmp')
        .writeAsStringSync('{"clientId"');
    expect(await store.list('u-me'), [item]);

    // The next put replaces the leftover.
    final next = item.copyWith(attempts: 1);
    await store.put(next);
    expect(await store.list('u-me'), [next]);
  });

  test('items of another uid are not listed', () async {
    await store.put(_item('c5', uid: 'u-other'));
    await store.put(_item('c6'));
    expect([for (final i in await store.list('u-me')) i.clientId], ['c6']);
  });

  test('list is oldest first', () async {
    await store.put(_item('b', createdAt: _t0.add(const Duration(hours: 1))));
    await store.put(_item('c', createdAt: _t0.add(const Duration(hours: 2))));
    await store.put(_item('a', createdAt: _t0));
    expect(
      [for (final i in await store.list('u-me')) i.clientId],
      ['a', 'b', 'c'],
    );
  });

  test('remove deletes the folder', () async {
    final item = _item('c7');
    await store.enqueue(item, [source('x.jpg')]);
    await store.remove('c7');
    expect(folder('c7').existsSync(), isFalse);
    expect(await store.list('u-me'), isEmpty);
  });

  test('watch emits after every put, enqueue and remove of that uid', () async {
    final seen = <List<String>>[];
    final sub = store
        .watch('u-me')
        .listen((items) => seen.add([for (final i in items) i.clientId]));
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));
    await settle();
    await store.enqueue(_item('c8'), [source('y.jpg')]);
    await settle();
    await store.put(_item('c9', uid: 'u-other'));
    await settle();
    await store.put(_item('c10', createdAt: _t0.add(const Duration(hours: 1))));
    await settle();
    await store.remove('c8');
    await settle();
    await sub.cancel();
    expect(seen, [
      <String>[],
      ['c8'],
      ['c8', 'c10'],
      ['c10'],
    ]);
  });

  test('photoProgress counts completed photos while uploading', () {
    final item = _item('c11', photos: 3);
    expect(item.photoProgress, (done: 0, total: 3));
    final one = item.copyWith(
      photos: [
        item.photos[0].copyWith(completed: true),
        ...item.photos.skip(1),
      ],
    );
    expect(one.photoProgress, (done: 1, total: 3));
    expect(one.copyWith(step: QueueStep.create).photoProgress, isNull);
  });
}
