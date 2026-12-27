import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/foreground_fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/instant_work/presence_tracker.dart';

import '../../support/fake_fix_source.dart';
import '../../support/fake_instant_repository.dart';
import '../../support/instant_work_world.dart';

/// Degrees of latitude per metre (about).
const _degPerM = 1 / 111195.0;

/// [metres] north of the meet point (Tao Đàn).
LocationFix _at(double metres) => LocationFix(
  lat: taoDan.lat + metres * _degPerM,
  lng: taoDan.lng,
  accuracyM: 35,
);

/// The signed-in photographer; the test switches it.
class _Account extends Notifier<String?> {
  @override
  String? build() => 'me';

  void to(String? uid) => state = uid;
}

final _account = NotifierProvider<_Account, String?>(_Account.new);

class _Rig {
  _Rig({LiveShutterState? presence, InstantRequest? job}) {
    if (presence != null) repo.emitPresence(presence);
    if (job != null) repo.emitRequest(job.id, job);
    container = ProviderContainer(
      overrides: [
        instantRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => now),
        fixSourceProvider.overrideWithValue(source),
        presenceAccountProvider.overrideWith((ref) => ref.watch(_account)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(presenceTrackerProvider, (_, _) {});
  }

  /// Waiting for a job, switched on ten minutes ago.
  static Future<_Rig> waiting() async {
    final rig = _Rig(
      presence: presenceOf(
        online: true,
        heartbeatAt: instantNow.subtract(const Duration(minutes: 10)),
      ),
    );
    await pumpEventQueue();
    return rig;
  }

  static Future<_Rig> onJob(InstantStatus status, {bool online = false}) async {
    final rig = _Rig(
      presence: presenceOf(online: online, activeRequestId: 'req1'),
      job: jobRequestOf('req1', status: status),
    );
    await pumpEventQueue();
    return rig;
  }

  final repo = FakeInstantRepository();
  final source = FakeFixSource();
  DateTime now = instantNow;
  late final ProviderContainer container;

  PresenceTracker get tracker =>
      container.read(presenceTrackerProvider.notifier);
  PresenceTrackerState get state => container.read(presenceTrackerProvider);

  int get heartbeats => repo.callsOf('heartbeat').length;
  int get tracks => repo.callsOf('shareTrack').length;
  Iterable<InstantCall> get switches => repo.callsOf('setLiveShutter');

  /// [after] passes, then a fix comes and is handled.
  Future<void> fix(double metres, {Duration after = Duration.zero}) async {
    now = now.add(after);
    source.emit(_at(metres));
    await pumpEventQueue();
  }

  Future<void> status(InstantStatus status) async {
    repo.emitRequest('req1', jobRequestOf('req1', status: status));
    await pumpEventQueue();
  }
}

void _go(List<AppLifecycleState> states) => states.forEach(
  TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged,
);

void _background() => _go(const [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
]);

void _front() {
  if (TestWidgetsFlutterBinding.instance.lifecycleState !=
      AppLifecycleState.paused) {
    return;
  }
  _go(const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String?> logs;
  setUp(() {
    logs = [];
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m);
    addTearDown(() => debugPrint = print);
    addTearDown(_front);
  });

  test('online starts waitStill once', () async {
    final rig = await _Rig.waiting();
    rig.repo.emitPresence(presenceOf(online: true, heartbeatAt: rig.now));
    await rig.fix(0);
    expect(rig.source.commands, ['start waitStill']);
    expect(rig.source.notices.single.title, 'Đang sẵn sàng nhận việc');
  });

  test('offline or signed out starts nothing', () async {
    final rig = _Rig(presence: presenceOf());
    await pumpEventQueue();
    expect(rig.source.commands, isEmpty);
    expect(rig.state, const PresenceTrackerState());
  });

  test('waiting: the first fix, then 300 m moves or 15 minutes', () async {
    final rig = await _Rig.waiting();
    await rig.fix(0);
    expect(rig.repo.callsOf('heartbeat').single.args, {
      'lat': taoDan.lat,
      'lng': taoDan.lng,
      // The fix's own accuracy, never a constant.
      'accuracyM': 35.0,
    });

    await rig.fix(200, after: const Duration(minutes: 2));
    expect(rig.heartbeats, 1);
    await rig.fix(350, after: const Duration(minutes: 2));
    expect(rig.source.commands.last, 'setMode waitMoving');
    expect(rig.heartbeats, 2);

    // Two fixes in place end the moving mode; nothing new until 15 minutes.
    await rig.fix(355, after: const Duration(seconds: 61));
    await rig.fix(350, after: const Duration(seconds: 61));
    expect(rig.source.commands.last, 'setMode waitStill');
    expect(rig.heartbeats, 2);
    await rig.fix(350, after: const Duration(minutes: 13));
    expect(rig.heartbeats, 3);
    expect(rig.source.commands, isNot(contains('stop')));
  });

  test('just switched on: the server has the first fix already', () async {
    final rig = _Rig(
      presence: presenceOf(online: true, heartbeatAt: instantNow),
    );
    await pumpEventQueue();
    await rig.fix(0, after: const Duration(seconds: 5));
    expect(rig.heartbeats, 0);
    // It is where the next move is measured from.
    await rig.fix(350, after: const Duration(seconds: 60));
    expect(rig.heartbeats, 1);
  });

  test('assigned then en_route switches mode without stop', () async {
    final rig = await _Rig.waiting();
    rig.repo
      ..emitRequest(
        'req1',
        jobRequestOf('req1', status: InstantStatus.assigned),
      )
      ..emitPresence(presenceOf(online: true, activeRequestId: 'req1'));
    await pumpEventQueue();
    await rig.fix(3500);
    // Before `start_route` there is no track to send to.
    expect(rig.tracks, 0);

    await rig.status(InstantStatus.enRoute);
    await rig.fix(2500, after: const Duration(seconds: 16));
    await rig.fix(900, after: const Duration(seconds: 16));
    expect(rig.source.commands, [
      'start waitStill',
      'setMode routeNear',
      'setMode routeFar',
      'setMode routeMid',
      'setMode routeNear',
    ]);
    expect(rig.source.notices.last.title, 'Đang đến chỗ khách');
    expect(rig.tracks, 2);
    expect(rig.repo.callsOf('shareTrack').first.args['requestId'], 'req1');
    expect(rig.heartbeats, 0);
  });

  test('the point of start_route counts as sent', () async {
    final rig = await _Rig.onJob(InstantStatus.assigned);
    rig.tracker.routeStarted('req1', _at(500));
    await rig.status(InstantStatus.enRoute);
    await rig.fix(400, after: const Duration(seconds: 5));
    expect(rig.tracks, 0);
    await rig.fix(400, after: const Duration(seconds: 11));
    expect(rig.tracks, 1);
  });

  group('every end stops', () {
    for (final status in [
      InstantStatus.arrived,
      InstantStatus.finished,
      InstantStatus.cancelledByCustomer,
    ]) {
      test(status.code, () async {
        final rig = await _Rig.onJob(InstantStatus.enRoute);
        expect(rig.source.commands, ['start routeNear']);
        await rig.status(status);
        expect(rig.source.commands, ['start routeNear', 'stop']);
        await rig.fix(100, after: const Duration(minutes: 2));
        expect(rig.tracks, 0);
        expect(rig.state, const PresenceTrackerState());
      });
    }

    test('cancelled by the photographer: the request is gone', () async {
      final rig = await _Rig.onJob(InstantStatus.enRoute);
      rig.repo
        ..emitRequest('req1', null)
        ..emitPresence(presenceOf());
      await pumpEventQueue();
      expect(rig.source.commands, ['start routeNear', 'stop']);
    });

    test('Live Shutter off', () async {
      final rig = await _Rig.waiting();
      rig.repo.emitPresence(presenceOf());
      await pumpEventQueue();
      expect(rig.source.commands, ['start waitStill', 'stop']);
    });

    test('sign-out', () async {
      final rig = await _Rig.waiting();
      rig.container.read(_account.notifier).to(null);
      await pumpEventQueue();
      expect(rig.source.commands, ['start waitStill', 'stop']);
      expect(rig.state, const PresenceTrackerState());
    });

    test('an arrival this device reported, before the event', () async {
      final rig = await _Rig.onJob(InstantStatus.enRoute, online: true);
      rig.tracker.routeEnded('req1');
      expect(rig.source.commands, ['start routeNear', 'stop']);
    });
  });

  test('arrived while still online waits for the job to end', () async {
    final rig = await _Rig.onJob(InstantStatus.enRoute, online: true);
    await rig.status(InstantStatus.arrived);
    await rig.status(InstantStatus.inProgress);
    expect(rig.source.commands, ['start routeNear', 'stop']);
    await rig.status(InstantStatus.finished);
    expect(rig.source.commands, ['start routeNear', 'stop', 'start waitStill']);
  });

  test('sign-in of another account sends nothing for the old one', () async {
    final rig = await _Rig.waiting();
    final gate = rig.repo.gate = Completer<void>();
    await rig.fix(0);
    await rig.fix(400, after: const Duration(minutes: 2));
    expect(rig.heartbeats, 1); // Hanging; the second fix waits for it.

    // The other account is not online.
    rig.repo.emitPresence(presenceOf());
    rig.container.read(_account.notifier).to('other');
    rig.repo.gate = null;
    gate.complete();
    await pumpEventQueue();
    expect(rig.source.commands.last, 'stop');
    await rig.fix(800, after: const Duration(minutes: 20));
    expect(rig.heartbeats, 1);
    expect(rig.source.doneCalls, 3);
  });

  test('a switch no event has told yet is seen before sending', () async {
    final rig = await _Rig.waiting();
    rig.container.read(_account.notifier).to(null);
    // At once: nothing has flushed the providers.
    rig.source.emit(_at(0));
    await pumpEventQueue();
    expect(rig.heartbeats, 0);
    expect(rig.source.commands.last, 'stop');
  });

  test('offline keeps only the newest', () async {
    final rig = await _Rig.waiting();
    for (final m in [0.0, 400.0, 800.0]) {
      rig.repo.failNext('heartbeat', 'network');
      await rig.fix(m, after: const Duration(minutes: 2));
    }
    final refused = rig.heartbeats;
    expect(refused, 3);

    // The realtime channel is back and the presence is read again.
    rig.repo.emitPresence(presenceOf(online: true));
    await pumpEventQueue();
    expect(rig.heartbeats, refused + 1);
    expect(rig.repo.callsOf('heartbeat').last.args['lat'], _at(800).lat);
    rig.repo.emitPresence(presenceOf(online: true));
    await pumpEventQueue();
    expect(rig.heartbeats, refused + 1);
  });

  test('fixes that come during a send: only the newest follows', () async {
    final rig = await _Rig.onJob(InstantStatus.enRoute);
    final gate = rig.repo.gate = Completer<void>();
    await rig.fix(3000);
    await rig.fix(2000, after: const Duration(seconds: 20));
    await rig.fix(1500, after: const Duration(seconds: 20));
    expect(rig.tracks, 1);
    expect(rig.source.doneCalls, 0); // The CPU stays up for the send.
    rig.repo.gate = null;
    gate.complete();
    await pumpEventQueue();
    expect(rig.tracks, 2);
    expect(rig.repo.callsOf('shareTrack').last.args['lat'], _at(1500).lat);
    expect(rig.source.doneCalls, 3);
  });

  group('not_eligible re-reads presence', () {
    test('switched off elsewhere: stops', () async {
      final repo = _StaleRepository();
      final source = FakeFixSource();
      final container = ProviderContainer(
        overrides: [
          instantRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => instantNow),
          fixSourceProvider.overrideWithValue(source),
          presenceAccountProvider.overrideWithValue('me'),
        ],
      );
      addTearDown(container.dispose);
      container.listen(presenceTrackerProvider, (_, _) {});
      await pumpEventQueue();
      repo.failNext('heartbeat', 'not_eligible');
      source.emit(_at(0));
      await pumpEventQueue();
      expect(repo.reads, 2);
      expect(source.commands, ['start waitStill', 'stop']);
    });

    test('still on: nothing until the next fix', () async {
      final rig = await _Rig.waiting();
      rig.repo.failNext('heartbeat', 'not_eligible');
      await rig.fix(0);
      expect(rig.heartbeats, 1);
      expect(rig.source.commands, ['start waitStill']);
      await rig.fix(0, after: const Duration(minutes: 2));
      expect(rig.heartbeats, 2);
    });
  });

  test('permission stop', () async {
    final rig = await _Rig.waiting();
    rig.source.endBy(FixStop.permission);
    await pumpEventQueue();
    expect(rig.state.stopped, FixStop.permission);
    expect(rig.state.lastFix, isNull);
    rig.repo.emitPresence(presenceOf(online: true));
    await pumpEventQueue();
    expect(rig.source.commands, ['start waitStill']);
    expect(rig.switches, isEmpty);

    // Back from Settings: tried again.
    _background();
    _front();
    await pumpEventQueue();
    expect(rig.source.commands, ['start waitStill', 'start waitStill']);
    expect(rig.state.stopped, isNull);
  });

  group('Tắt from the notification', () {
    test('waiting: Live Shutter goes off, once', () async {
      final rig = await _Rig.waiting();
      rig.source.endBy(FixStop.stoppedByUser);
      await pumpEventQueue();
      expect(rig.switches.single.args['online'], isFalse);
      await rig.fix(0);
      expect(rig.heartbeats, 0);
      expect(rig.source.commands, ['start waitStill']);
    });

    test('en route: only the sharing ends', () async {
      final rig = await _Rig.onJob(InstantStatus.enRoute, online: true);
      rig.source.endBy(FixStop.stoppedByUser);
      await pumpEventQueue();
      expect(rig.state.stopped, FixStop.stoppedByUser);
      expect(rig.switches, isEmpty);
      expect(rig.repo.callsOf('cancel'), isEmpty);
      expect(rig.repo.callsOf('updateJob'), isEmpty);
      // Opening the app does not share again behind their back.
      _background();
      _front();
      await pumpEventQueue();
      expect(rig.source.commands, ['start routeNear']);

      // The job is over: waiting for the next one works as before.
      await rig.status(InstantStatus.finished);
      expect(rig.source.commands.last, 'start waitStill');
      expect(rig.state.stopped, isNull);
    });
  });

  test('done() is called once per fix, sent, skipped or refused', () async {
    final rig = await _Rig.waiting();
    await rig.fix(0);
    expect(rig.source.doneCalls, 1);
    await rig.fix(0, after: const Duration(minutes: 1)); // Not worth sending.
    expect(rig.source.doneCalls, 2);
    rig.repo.failNext('heartbeat', 'permission_denied');
    await rig.fix(0, after: const Duration(minutes: 15));
    expect(rig.source.doneCalls, 3);
    rig.repo.emitPresence(presenceOf());
    await pumpEventQueue();
    await rig.fix(0); // After the stop.
    expect(rig.source.doneCalls, 4);
    expect(logs, ['instant position not sent: permission_denied']);
  });

  group('the forgotten switch', () {
    test('asks once after 4 hours away, off 10 minutes later', () async {
      final rig = await _Rig.waiting();
      _background();
      await rig.fix(0, after: const Duration(hours: 3, minutes: 59));
      expect(rig.source.prompts, isEmpty);
      await rig.fix(0, after: const Duration(minutes: 1));
      expect(rig.source.prompts.single, (
        title: 'Vẫn muốn nhận việc?',
        body: 'Mở app để tiếp tục. Sau 10 phút, trạng thái Sẵn sàng sẽ tự tắt.',
      ));
      await rig.fix(0, after: const Duration(minutes: 9));
      expect(rig.source.prompts, hasLength(1));
      expect(rig.switches, isEmpty);

      await rig.fix(0, after: const Duration(minutes: 1));
      expect(rig.switches.single.args['online'], isFalse);
      expect(rig.source.commands.last, 'stop');
      expect(rig.source.prompts, hasLength(1));
    });

    test('opening the app starts the 4 hours again', () async {
      final rig = await _Rig.waiting();
      _background();
      await rig.fix(0, after: const Duration(hours: 4));
      expect(rig.source.prompts, hasLength(1));
      _front();
      _background();
      await rig.fix(0, after: const Duration(hours: 3));
      expect(rig.switches, isEmpty);
      expect(rig.source.prompts, hasLength(1));
      await rig.fix(0, after: const Duration(hours: 1));
      expect(rig.source.prompts, hasLength(2));
    });

    test('an app left open is not asked', () async {
      final rig = await _Rig.waiting();
      await rig.fix(0, after: const Duration(hours: 5));
      expect(rig.source.prompts, isEmpty);
    });

    test('not on a job', () async {
      final rig = await _Rig.onJob(InstantStatus.enRoute, online: true);
      _background();
      await rig.fix(2000, after: const Duration(hours: 5));
      await rig.fix(1500, after: const Duration(minutes: 11));
      expect(rig.source.prompts, isEmpty);
      expect(rig.switches, isEmpty);
      expect(rig.tracks, 2);
    });
  });

  group('low battery', () {
    LocationFix battery(int? pct, {bool? charging = false}) => LocationFix(
      lat: taoDan.lat,
      lng: taoDan.lng,
      accuracyM: 35,
      batteryPct: pct,
      charging: charging,
    );
    Future<void> emit(_Rig rig, LocationFix fix) async {
      rig.source.emit(fix);
      await pumpEventQueue();
    }

    test('below 15%: told once, nothing goes off', () async {
      final rig = await _Rig.waiting();
      await emit(rig, battery(15));
      expect(rig.source.prompts, isEmpty);
      await emit(rig, battery(14));
      await emit(rig, battery(9));
      expect(rig.source.prompts.single, (
        title: 'Pin còn dưới 15%',
        body: 'Tắt Sẵn sàng nếu bạn không nhận việc nữa để tiết kiệm pin.',
      ));
      expect(rig.switches, isEmpty);
      expect(rig.source.commands, ['start waitStill']);
    });

    test('told again only after it was plugged in', () async {
      final rig = await _Rig.waiting();
      await emit(rig, battery(14));
      await emit(rig, battery(14, charging: true));
      expect(rig.source.prompts, hasLength(1));
      await emit(rig, battery(13));
      await emit(rig, battery(12));
      expect(rig.source.prompts, hasLength(2));
    });

    test('charging, or unknown: not told', () async {
      final rig = await _Rig.waiting();
      await emit(rig, battery(5, charging: true));
      await emit(rig, battery(null));
      await emit(rig, battery(5, charging: null));
      expect(rig.source.prompts, isEmpty);
    });

    test('not on a job; told once waiting again', () async {
      final rig = await _Rig.onJob(InstantStatus.enRoute, online: true);
      await emit(rig, battery(10));
      expect(rig.source.prompts, isEmpty);
      await rig.status(InstantStatus.finished);
      await emit(rig, battery(10));
      expect(rig.source.prompts, hasLength(1));
    });
  });

  group('which source', () {
    FixSource pick({required bool allowed, FixSource? background}) {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => instantNow),
          locationRepositoryProvider.overrideWithValue(
            FakeLocationRepository(),
          ),
          backgroundLocationEnabledProvider.overrideWithValue(allowed),
          backgroundFixSourceProvider.overrideWithValue(background),
        ],
      );
      addTearDown(container.dispose);
      return container.read(fixSourceProvider);
    }

