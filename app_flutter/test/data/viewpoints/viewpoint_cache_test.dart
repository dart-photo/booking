// test/data/viewpoints/viewpoint_cache_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/viewpoints/viewpoint_cache.dart';

import 'viewpoint_fixtures.dart';

void main() {
  late Directory root;
  late ViewpointDiskCache cache;

  setUp(() {
    root = Directory.systemTemp.createTempSync('vp_cache_');
    cache = ViewpointDiskCache(root);
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('nothing cached reads null', () async {
    expect(await cache.read('s1'), isNull);
  });

  test('write then read round-trips and marks fromDisk', () async {
    final at = DateTime.utc(2026, 12, 18, 9);
    await cache.write('s1', spotViewpointsJson(), fetchedAt: at);
    final v = (await cache.read('s1'))!;
    expect(v.fromDisk, isTrue);
    expect(v.fetchedAt, at);
    expect(v.viewpoints.map((p) => p.id), ['v1', 'v2']);
    expect(File('${root.path}/viewpoints_cache/s1.json').existsSync(), isTrue);
  });

  test('walkNeeded survives the disk copy', () async {
    await cache.write('s1', {...spotViewpointsJson(), 'walkNeeded': true});
    expect((await cache.read('s1'))!.walkNeeded, isTrue);
  });

  test('a torn temp file is ignored', () async {
    await cache.write('s1', spotViewpointsJson());
    File('${root.path}/viewpoints_cache/s2.json.tmp')
        .writeAsStringSync('{"fetchedAt": "2026-');
    expect(await cache.read('s2'), isNull);
    expect((await cache.read('s1'))!.viewpoints, hasLength(2));
  });

  test('a corrupt file reads null', () async {
    Directory('${root.path}/viewpoints_cache').createSync(recursive: true);
    File('${root.path}/viewpoints_cache/s1.json').writeAsStringSync('{oops');
    expect(await cache.read('s1'), isNull);
  });

  test('a second write replaces the first', () async {
    await cache.write('s1', spotViewpointsJson());
    await cache.write(
      's1',
      spotViewpointsJson(viewpoints: [publicViewpointJson('v9')]),
    );
    expect((await cache.read('s1'))!.viewpoints.single.id, 'v9');
  });
}
