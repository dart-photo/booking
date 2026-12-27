// lib/features/viewpoints/nav/live_map_controller.dart
//
// S29.07: the user's own position and direction on the spot map, and what they
// are guided to. Read only after the user asked for it, while the map is open
// and the app is in front. It stays on the device; with the user's consent the
// walk collector keeps the same fixes for them to send.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';

/// Positions and directions reach the screen at most this often, together.
const kLiveEvery = Duration(seconds: 1);

/// Without a new position for this long the shown one is old.
const kLiveStale = Duration(seconds: 30);

/// How long after a broken position stream the next one is tried.
const kLiveRetryEvery = Duration(seconds: 5);

/// A smaller turn of the phone is not shown.
const kLiveTurnDeg = 10;

/// A fix less certain than this (metres) is no position to walk by, unless
/// approximate positions are all the user allows.
const kLiveUsableM = 500.0;

@immutable
class LiveMapState {
  const LiveMapState({
    this.live = false,
    this.fix,
    this.headingDeg,
    this.target,
    this.permission,
    this.asking = false,
    this.coarse = false,
    this.stale = false,
    this.arrived = false,
  });

  /// The position is followed (it rests while the app is in the background).
  final bool live;
  final LocationFix? fix;

  /// Where the phone points; null until the compass gives a reading.
  final double? headingDeg;

  /// Where the user is guided to; null shows only their position.
  final NavTarget? target;

  /// Set once asked for; anything but granted shows the prompt card.
  final LocationPermissionStatus? permission;

  /// A question of the OS is open.
  final bool asking;

  /// Only approximate location is allowed: good for a distance, nothing else.
  final bool coarse;

  /// No new position for [kLiveStale].
  final bool stale;

  /// Reached [target]; stays so while the user looks around.
  final bool arrived;

  /// The position was asked for and the OS does not give it.
  bool get blocked =>
      !live &&
      permission != null &&
      permission != LocationPermissionStatus.granted;

  MapPoint? get me => switch (fix) {
    final f? => MapPoint(lat: f.lat, lng: f.lng),
    null => null,
  };

  /// The way to [target]; null without either end. An approximate position is
  /// on no path: only the straight line says something.
  NavGuide? get guide => switch ((me, target)) {
    (final me?, ViewpointNavTarget(:final viewpoint)) when coarse => navGuide(
      me: me,
      target: ViewpointNavTarget(viewpoint),
    ),
    (final me?, final target?) => navGuide(me: me, target: target),
    _ => null,
  };

  LiveMapState copyWith({
    bool? live,
    LocationFix? fix,
    double? headingDeg,
    NavTarget? target,
    LocationPermissionStatus? permission,
    bool? asking,
    bool? coarse,
    bool? stale,
    bool? arrived,
  }) => LiveMapState(
    live: live ?? this.live,
    fix: fix ?? this.fix,
    headingDeg: headingDeg ?? this.headingDeg,
    target: target ?? this.target,
    permission: permission ?? this.permission,
    asking: asking ?? this.asking,
    coarse: coarse ?? this.coarse,
    stale: stale ?? this.stale,
    arrived: arrived ?? this.arrived,
  );
}

/// By spot id.
final liveMapControllerProvider = NotifierProvider.autoDispose
    .family<LiveMapController, LiveMapState, String>(LiveMapController.new);

class LiveMapController extends Notifier<LiveMapState> {
  LiveMapController(this.spotId);

  final String spotId;

  StreamSubscription<LocationFix>? _fixes;
  StreamSubscription<int?>? _headings;
  Timer? _relisten;
  Timer? _staleness;

  /// Runs for [kLiveEvery] after each update of the screen.
  Timer? _pause;
  LocationFix? _nextFix;
  double? _nextHeading;
  bool _foreground = true;

  /// Takes the fixes shown here, from the first start to the stop; it rests
  /// with the position.
  WalkFeed? _walk;
  Spot? _spot;

  /// Names the running start; a stop or a newer one ends it.
  int _run = 0;

  LocationRepository get _location => ref.read(locationRepositoryProvider);

  @override
  LiveMapState build() {
    // Agreed, or agreed again, with the map open.
    ref.listen(walkCollectAllowedProvider, (_, _) {
      if (_walk != null) _openWalk();
    });
    ref.onDispose(() {
      _halt();
      _closeWalk();
    });
    return const LiveMapState();
  }

  bool _ended(int run) => !ref.mounted || run != _run;

  /// The spot the map is about, once it is read: what the walk is for.
  void setSpot(Spot spot) {
    if (_spot != null) return;
    _spot = spot;
    if (_walk != null) _openWalk();
  }

  /// Opened before the last one closes, so both are one walk.
  void _openWalk() {
    final before = _walk;
    _walk = ref
        .read(walkCollectorProvider.notifier)
        .open('spot:$spotId', WalkSource.spotMap, target: _spot);
    unawaited(before?.close());
  }

  void _closeWalk() {
    unawaited(_walk?.close());
    _walk = null;
  }

  /// Shows the user's position, guiding them to [target] when given. Without
  /// the permission it only says so ([LiveMapState.blocked]): the OS is asked
  /// by [allow].
  Future<void> start({NavTarget? target}) async {
    if (target != null) {
      state = _checked(state.copyWith(target: target, arrived: false));
    }
    if (state.live || state.asking) return;
    final run = ++_run;
    final status = await _location.permissionStatus();
    if (_ended(run)) return;
    state = state.copyWith(permission: status);
    if (status == LocationPermissionStatus.granted) await _begin(run);
  }

