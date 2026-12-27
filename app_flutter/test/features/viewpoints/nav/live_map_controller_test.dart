// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/viewpoints/nav/live_map_controller.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';

import '../../../support/nav_world.dart';

class _World {
  _World(this.async, {bool granted = true}) {
    if (granted) location.status = LocationPermissionStatus.granted;
    container = ProviderContainer(
      overrides: [
        locationRepositoryProvider.overrideWithValue(location),
        compassProvider.overrideWithValue(compass),
      ],
    );
    addTearDown(container.dispose);
    screen = container.listen(
      liveMapControllerProvider('s1'),
      (_, next) => updates.add(next),
    );
  }

  final FakeAsync async;
  final location = FakeLocationRepository();
  final compass = FakeCompass();
  final updates = <LiveMapState>[];
  late final ProviderContainer container;
  late final ProviderSubscription<LiveMapState> screen;

  LiveMapController get c =>
      container.read(liveMapControllerProvider('s1').notifier);
  LiveMapState get s => container.read(liveMapControllerProvider('s1'));
  bool get reading => location.watched || compass.listened;

  void start([NavTarget? target]) {
    c.start(target: target);
    async.flushMicrotasks();
  }

  void fix({double east = 0, double north = 0, double accuracyM = 5}) {
    location.emit(
      navFix(
        navPoint(east: east, north: north),
        accuracyM: accuracyM,
      ),
    );
    async.flushMicrotasks();
  }

  void turn(int? deg) {
    compass.emit(deg);
    async.flushMicrotasks();
  }
}

void _test(String name, void Function(_World w) body, {bool granted = true}) =>
    test(
      name,
      () => fakeAsync((async) => body(_World(async, granted: granted))),
    );

