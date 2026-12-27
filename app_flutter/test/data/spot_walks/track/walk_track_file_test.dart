// test/data/spot_walks/track/walk_track_file_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';

import 'walk_path.dart';

WalkPoint point({required int t}) => pointAt(origin, t);

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('walk_track');
    file = File('${dir.path}/a/track.jsonl');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<WalkTrack> read() async => (await WalkTrackFile.read(file))!;

  test('one line per thing, read back as it was', () async {
    final f = WalkTrackFile(file);
    await f.begin(walkStart);
    await f.append(point(t: 0));
    await f.markBreak();
    await f.markBreak();
    await f.append(point(t: 5000));
    await f.close();

    final lines = file.readAsLinesSync().map(jsonDecode).toList();
    expect(lines, hasLength(4));
    expect(lines.first, {'v': 1, 'startedAt': '2026-12-27T03:00:00.000Z'});
    expect(lines[2], {'break': true});
    expect(
      await read(),
      WalkTrack(
        startedAt: walkStart,
        points: [point(t: 0), point(t: 5000)],
        breaks: const {1},
      ),
    );
  });

  test('a break without a point before or after it is none', () async {
    final f = WalkTrackFile(file);
    await f.begin(walkStart);
    await f.markBreak();
    await f.append(point(t: 0));
    await f.markBreak();
    await f.close();
    expect((await read()).breaks, isEmpty);
  });

  test('the app killed in the middle of a line', () async {
    final head = jsonEncode({'v': 1, 'startedAt': walkStart.toIso8601String()});
    final p1 = point(t: 0), p2 = point(t: 9000);
    file.parent.createSync();
    await file.writeAsString(
      '$head\n${jsonEncode(p1.toJson())}\n${jsonEncode(p2.toJson())}\n'
      '{"lat":10.7',
      flush: true,
    );
    expect((await read()).points, [p1, p2]);
  });

  test('a point is readable at once, before any flush or close', () async {
    final f = WalkTrackFile(file, now: () => walkStart);
    await f.begin(walkStart);
    await f.append(point(t: 9000));
    await f.append(point(t: 4000)); // the clock went back
    expect((await read()).points.map((p) => p.t), [9000, 9000]);
    await f.close();
  });

  test('overlapping calls keep their order', () async {
    final f = WalkTrackFile(file);
    await Future.wait([
      f.begin(walkStart),
      for (var i = 0; i < 50; i++) f.append(point(t: i)),
      f.close(),
    ]);
    expect((await read()).points.map((p) => p.t), [
      for (var i = 0; i < 50; i++) i,
    ]);
  });

  test('no file, no header or another version is no walk', () async {
    expect(await WalkTrackFile.read(file), isNull);
    file.parent.createSync();
    for (final text in [
      '',
      '{"v":2,"startedAt":"2026-12-27T03:00:00Z"}',
      'x',
    ]) {
      file.writeAsStringSync(text);
      expect(await WalkTrackFile.read(file), isNull, reason: text);
    }
  });

  test('replace swaps the whole file and leaves no temporary one', () async {
    final f = WalkTrackFile(file);
    await f.begin(walkStart);
    await f.append(point(t: 0));
    final other = WalkTrack(
      startedAt: walkStart.add(const Duration(hours: 1)),
      points: [point(t: 0), point(t: 1), point(t: 2)],
      breaks: const {2},
    );
    await f.replace(other);
    expect(await read(), other);
    expect(file.parent.listSync(), hasLength(1));
    await expectLater(f.append(point(t: 3)), throwsStateError);
  });
}