  /// "Cho phép" on the prompt card. Where the OS no longer asks it opens the
  /// settings; coming back tries again ([setForeground]).
  Future<void> allow() async {
    if (state.asking || !state.blocked) return;
    switch (state.permission) {
      case LocationPermissionStatus.serviceOff:
        return _location.openLocationSettings();
      case LocationPermissionStatus.deniedForever:
        return _location.openSettings();
      default:
    }
    final run = ++_run;
    state = state.copyWith(asking: true);
    var status = LocationPermissionStatus.denied;
    try {
      status = await _location.request();
    } on Object catch (e) {
      debugPrint('spot map location failed: ${e.runtimeType}');
    }
    if (_ended(run)) return;
    if (status != LocationPermissionStatus.granted) return stop();
    await _begin(run);
  }

  Future<void> _begin(int run) async {
    state = state.copyWith(asking: true);
    final precise = await _location.ensurePreciseAccuracy(
      purposeKey: 'mapNavigation',
    );
    if (_ended(run)) return;
    state = state.copyWith(
      live: true,
      asking: false,
      coarse: !precise,
      permission: LocationPermissionStatus.granted,
    );
    _listen();
  }

  /// The spot's data came again: the same target with its newest path and
  /// borders.
  void updateTarget(NavTarget target) {
    if (state.target == null) return;
    state = _checked(state.copyWith(target: target));
  }

  /// Ends the guiding; the position stays on the map.
  void clearTarget() => state = LiveMapState(
    live: state.live,
    fix: state.fix,
    headingDeg: state.headingDeg,
    permission: state.permission,
    asking: state.asking,
    coarse: state.coarse,
    stale: state.stale,
  );

  /// Ends the guiding and reads no more positions.
  void stop() {
    _run++;
    _halt();
    _closeWalk();
    state = const LiveMapState();
  }

  /// False when the app leaves the screen or the map closes: nothing is read
  /// from that moment on. The state stays, so coming back goes on.
  void setForeground(bool foreground) {
    _foreground = foreground;
    if (!foreground) {
      _halt();
    } else if (state.live) {
      _listen();
    } else if (state.blocked && !state.asking) {
      // Allowed since, in the system settings.
      unawaited(start());
    }
  }

  void _listen() {
    if (!ref.mounted || !_foreground || !state.live || _fixes != null) return;
    _relisten?.cancel();
    _fixes = _location.watchFixes().listen(
      _onFix,
      onError: (Object _) => unawaited(_lost()),
      onDone: () => unawaited(_lost()),
    );
    if (!state.coarse) {
      // An approximate position says nothing about the way walked.
      if (_walk == null) _openWalk();
      _headings = ref
          .read(compassProvider)
          .headings()
          .listen(_onHeading, onError: (Object _) {});
    }
    _awaitFix();
  }

  void _halt() {
    unawaited(_fixes?.cancel());
    unawaited(_headings?.cancel());
    _fixes = null;
    _headings = null;
    _walk?.pause();
    for (final t in [_relisten, _staleness, _pause]) {
      t?.cancel();
    }
    _pause = null;
    _nextFix = null;
    _nextHeading = null;
  }

  /// The positions stopped coming (location switched off, permission taken
  /// away).
  Future<void> _lost() async {
    if (_fixes == null) return;
    _halt();
    final status = await _location.permissionStatus();
    if (!ref.mounted || !state.live || _fixes != null) return;
    if (status == LocationPermissionStatus.granted) {
      _relisten?.cancel();
      _relisten = Timer(kLiveRetryEvery, _listen);
      _awaitFix();
    } else {
      _closeWalk();
      state = state.copyWith(live: false, permission: status);
    }
  }

  void _awaitFix() {
    _staleness?.cancel();
    _staleness = Timer(kLiveStale, () => state = state.copyWith(stale: true));
  }

  void _onFix(LocationFix fix) {
    if (!state.coarse && fix.accuracyM > kLiveUsableM) return;
    _walk?.add(fix);
    _awaitFix();
    _nextFix = fix;
    _show();
  }

  void _onHeading(int? deg) {
    if (deg == null) return;
    final shown = state.headingDeg;
    // Back to about what is shown: nothing to turn any more.
    _nextHeading = shown != null && _turn(shown, deg) < kLiveTurnDeg
        ? null
        : deg.toDouble();
    _show();
  }

  static double _turn(double a, int b) {
    final d = (a - b).abs() % 360;
    return d > 180 ? 360 - d : d;
  }

  /// Hands the newest readings to the screen, at most once a [kLiveEvery].
  void _show() {
    if (_pause != null || (_nextFix == null && _nextHeading == null)) return;
    _pause = Timer(kLiveEvery, () {
      _pause = null;
      _show();
    });
    final fix = _nextFix;
    state = _checked(
      state.copyWith(
        fix: fix,
        headingDeg: _nextHeading,
        stale: fix == null ? null : false,
      ),
    );
    _nextFix = null;
    _nextHeading = null;
  }

  static LiveMapState _checked(LiveMapState s) =>
      !s.arrived && !s.coarse && (s.guide?.arrived ?? false)
      ? s.copyWith(arrived: true)
      : s;
}
