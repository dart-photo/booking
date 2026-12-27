// lib/features/instant_work/presence_tracker.dart
//
// The one place that follows the photographer's position (be#193): the
// heartbeat while they wait for a job and the track on the way to one.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/foreground_fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/location/native_fix_source.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/instant_work/presence_policy.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Asked "Vẫn muốn nhận việc?" this long after the app was last open.
const kIdlePromptAfter = Duration(hours: 4);

/// Without an answer, Live Shutter goes off this long after the question.
const kIdleOffAfter = Duration(minutes: 10);

/// Below this battery level, not charging, a waiting photographer is told once.
const kLowBatteryPct = 15;

/// While moving, a fix closer than this to the previous one did not move.
const _stillM = 50.0;

/// The OS service that works with the screen off; null on a build without it.
final backgroundFixSourceProvider = Provider<FixSource?>((_) {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final l = _l10n;
  return NativeFixSource(
    stopLabel: l.presenceStop,
    channelName: l.presenceChannelName,
  );
});

/// No `BuildContext` here; the app has one locale.
AppLocalizations get _l10n => lookupAppLocalizations(const Locale('vi'));

/// Whether the server lets this platform use the OS service (`GET /v1/config`).
final backgroundLocationEnabledProvider = Provider<bool>((_) {
  final flags = AppConfig.current.backgroundLocation;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => flags.android,
    TargetPlatform.iOS => flags.ios,
    _ => false,
  };
});

/// The OS service when it is allowed and built in, else fixes while the app
/// is open.
final fixSourceProvider = Provider<FixSource>((ref) {
  if (ref.watch(backgroundLocationEnabledProvider)) {
    final background = ref.watch(backgroundFixSourceProvider);
    if (background != null) return background;
  }
  final source = ForegroundFixSource(
    location: ref.watch(locationRepositoryProvider),
    now: ref.watch(clockProvider),
  );
  ref.onDispose(source.dispose);
  return source;
});

/// The signed-in photographer whose position may be followed; null for
/// everyone else, while signed out and while Chụp ngay is off.
final presenceAccountProvider = Provider<String?>((ref) {
  if (!ref.watch(instantEnabledProvider)) return null;
  final uid = ref.watch(authStateProvider).value?.uid;
  final profile = ref.watch(currentProfileProvider).value;
  // After an account switch the profile is still the previous user's.
  return profile != null &&
          profile.uid == uid &&
          profile.role == UserRole.photographer
      ? uid
      : null;
});

class PresenceTrackerState {
  const PresenceTrackerState({this.mode, this.lastFix, this.stopped});

  /// How the position is followed now; null = not at all.
  final FixMode? mode;

  /// The latest fix, sent or not. In memory only.
  final LocationFix? lastFix;

  /// Why the source ended by itself, until it may start again.
  final FixStop? stopped;

  @override
  bool operator ==(Object other) =>
      other is PresenceTrackerState &&
      other.mode == mode &&
      identical(other.lastFix, lastFix) &&
      other.stopped == stopped;

  @override
  int get hashCode => Object.hash(mode, lastFix, stopped);
}

/// What the position is needed for: the heartbeat, or the track of one job.
typedef _Need = ({bool route, String? jobId});

/// Follows the server: online → heartbeats; `assigned` and `en_route` → the
/// route (sent as the track, from `en_route` on); arrived or shooting →
/// nothing, until the job is over. The [FixSource] keeps running when one
/// becomes the other.
///
/// Lives above the router (`_Root` listens to it), so leaving a screen never
/// ends it. Everything here runs on stream events, never on a frame or a
/// timer: with the screen off neither can be relied on.
class PresenceTracker extends Notifier<PresenceTrackerState> {
  late FixSource _source;

  /// Mirrors `state`, which cannot be set while [build] runs.
  PresenceTrackerState _now = const PresenceTrackerState();
  bool _building = false;

  String? _uid;
  ProviderSubscription<Object?>? _presenceSub;
  ProviderSubscription<Object?>? _jobSub;

