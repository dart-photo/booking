// test/data/spot_walks/track/walk_track_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';

import 'walk_path.dart';

void main() {
  /// Every 50 m east, one a minute, [count] points from [from] metres.
  List<WalkPoint> line(int count, {double from = 0, int t0 = 0}) => [
    for (var i = 0; i < count; i++)
      pointAt(metres(from + i * 50, 0), t0 + i * 60000),
  ];

  test('the gap of an interruption counts for nothing', () {
    final t = WalkTrack(
      startedAt: walkStart,
      points: [...line(3), ...line(3, from: 600, t0: 600000)],
      breaks: const {3},
    );
    expect(t.lengthM, closeTo(200, 0.5));
    expect(t.activeTime, const Duration(minutes: 4));
    expect(t.segments, hasLength(2));
    expect(t.segments.map((s) => s.length), [3, 3]);
  });

  test('an empty walk has no length, time or segments', () {
    final t = WalkTrack(startedAt: walkStart, points: const []);
    expect(t.lengthM, 0);
    expect(t.activeTime, Duration.zero);
    expect(t.segments, isEmpty);
  });

  group('trimWalk', () {
    final t = WalkTrack(
      startedAt: walkStart,
      points: line(21), // 1 km
      breaks: const {10},
    );

    test('moves the start and the breaks with the first point kept', () {
      // The step into the break counts for nothing: 950 m in all.
      final cut = trimWalk(t, headM: 210, tailM: 60);
      expect(cut.points.first.t, 0);
      expect(cut.points.first.at, t.points[5].at);
      expect(
        cut.startedAt,
        walkStart.add(Duration(milliseconds: t.points[5].t)),
      );
      expect(cut.breaks, {5});
      expect(cut.points.last.at, t.points[18].at);
      expect(cut.points.last.t, t.points[18].t - t.points[5].t);
    });

    test('nothing to cut keeps the walk', () {
      expect(trimWalk(t, headM: 0, tailM: 0), t);
    });

    test('more than there is leaves no points', () {
      expect(trimWalk(t, headM: 800, tailM: 400).points, isEmpty);
      expect(trimWalk(t, headM: 5000, tailM: 0).points, isEmpty);
      final empty = WalkTrack(startedAt: walkStart, points: const []);
      expect(trimWalk(empty, headM: 1, tailM: 1).points, isEmpty);
    });
  });

  group('walkTrackBody', () {
    test('rounds, and says mock only when it is', () {
      final body = walkTrackBody(
        WalkTrack(
          startedAt: walkStart,
          points: const [
            WalkPoint(lat: 10.12345678, lng: 106.98765432, acc: 7.36, t: 0),
            WalkPoint(lat: 10.2, lng: 106.3, acc: 5, t: 61500, mock: true),
          ],
        ),
      );
      expect(body, {
        'startedAt': '2026-12-27T03:00:00.000Z',
        'endedAt': '2026-12-27T03:01:01.500Z',
        'points': [
          {'lat': 10.123457, 'lng': 106.987654, 'acc': 7.4, 't': 0},
          {'lat': 10.2, 'lng': 106.3, 'acc': 5.0, 't': 61500, 'mock': true},
        ],
      });
    });

    test('the longest walk fits the body limit', () {
      final body = walkTrackBody(
        WalkTrack(
          startedAt: walkStart,
          points: [
            for (var i = 0; i < walkMaxPoints; i++)
              WalkPoint(
                lat: 10.7712345678 + i * 1e-7,
                lng: 106.6912345678 + i * 1e-7,
                acc: 12.3456,
                t: 10000000 + i,
                mock: true,
              ),
          ],
        ),
      );
      expect(utf8.encode(jsonEncode(body)).length, lessThan(512 * 1024));
    });
  });

  test('toString never prints coordinates', () {
    final t = WalkTrack(startedAt: walkStart, points: line(2));
    expect('$t ${t.points.first}', isNot(contains('10.')));
  });
}
