import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/location/native_fix_source.dart';

const _methods = MethodChannel('presence_location');
const _events = EventChannel('presence_location/events');
const _notice = FixNotice(title: 'Đang sẵn sàng nhận việc', body: 'Nội dung');

const _fix = <String, Object?>{
  'type': 'fix',
  'lat': 10.77,
  'lng': 106.69,
  'accuracyM': 35.0,
  'atMs': 1767225600000,
  'batteryPct': 14,
  'charging': false,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late List<String> listens;
  MockStreamHandlerEventSink? sink;
  late NativeFixSource source;

  setUp(() {
    calls = [];
    listens = [];
    sink = null;
    messenger.setMockMethodCallHandler(_methods, (call) async {
      calls.add(call);
      return null;
    });
    messenger.setMockStreamHandler(
      _events,
      MockStreamHandler.inline(
        onListen: (_, s) {
          listens.add('listen');
          sink = s;
        },
        onCancel: (_) => listens.add('cancel'),
      ),
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(_methods, null);
      messenger.setMockStreamHandler(_events, null);
    });
    source = NativeFixSource(stopLabel: 'Tắt', channelName: 'Vị trí');
  });

  const expected = {
    FixMode.waitStill: (300000, 'low'),
    FixMode.waitMoving: (120000, 'low'),
    FixMode.routeFar: (60000, 'balanced'),
    FixMode.routeMid: (30000, 'balanced'),
    FixMode.routeNear: (16000, 'high'),
  };

  for (final mode in FixMode.values) {
    test('${mode.name}: interval, priority, no least distance', () async {
      await source.start(mode, _notice);
      await source.setMode(mode, _notice);
      final (interval, priority) = expected[mode]!;
      expect(calls.map((c) => c.method), ['start', 'setMode']);
      for (final c in calls) {
        expect(c.arguments, {
          'intervalMs': interval,
          'minDistanceM': 0,
          'priority': priority,
          'title': 'Đang sẵn sàng nhận việc',
          'body': 'Nội dung',
          'stopLabel': 'Tắt',
          'channelName': 'Vị trí',
        });
      }
    });
  }

  test('stop, prompt and done', () async {
    await source.stop();
    await source.prompt(title: 'Pin', body: 'Yếu');
    await source.done();
    expect(calls.map((c) => c.method), ['stop', 'prompt', 'done']);
    expect(calls[1].arguments, {'title': 'Pin', 'body': 'Yếu'});
  });

  test('a fix carries its accuracy, time and battery', () async {
    final fixes = <LocationFix>[];
    final sub = source.fixes.listen(fixes.add);
    await pumpEventQueue();
    sink!.success(_fix);
    await pumpEventQueue();
    final f = fixes.single;
    expect((f.lat, f.lng, f.accuracyM), (10.77, 106.69, 35.0));
    expect(f.at, DateTime.utc(2026));
    expect((f.batteryPct, f.charging), (14, false));
    await sub.cancel();
  });

  test('a device that does not know its battery still gives fixes', () async {
    final fixes = <LocationFix>[];
    final sub = source.fixes.listen(fixes.add);
    await pumpEventQueue();
    sink!.success({..._fix, 'batteryPct': null, 'charging': null});
    await pumpEventQueue();
    expect((fixes.single.batteryPct, fixes.single.charging), (null, null));
    await sub.cancel();
  });

  test('why it stopped', () async {
    final stops = <FixStop>[];
    final sub = source.stops.listen(stops.add);
    await pumpEventQueue();
    for (final reason in ['permission', 'stoppedByUser', 'stoppedBySystem']) {
      sink!.success({'type': 'stopped', 'reason': reason});
    }
    await pumpEventQueue();
    expect(stops, FixStop.values);
    await sub.cancel();
  });

  test('malformed events are dropped, the next good one comes', () async {
    final fixes = <LocationFix>[];
    final stops = <FixStop>[];
    final errors = <Object>[];
    final subs = [
      source.fixes.listen(fixes.add, onError: errors.add),
      source.stops.listen(stops.add, onError: errors.add),
    ];
    await pumpEventQueue();
    for (final event in <Object?>[
      null,
      'fix',
      42,
      const <Object?>[],
      const <String, Object?>{},
      const {'type': 'other'},
      const {'type': 'fix'},
      for (final field in ['type', 'lat', 'lng', 'accuracyM', 'atMs'])
        {..._fix}..remove(field),
      {..._fix, 'lat': '10.77'},
      {..._fix, 'lat': double.nan},
      {..._fix, 'lng': 181.0},
      {..._fix, 'accuracyM': -1.0},
      {..._fix, 'atMs': 'now'},
      const {'type': 'stopped'},
      const {'type': 'stopped', 'reason': 7},
      const {'type': 'stopped', 'reason': 'unknown'},
    ]) {
      sink!.success(event);
    }
    await pumpEventQueue();
    expect(fixes, isEmpty);
    expect(stops, isEmpty);

    sink!.success(_fix);
    await pumpEventQueue();
    expect(fixes, hasLength(1));
    expect(errors, isEmpty);
    for (final s in subs) {
      await s.cancel();
    }
  });

  test('both streams share one platform listener', () async {
    final a = source.fixes.listen((_) {});
    final b = source.stops.listen((_) {});
    await pumpEventQueue();
    expect(listens, ['listen']);
    await a.cancel();
    await pumpEventQueue();
    expect(listens, ['listen']);
    await b.cancel();
    await pumpEventQueue();
    expect(listens, ['listen', 'cancel']);
  });
}