  // What the server says.
  bool _online = false;
  DateTime? _heartbeatAt;
  String? _jobId;
  bool _jobLoaded = false;
  InstantStatus? _jobStatus;
  InstantMeetPoint? _meet;

  /// The job whose arrival this device just reported.
  String? _endedJob;

  /// The point `start_route` sent: the server wrote it as the first of the track.
  ({String jobId, LocationFix fix, DateTime at})? _routeStart;

  _Need? _need;
  bool _running = false;

  // Where waiting measures a move from, and the fixes in a row without one.
  LocationFix? _anchor;
  int _still = 0;

  // The last position the server has, for the current need.
  LocationFix? _sentFix;
  DateTime? _sentAt;

  /// The newest fix not handled yet; an older one is replaced, never queued.
  LocationFix? _next;

  /// The newest fix the network refused.
  LocationFix? _unsent;
  bool _draining = false;

  /// Fixes received since the last `done()`.
  int _owed = 0;

  /// When the app left the front; null while it is open.
  DateTime? _awaySince;
  DateTime? _promptedAt;

  /// Told about the low battery; reset when the device is plugged in.
  bool _batteryPrompted = false;

  @override
  PresenceTrackerState build() {
    _building = true;
    final source = _source = ref.watch(fixSourceProvider);
    _clear();
    _now = const PresenceTrackerState();
    _uid = null;
    _running = false;
    _awaySince = _isAway(WidgetsBinding.instance.lifecycleState)
        ? _clock()
        : null;
    final fixes = source.fixes.listen(_onFix);
    final stops = source.stops.listen(_onStop);
    final lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    ref.onDispose(() {
      unawaited(fixes.cancel());
      unawaited(stops.cancel());
      lifecycle.dispose();
      if (_running) _command(source.stop);
      _running = false;
    });
    ref.listen(
      presenceAccountProvider,
      (_, uid) => _onAccount(uid),
      fireImmediately: true,
    );
    _building = false;
    return _now;
  }

  // ---- for the job screen --------------------------------------------------

  /// `start_route` is sending [fix]: the track goes on from it.
  void routeStarted(String requestId, LocationFix fix) {
    _routeStart = (jobId: requestId, fix: fix, at: _clock());
    final need = _need;
    if (need != null && need.route && need.jobId == requestId) _seedRoute();
  }

  /// `arrive` was accepted: the sharing ends before the server's event comes.
  void routeEnded(String requestId) {
    _endedJob = requestId;
    _apply();
  }

  /// The location permission may be back.
  void retry() {
    if (_now.stopped == null || _now.stopped == FixStop.stoppedByUser) return;
    _set(PresenceTrackerState(lastFix: _now.lastFix));
    _apply();
  }

  // ---- inputs --------------------------------------------------------------

  void _onAccount(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _presenceSub?.close();
    _jobSub?.close();
    _presenceSub = null;
    _jobSub = null;
    _halt();
    _clear();
    _set(const PresenceTrackerState());
    if (uid == null) return;
    _presenceSub = ref.listen<AsyncValue<LiveShutterState?>>(
      livePresenceProvider,
      (_, next) => _onPresence(next),
      fireImmediately: true,
    );
  }

  void _clear() {
    _online = false;
    _heartbeatAt = null;
    _jobId = null;
    _jobLoaded = false;
    _jobStatus = null;
    _meet = null;
    _endedJob = null;
    _routeStart = null;
    _need = null;
    _next = null;
    _promptedAt = null;
    _batteryPrompted = false;
    _resetSent();
  }

  void _resetSent() {
    _anchor = null;
    _still = 0;
    _sentFix = null;
    _sentAt = null;
    _unsent = null;
  }

  /// While loading (and in an error) a stream still holds its previous value,
  /// which may be the previous account's.
  static bool _settled(AsyncValue<Object?> v) =>
      v.hasValue && !v.isLoading && !v.hasError;

