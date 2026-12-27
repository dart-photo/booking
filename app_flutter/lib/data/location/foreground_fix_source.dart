// lib/data/location/foreground_fix_source.dart
import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';

/// How often a low-power fix is taken in [mode]. The route's 16 s is the
/// server's 15 s between two track points plus 1 s of clock jitter.
Duration foregroundCadence(FixMode mode) => switch (mode) {
  FixMode.waitStill => const Duration(minutes: 2),
  FixMode.waitMoving => const Duration(seconds: 61),
  FixMode.routeFar ||
  FixMode.routeMid ||
  FixMode.routeNear => const Duration(seconds: 16),
};

/// A [FixSource] that works only while the app is open: one low-power
/// `currentFix()` per [foregroundCadence]. In the background it takes nothing;
/// back in front it takes a fix at once when one is due. It has no
/// notification, so [prompt] and the notices do nothing.
class ForegroundFixSource implements FixSource {
  ForegroundFixSource({required this._location, required this._now}) {
    _foreground = _isFront(WidgetsBinding.instance.lifecycleState);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  final LocationRepository _location;
  final DateTime Function() _now;
  late final AppLifecycleListener _lifecycle;
  final _fixes = StreamController<LocationFix>.broadcast();
  final _stops = StreamController<FixStop>.broadcast();

  FixMode? _mode;
  Timer? _timer;
  late bool _foreground;
  bool _sampling = false;

  /// Counts start, stop and leaving the front: a fix asked for before one of
  /// them is dropped when it arrives.
  int _run = 0;

  /// When the last fix was asked for; null = one is due now.
  DateTime? _lastAt;

  static bool _isFront(AppLifecycleState? s) =>
      s == null ||
      s == AppLifecycleState.resumed ||
      s == AppLifecycleState.inactive;

  @override
  Stream<LocationFix> get fixes => _fixes.stream;

  @override
  Stream<FixStop> get stops => _stops.stream;

  @override
  Future<void> start(FixMode mode, FixNotice notice) async {
    if (_mode == null) {
      _run++;
      _lastAt = null;
    }
    _mode = mode;
    _arm();
  }

  @override
  Future<void> setMode(FixMode mode, FixNotice notice) async {
    if (_mode == null || _mode == mode) return;
    _mode = mode;
    _arm();
  }

  @override
  Future<void> stop() async => _end();

  @override
  Future<void> prompt({required String title, required String body}) async {}

  @override
  Future<void> done() async {}

  void dispose() {
    _end();
    _lifecycle.dispose();
    unawaited(_fixes.close());
    unawaited(_stops.close());
  }

  void _end() {
    _run++;
    _mode = null;
    _timer?.cancel();
    _timer = null;
  }

  void _onLifecycle(AppLifecycleState state) {
    final front = _isFront(state);
    if (front == _foreground) return;
    _foreground = front;
    if (front) {
      _arm();
    } else {
      if (_sampling) _lastAt = null;
      _run++;
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Takes the next fix when it is due by the current cadence.
  void _arm() {
    _timer?.cancel();
    _timer = null;
    final mode = _mode;
    if (mode == null || !_foreground || _sampling) return;
    final last = _lastAt;
    final since = last == null ? null : _now().difference(last);
    // A clock set back counts as due.
    final wait = since == null || since.isNegative
        ? Duration.zero
        : foregroundCadence(mode) - since;
    if (wait <= Duration.zero) {
      unawaited(_sample());
    } else {
      _timer = Timer(wait, () => unawaited(_sample()));
    }
  }

  Future<void> _sample() async {
    final run = _run;
    final first = _lastAt == null;
    _sampling = true;
    _lastAt = _now();
    LocationFix? fix;
    var allowed = true;
    try {
      if (first) allowed = await _granted();
      if (allowed && run == _run) {
        fix = await _location.currentFix();
        // No fix: maybe the permission went.
        if (fix == null) allowed = await _granted();
      }
    } on Object catch (e) {
      // Errors as well: a timer callback must not leak an uncaught error.
      debugPrint('foreground fix failed: ${e.runtimeType}');
    } finally {
      _sampling = false;
    }
    if (run == _run) {
      if (!allowed) {
        _end();
        _stops.add(FixStop.permission);
        return;
      }
      if (fix != null) _fixes.add(fix);
    } else {
      // Stopped, or sent to the background, while asking: ask again.
      _lastAt = null;
    }
    _arm();
  }

  Future<bool> _granted() async =>
      await _location.permissionStatus() == LocationPermissionStatus.granted;
}