    test('the OS service only when allowed and built in', () {
      final service = FakeFixSource();
      expect(pick(allowed: true, background: service), same(service));
      expect(
        pick(allowed: false, background: service),
        isA<ForegroundFixSource>(),
      );
      expect(pick(allowed: true), isA<ForegroundFixSource>());
    });
  });

  group('whose position', () {
    Future<String?> account({
      required UserRole role,
      String profileUid = 'u1',
      bool enabled = true,
    }) async {
      final container = ProviderContainer(
        overrides: <Override>[
          instantEnabledProvider.overrideWithValue(enabled),
          authStateProvider.overrideWith(
            (_) => Stream.value(const AuthUser(uid: 'u1')),
          ),
          currentProfileProvider.overrideWith(
            (_) => Stream.value(
              UserProfile(uid: profileUid, displayName: 'An', role: role),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(presenceAccountProvider, (_, _) {});
      await pumpEventQueue();
      return container.read(presenceAccountProvider);
    }

    test('a photographer, with their own profile, while it is on', () async {
      expect(await account(role: UserRole.photographer), 'u1');
      expect(await account(role: UserRole.customer), isNull);
      expect(
        await account(role: UserRole.photographer, profileUid: 'old'),
        isNull,
      );
      expect(
        await account(role: UserRole.photographer, enabled: false),
        isNull,
      );
    });
  });
}

/// Online on the first read, off on the next: switched off on another phone
/// while this one missed the event.
class _StaleRepository extends FakeInstantRepository {
  int reads = 0;

  @override
  Stream<LiveShutterState?> watchPresence() =>
      Stream.value(presenceOf(online: ++reads == 1));
}