  void _onPresence(AsyncValue<LiveShutterState?> next) {
    if (!_settled(next)) return;
    final p = next.value;
    _online = p?.online ?? false;
    _heartbeatAt = p?.heartbeatAt;
    final job = p?.activeRequestId;
    if (job != _jobId) {
      _jobSub?.close();
      _jobSub = null;
      _jobId = job;
      _jobLoaded = false;
      _jobStatus = null;
      _meet = null;
      if (job != null) {
        _jobSub = ref.listen<AsyncValue<InstantRequest?>>(
          instantRequestProvider(job),
          (_, next) => _onJob(next),
          fireImmediately: true,
        );
      }
    }
    _apply();
    // The presence was read, so the network is back (the realtime channel
    // reads it again when it reconnects).
    final unsent = _unsent;
    if (unsent != null && _running && !_draining) {
      _next ??= unsent;
      unawaited(_drain());
    }
  }

  void _onJob(AsyncValue<InstantRequest?> next) {
    if (!_settled(next)) return;
    final r = next.value;
    _jobLoaded = true;
    _jobStatus = r?.status;
    _meet = r?.meetPoint;
    _apply();
  }

  static bool _isAway(AppLifecycleState? s) =>
      s != null &&
      s != AppLifecycleState.resumed &&
      s != AppLifecycleState.inactive;

  void _onLifecycle(AppLifecycleState s) {
    if (_isAway(s)) {
      _awaySince ??= _clock();
      return;
    }
    if (_awaySince == null) return;
    _awaySince = null;
    _promptedAt = null;
    if (_now.stopped == FixStop.stoppedByUser && _need?.route == false) {
      // "Tắt" did not reach the server.
      unawaited(_goOffline());
    } else {
      // The permission may have been given in Settings.
      retry();
    }
  }

  void _onStop(FixStop stop) {
    if (!_running) return;
    _running = false;
    _next = null;
    _unsent = null;
    _set(PresenceTrackerState(stopped: stop));
    // On the way, "Tắt" only ends the sharing: the job goes on.
    if (stop == FixStop.stoppedByUser && _need?.route == false) {
      unawaited(_goOffline());
    }
  }

  // ---- what to do ----------------------------------------------------------

  /// What the position is needed for; `known: false` until the job is read.
  ({bool known, _Need? need}) _wanted() {
    const none = (known: true, need: null);
    if (_uid == null) return none;
    final job = _jobId;
    if (job != null) {
      if (!_jobLoaded) return (known: false, need: null);
      switch (_jobStatus) {
        case InstantStatus.assigned || InstantStatus.enRoute:
          return job == _endedJob
              ? none
              : (known: true, need: (route: true, jobId: job));
        case InstantStatus.arrived || InstantStatus.inProgress:
          return none;
        default:
          break; // Over: back to waiting.
      }
    }
    return _online ? (known: true, need: (route: false, jobId: null)) : none;
  }

  /// Puts the source where the server's state says.
  void _apply() {
    final wanted = _wanted();
    if (!wanted.known) return;
    final need = wanted.need;
    if (need != _need) {
      _need = need;
      _promptedAt = null;
      _next = null;
      _resetSent();
      if (need != null && need.route) _seedRoute();
      if (_now.stopped != null) _set(const PresenceTrackerState());
    }
    if (need == null) {
      _halt();
      _set(const PresenceTrackerState());
      return;
    }
    if (_now.stopped != null) return;
    final mode = _now.mode;
    if (need.route) {
      _follow(_routeMode(_now.lastFix));
    } else {
      _follow(mode == null || mode.isRoute ? FixMode.waitStill : mode);
    }
  }

  FixMode _routeMode(LocationFix? fix) {
    final mode = _now.mode;
    final meet = _meet;
    if (fix == null || meet == null) {
      // Nothing to measure yet: near, for a quick first fix.
      return mode != null && mode.isRoute ? mode : FixMode.routeNear;
    }
    return routeMode(
      current: mode,
      metersToMeet: haversineKm(fix.lat, fix.lng, meet.lat, meet.lng) * 1000,
    );
  }

