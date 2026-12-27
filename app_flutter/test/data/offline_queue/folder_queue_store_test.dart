// test/data/offline_queue/folder_queue_store_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/offline_queue/folder_queue_store.dart';

import 'fake_entry.dart';

void main() {
  late Directory root;
  late FolderQueueStore<FakeEntry> store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('folder_queue_');
    store = FolderQueueStore(
      root,
      folder: 'things',
      fromJson: FakeEntry.fromJson,
    );
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  File itemFile(String id) => File('${root.path}/things/$id/item.json');
  File tmpFile(String id) => File('${root.path}/things/$id/item.json.tmp');

  test('put writes <root>/<folder>/<clientId>/item.json and leaves no '
      'temporary file', () async {
    await store.put(FakeEntry.at('a'));
    expect(store.folderOf('a').path, '${root.path}/things/a');
    expect(
      (jsonDecode(itemFile('a').readAsStringSync()) as Map)['clientId'],
      'a',
    );
    expect(tmpFile('a').existsSync(), isFalse);
  });

  test('a write goes through the temporary file: when that fails the '
      'previous item.json is intact', () async {
    await store.put(FakeEntry.at('a'));
    // A folder in the way of the temporary file makes the write fail.
    Directory(tmpFile('a').path).createSync();
    await expectLater(
      store.put(FakeEntry.at('a', attempts: 5)),
      throwsA(isA<FileSystemException>()),
    );
    expect((await store.read('a'))!.attempts, 0);

    // A failed write does not block the next one.
    Directory(tmpFile('a').path).deleteSync();
    await store.put(FakeEntry.at('a', attempts: 6));
    expect((await store.read('a'))!.attempts, 6);
  });

  test('a folder without a readable item.json is not an item', () async {
    await store.put(FakeEntry.at('a'));
    store.folderOf('empty').createSync();
    store.folderOf('torn').createSync();
    tmpFile('torn').writeAsStringSync('{"clientId"');
    store.folderOf('broken').createSync();
    itemFile('broken').writeAsStringSync('{"clientId": 1}');

    expect(idsOf(await store.listAll()), ['a']);
    expect(idsOf(await store.list('u-me')), ['a']);
    for (final id in ['empty', 'torn', 'broken', 'missing']) {
      expect(await store.read(id), isNull, reason: id);
    }
  });

  test('update after remove answers false and does not bring the folder '
      'back', () async {
    final item = FakeEntry.at('a');
    await store.put(item);
    expect(await store.update(FakeEntry.at('a', attempts: 1)), isTrue);
    expect((await store.read('a'))!.attempts, 1);

    await store.remove('a');
    expect(await store.update(item), isFalse);
    expect(store.folderOf('a').existsSync(), isFalse);
  });

  test(
    'update does not turn a folder without item.json into an item',
    () async {
      store.folderOf('a').createSync(recursive: true);
      expect(await store.update(FakeEntry.at('a')), isFalse);
      expect(await store.listAll(), isEmpty);
    },
  );

  test('remove deletes everything in the folder', () async {
    await store.put(FakeEntry.at('a'));
    File('${store.folderOf('a').path}/p0.jpg').writeAsBytesSync([1]);
    await store.remove('a');
    expect(store.folderOf('a').existsSync(), isFalse);
    await store.remove('a');
  });

  test('list is one owner, listAll every owner, both oldest first', () async {
    expect(await store.listAll(), isEmpty);
    await store.put(FakeEntry.at('c', minute: 2));
    await store.put(FakeEntry.at('b', uid: 'u-other', minute: 1));
    await store.put(FakeEntry.at('a'));
    expect(idsOf(await store.list('u-me')), ['a', 'c']);
    expect(idsOf(await store.listAll()), ['a', 'b', 'c']);
    expect(await store.hasItems('u-other'), isTrue);
    expect(await store.hasItems('u-none'), isFalse);
  });

  test('two stores with other folder names do not see each other', () async {
    final other = FolderQueueStore(
      root,
      folder: 'others',
      fromJson: FakeEntry.fromJson,
    );
    await store.put(FakeEntry.at('a'));
    expect(await other.listAll(), isEmpty);
  });

  test('watch emits now and after each change of that owner', () async {
    final seen = <List<String>>[];
    final sub = store.watch('u-me').listen((l) => seen.add(idsOf(l)));
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));
    await settle();
    await store.put(FakeEntry.at('a'));
    await settle();
    await store.put(FakeEntry.at('b', uid: 'u-other'));
    await settle();
    await store.update(FakeEntry.at('a', attempts: 1));
    await settle();
    await store.remove('a');
    await settle();
    expect(seen, [
      <String>[],
      ['a'],
      ['a'],
      <String>[],
    ]);
    expect(store.hasWatchers, isTrue);
    await sub.cancel();
    expect(store.hasWatchers, isFalse);
  });
}