void main() {
  final spot = SpotNavTarget(navSpot(radiusM: 50));

  _test('opening the map asks nothing and reads nothing', (w) {
    w.async.elapse(const Duration(minutes: 1));
    expect(w.s.live, isFalse);
    expect(w.location.statusCalls, 0);
    expect(w.location.requestCalls, 0);
    expect(w.reading, isFalse);
  });

  _test(
    'start without permission only says so; allowed, it reads the '
    'position once',
    granted: false,
    (w) {
      w.start(spot);
      expect(w.s.blocked, isTrue);
      expect(w.s.live, isFalse);
      expect(w.location.requestCalls, 0);
      expect(w.reading, isFalse);

      w.c.allow();
      w.async.flushMicrotasks();
      expect(w.location.requestCalls, 1);
      expect(w.s.live, isTrue);
      expect(w.s.blocked, isFalse);
      expect(w.s.target, spot);
      expect(w.location.watchCalls, 1);
      expect(w.compass.listens, 1);
      expect(w.location.precisePurposes, ['mapNavigation']);
    },
  );

  _test('refused: no more card, no target, nothing read', granted: false, (w) {
    w.location.statusAfterRequest = LocationPermissionStatus.denied;
    w.start(spot);
    w.c.allow();
    w.async.flushMicrotasks();
    expect(w.s.blocked, isFalse);
    expect(w.s.target, isNull);
    expect(w.reading, isFalse);
  });

  _test('refused for good: the settings, and on coming back it goes on', (w) {
    w.location.status = LocationPermissionStatus.deniedForever;
    w.start(spot);
    w.c.allow();
    w.async.flushMicrotasks();
    expect(w.location.openSettingsCalls, 1);
    expect(w.location.requestCalls, 0);
    w.c.setForeground(false);
    w.location.status = LocationPermissionStatus.granted;
    w.c.setForeground(true);
    w.async.flushMicrotasks();
    expect(w.s.live, isTrue);
    expect(w.s.target, spot);
  });

  _test('starting twice listens once', (w) {
    w.c.start();
    w.c.start(target: spot);
    w.async.flushMicrotasks();
    w.start(spot);
    expect(w.location.watchCalls, 1);
    expect(w.location.preciseAsks, 1);
  });

  _test('in the background nothing is read; back again it goes on', (w) {
    w.start(spot);
    w.fix(east: 500);
    w.c.setForeground(false);
    expect(w.reading, isFalse);
    w.async.elapse(const Duration(minutes: 5));
    expect(w.s.live, isTrue);
    expect(w.reading, isFalse);
    w.c.setForeground(true);
    expect(w.location.watchCalls, 2);
    expect(w.compass.listened, isTrue);
    expect(w.s.target, spot);
  });

  _test('sent to the background while the OS still asks: nothing is read', (w) {
    w.c.start();
    w.c.setForeground(false);
    w.async.flushMicrotasks();
    expect(w.reading, isFalse);
  });

  _test('closing the map stops the position and the compass', (w) {
    w.start();
    w.screen.close();
    w.async.elapse(Duration.zero);
    expect(w.reading, isFalse);
    expect(w.async.pendingTimers, isEmpty);
  });

  _test('stop ends it all, also while it is starting', (w) {
    w.start(spot);
    w.c.stop();
    expect(w.reading, isFalse);
    expect(w.s.live, isFalse);
    expect(w.s.target, isNull);
    expect(w.async.pendingTimers, isEmpty);

    w.c.start();
    w.c.stop();
    w.async.flushMicrotasks();
    expect(w.reading, isFalse);
    expect(w.s.live, isFalse);
  });

  _test('a broken stream is tried again after 5 seconds', (w) {
    w.start(spot);
    w.location.emitError(StateError('gps'));
    w.async.flushMicrotasks();
    expect(w.s.live, isTrue);
    expect(w.reading, isFalse);
    w.async.elapse(const Duration(seconds: 4));
    expect(w.location.watchCalls, 1);
    w.async.elapse(const Duration(seconds: 1));
    expect(w.location.watchCalls, 2);
    expect(w.reading, isTrue);
  });

  _test('a broken stream without permission: the prompt card', (w) {
    w.start(spot);
    w.location.status = LocationPermissionStatus.serviceOff;
    w.location.emitError(StateError('off'));
    w.async.elapse(const Duration(seconds: 10));
    expect(w.s.live, isFalse);
    expect(w.s.blocked, isTrue);
    expect(w.s.target, spot);
    expect(w.location.watchCalls, 1);
    w.c.allow();
    w.async.flushMicrotasks();
    expect(w.location.openLocationSettingsCalls, 1);
  });

  _test('30 seconds without a position is old; the next one is not', (w) {
    w.start();
    w.fix();
    w.async.elapse(const Duration(seconds: 29));
    expect(w.s.stale, isFalse);
    w.async.elapse(const Duration(seconds: 1));
    expect(w.s.stale, isTrue);
    w.fix();
    expect(w.s.stale, isFalse);
  });

  _test('arriving keeps the target and the live position', (w) {
    w.start(spot);
    w.fix(east: 200);
    expect(w.s.arrived, isFalse);
    w.async.elapse(const Duration(seconds: 1));
    w.fix(east: 40);
    expect(w.s.arrived, isTrue);
    expect(w.s.target, spot);
    expect(w.s.live, isTrue);
    expect(w.reading, isTrue);
    // Looking around does not start it over.
    w.async.elapse(const Duration(seconds: 1));
    w.fix(east: 80);
    expect(w.s.arrived, isTrue);

    w.c.clearTarget();
    expect(w.s.target, isNull);
    expect(w.s.arrived, isFalse);
    expect(w.s.live, isTrue);
    expect(w.reading, isTrue);
  });

  _test('newer data of the same target counts at once', (w) {
    w.start(spot);
    w.fix(east: 60);
    expect(w.s.arrived, isFalse);
    w.c.updateTarget(
      SpotNavTarget(
        spot.spot,
        borders: [
          [
            navPoint(east: 40, north: -40),
            navPoint(east: 90, north: -40),
            navPoint(east: 60, north: 40),
          ],
        ],
      ),
    );
    expect(w.s.arrived, isTrue);
  });

  _test('the compass turns from 10 degrees on, across north too', (w) {
    w.start();
    w.turn(355);
    expect(w.s.headingDeg, 355);
    w.async.elapse(const Duration(seconds: 2));
    w.turn(4);
    w.turn(null);
    w.async.elapse(const Duration(seconds: 2));
    expect(w.s.headingDeg, 355);
    w.turn(5);
    expect(w.s.headingDeg, 5);
  });

  _test('position and compass together: at most one update a second', (w) {
    w.start();
    w.updates.clear();
    for (var tenth = 0; tenth < 100; tenth++) {
      if (tenth % 10 == 5) w.fix(east: tenth / 10);
      w.turn(tenth * 37 % 360);
      w.async.elapse(const Duration(milliseconds: 100));
    }
    expect(w.updates.length, inInclusiveRange(9, 11));
  });

  _test('approximate only: the distance, no compass, no arriving', (w) {
    w.location
      ..preciseNow = false
      ..preciseAfterAsk = false;
    w.start(spot);
    w.fix(accuracyM: 3000);
    expect(w.s.coarse, isTrue);
    expect(w.s.guide!.remainingM, closeTo(0, 1));
    expect(w.s.arrived, isFalse);
    expect(w.compass.listened, isFalse);
  });

  _test('a fix that could be anywhere is left out', (w) {
    w.start();
    w.fix(accuracyM: 900);
    expect(w.s.fix, isNull);
  });
}