  void _seedRoute() {
    final start = _routeStart;
    if (start == null || start.jobId != _need?.jobId) return;
    _sentFix = start.fix;
    _sentAt = start.at;
  }

  void _follow(FixMode mode) {
    if (_running && mode == _now.mode) return;
    final running = _running;
    _running = true;
    _set(PresenceTrackerState(mode: mode, lastFix: _now.lastFix));
    final notice = _notice(mode);
    _command(
      () =>
          running ? _source.setMode(mode, notice) : _source.start(mode, notice),
    );
  }

  void _halt() {
    if (!_running) return;
    _running = false;
    _command(_source.stop);
  }

  // ---- fixes ---------------------------------------------------------------

  void _onFix(LocationFix fix) {
    _owed++;
    if (_account()) {
      final mode = _need!.route ? _routeMode(fix) : _waitMode(fix);
      _set(PresenceTrackerState(mode: _now.mode, lastFix: fix));
      _follow(mode);
      _checkBattery(fix);
      _next = fix;
    }
    if (!_draining) unawaited(_drain());
  }

  FixMode _waitMode(LocationFix fix) {
    final mode = _now.mode!;
    final moved = _metres(_anchor ?? fix, fix);
    if (mode == FixMode.waitMoving) {
      _still = moved < _stillM ? _still + 1 : 0;
    }
    final next = waitMode(current: mode, movedM: moved, stillCount: _still);
    if (next != mode) _still = 0;
    if (_anchor == null || next != mode || next == FixMode.waitMoving) {
      _anchor = fix;
    }
    return next;
  }

  /// One fix at a time, always the newest; then `done()` for each received.
  Future<void> _drain() async {
    _draining = true;
    try {
      while (true) {
        final fix = _next;
        if (fix == null) break;
        _next = null;
        await _handle(fix);
      }
    } finally {
      _draining = false;
      for (; _owed > 0; _owed--) {
        _command(_source.done);
      }
    }
  }

  Future<void> _handle(LocationFix fix) async {
    if (!_account()) return;
    // A newer fix replaces the one the network refused.
    _unsent = null;
    final uid = _uid;
    final need = _need!;
    if (!need.route && await _idle()) return;
    if (!need.route) {
      if (!_heartbeatDue(fix)) return;
    } else if (_jobStatus != InstantStatus.enRoute || !_trackDue(fix)) {
      return;
    }
    final at = _clock();
    bool current() => ref.mounted && uid == _uid && need == _need;
    try {
      final repo = ref.read(instantRepositoryProvider);
      if (need.route) {
        await repo.shareTrack(
          need.jobId!,
          lat: fix.lat,
          lng: fix.lng,
          accuracyM: fix.accuracyM,
        );
      } else {
        await repo.heartbeat(
          lat: fix.lat,
          lng: fix.lng,
          accuracyM: fix.accuracyM,
        );
      }
      if (!current()) return;
      _sentFix = fix;
      _sentAt = at;
    } on Object catch (e) {
      final code = instantErrorCodeOf(e);
      debugPrint('instant position not sent: $code');
      if (!current()) return;
      switch (InstantError(code).kind) {
        case InstantErrorKind.network:
          _unsent = fix;
        case InstantErrorKind.notEligible:
          _readAgain();
        default:
          break; // Not counted as sent: the next fix tries again.
      }
    }
  }

  bool _trackDue(LocationFix fix) {
    final last = _sentFix;
    final at = _sentAt;
    return last == null ||
        at == null ||
        shouldSend(
          mode: _now.mode!,
          movedM: _metres(last, fix),
          sinceSent: _clock().difference(at),
        );
  }

