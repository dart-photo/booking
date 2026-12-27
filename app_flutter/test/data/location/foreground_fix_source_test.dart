// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/foreground_fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';

const _notice = FixNotice(title: 't', body: 'b');

class _Rig {
  _Rig(this.async, {FakeLocationRepository? location})
    : location =
          location ??
          FakeLocationRepository(
            status: LocationPermissionStatus.granted,
            position: (lat: 10, lng: 106),
          ) {
    final clock = async.getClock(DateTime.utc(2026, 12, 27));
    source = ForegroundFixSource(location: this.location, now: clock.now)
      ..fixes.listen(fixes.add)
      ..stops.listen(stops.add);
  }

  final FakeAsync async;
  final FakeLocationRepository location;
  late final ForegroundFixSource source;
  final fixes = <LocationFix>[];
  final stops = <FixStop>[];

  void start(FixMode mode) {
    source.start(mode, _notice);
    async.flushMicrotasks();
  }

  void wait(Duration d) => async
    ..elapse(d)
    ..flushMicrotasks();
}

void _go(List<AppLifecycleState> states) => states.forEach(
  TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged,
);

void _background() => _go(const [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
]);

void _front() => _go(const [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a low-power fix at once, then one per cadence', () {
    fakeAsync((async) {
      final rig = _Rig(async)..start(FixMode.waitStill);
      expect(rig.fixes, hasLength(1));
      rig.wait(const Duration(seconds: 119));
      expect(rig.fixes, hasLength(1));
      rig.wait(const Duration(seconds: 1));
      expect(rig.fixes, hasLength(2));
      expect(rig.location.highAccuracyFixCalls, 0);
      rig.source.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('a faster mode counts from the last fix', () {
    fakeAsync((async) {
      final rig = _Rig(async)..start(FixMode.waitStill);
      rig.wait(const Duration(seconds: 10));
      rig.source.setMode(FixMode.routeNear, _notice);
      rig.wait(const Duration(seconds: 5));
      expect(rig.fixes, hasLength(1));
      rig.wait(const Duration(seconds: 1));
      expect(rig.fixes, hasLength(2));

      // Overdue in the new mode: at once.
      rig.source.setMode(FixMode.waitStill, _notice);
      rig.wait(const Duration(seconds: 100));
      rig.source.setMode(FixMode.routeNear, _notice);
      async.flushMicrotasks();
      expect(rig.fixes, hasLength(3));
      rig.source.dispose();
    });
  });

  test('in the background it takes nothing; back in front it goes on', () {
    fakeAsync((async) {
      final rig = _Rig(async)..start(FixMode.routeNear);
      _background();
      expect(async.pendingTimers, isEmpty);
      rig.wait(const Duration(hours: 1));
      expect(rig.location.fixCalls, 1);
      _front();
      async.flushMicrotasks();
      expect(rig.fixes, hasLength(2));
      rig.source.dispose();
    });
  });

  test('a fix that comes after stop is dropped', () {
    fakeAsync((async) {
      final rig = _Rig(async);
      rig.source.start(FixMode.waitStill, _notice);
      rig.source.stop();
      rig.wait(const Duration(minutes: 5));
      expect(rig.fixes, isEmpty);
      expect(async.pendingTimers, isEmpty);
      rig.source.dispose();
    });
  });

  test('without permission it takes no fix and says so', () {
    fakeAsync((async) {
      final rig = _Rig(async);
      rig.location.status = LocationPermissionStatus.denied;
      rig.start(FixMode.waitStill);
      expect(rig.location.fixCalls, 0);
      expect(rig.stops, [FixStop.permission]);
      rig.wait(const Duration(minutes: 5));
      expect(rig.location.fixCalls, 0);

      // Given back: a new start works; taken away while running: a stop.
      rig.location.status = LocationPermissionStatus.granted;
      rig.start(FixMode.waitStill);
      expect(rig.fixes, hasLength(1));
      rig.location.status = LocationPermissionStatus.serviceOff;
      rig.wait(const Duration(minutes: 2));
      expect(rig.stops, [FixStop.permission, FixStop.permission]);
      rig.source.dispose();
    });
  });

  test('no signal, or a platform error, waits for the next one', () {
    fakeAsync((async) {
      final print = debugPrint;
      debugPrint = (_, {wrapWidth}) {};
      addTearDown(() => debugPrint = print);
      final location = _ThrowsOnce();
      final rig = _Rig(async, location: location)..start(FixMode.waitStill);
      expect(rig.fixes, isEmpty);
      rig.wait(const Duration(minutes: 2)); // position is null: no signal
      expect(rig.fixes, isEmpty);
      expect(rig.stops, isEmpty);
      location.position = (lat: 10, lng: 106);
      rig.wait(const Duration(minutes: 2));
      expect(rig.fixes, hasLength(1));
      rig.source.dispose();
    });
  });
}

class _ThrowsOnce extends FakeLocationRepository {
  _ThrowsOnce() : super(status: LocationPermissionStatus.granted);
  bool _thrown = false;

  @override
  Future<LocationFix?> currentFix({
    bool highAccuracy = false,
    Duration timeout = const Duration(seconds: 10),
  }) {
    if (!_thrown) {
      _thrown = true;
      throw StateError('platform channel bug');
    }
    return super.currentFix(highAccuracy: highAccuracy, timeout: timeout);
  }
}