  bool _heartbeatDue(LocationFix fix) {
    // Switching on writes a position too: the later of the two counts.
    final mine = _sentAt;
    final theirs = _heartbeatAt;
    final at = mine == null || (theirs != null && theirs.isAfter(mine))
        ? theirs
        : mine;
    if (at == null) return true;
    final since = _clock().difference(at);
    final last = _sentFix;
    if (last != null) {
      return shouldSend(
        mode: _now.mode!,
        movedM: _metres(last, fix),
        sinceSent: since,
      );
    }
    // Where the server has them is unknown (the app was just opened, a job
    // just ended): tell it, unless it was told less than a minute ago.
    if (since.isNegative || since >= kHeartbeatMinGap) return true;
    _sentFix = fix;
    return false;
  }

  /// The server refused a position: what it knows is newer than what we do.
  void _readAgain() {
    final job = _need?.jobId;
    if (job != null) {
      ref.invalidate(instantRequestProvider(job));
      ref.read(instantRequestProvider(job));
    }
    ref.invalidate(livePresenceProvider);
    // Read at once: an invalidated provider otherwise waits for a frame.
    ref.read(livePresenceProvider);
  }

  // ---- the forgotten switch ------------------------------------------------

  /// Asks after [kIdlePromptAfter] away, switches off [kIdleOffAfter] later.
  /// Looked at only when a fix comes. True when the fix needs no sending.
  Future<bool> _idle() async {
    final away = _awaySince;
    if (away == null) return false;
    final now = _clock();
    final asked = _promptedAt;
    if (asked != null) {
      if (now.difference(asked) < kIdleOffAfter) return false;
      await _goOffline();
      return true;
    }
    if (now.difference(away) >= kIdlePromptAfter) {
      _promptedAt = now;
      final l = _l10n;
      _command(
        () => _source.prompt(
          title: l.presenceIdleTitle,
          body: l.presenceIdleBody,
        ),
      );
    }
    return false;
  }

  /// Suggests switching off on a low battery, once until it is plugged in.
  /// Only a suggestion: nothing goes off by itself, and a job is left alone.
  void _checkBattery(LocationFix fix) {
    if (fix.charging == true) _batteryPrompted = false;
    final pct = fix.batteryPct;
    if (_batteryPrompted ||
        _need!.route ||
        pct == null ||
        pct >= kLowBatteryPct ||
        fix.charging != false) {
      return;
    }
    _batteryPrompted = true;
    final l = _l10n;
    _command(
      () => _source.prompt(
        title: l.presenceBatteryTitle,
        body: l.presenceBatteryBody,
      ),
    );
  }

  Future<void> _goOffline() async {
    final uid = _uid;
    try {
      await ref.read(instantRepositoryProvider).setLiveShutter(online: false);
      if (!ref.mounted || uid != _uid) return;
      _online = false;
      _apply();
    } on Object catch (e) {
      debugPrint('instant switch-off failed: ${instantErrorCodeOf(e)}');
    }
  }

  // ---- helpers -------------------------------------------------------------

  /// Whether a position may be handled now. Reads the account instead of
  /// waiting for its event, which in the background may come late.
  bool _account() {
    if (!ref.mounted) return false;
    if (_running) _onAccount(ref.read(presenceAccountProvider));
    return _running;
  }

  DateTime _clock() => ref.read(clockProvider)();

  static double _metres(LocationFix a, LocationFix b) =>
      haversineKm(a.lat, a.lng, b.lat, b.lng) * 1000;

  void _set(PresenceTrackerState next) {
    if (next == _now) return;
    _now = next;
    if (!_building) state = next;
  }

  /// The source's commands go out in order; none is waited for.
  void _command(Future<void> Function() run) {
    unawaited(
      Future.sync(run).catchError((Object e) {
        debugPrint('fix source command failed: ${e.runtimeType}');
      }),
    );
  }

  static FixNotice _notice(FixMode mode) {
    final l = _l10n;
    return mode.isRoute
        ? FixNotice(title: l.presenceRouteTitle, body: l.jobLocationNote)
        : FixNotice(title: l.presenceWaitingTitle, body: l.presenceWaitingBody);
  }
}

final presenceTrackerProvider =
    NotifierProvider<PresenceTracker, PresenceTrackerState>(
      PresenceTracker.new,
    );
