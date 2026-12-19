// lib/data/map/latest_runner.dart
import 'dart:async';

/// Runs [task] one at a time. While one run is in flight only the latest
/// requested value is kept, so a burst of changes costs one run now and one
/// for the final value.
class LatestRunner<T> {
  LatestRunner(this.task);

  final Future<void> Function(T value) task;
  var _running = false;
  var _hasPending = false;
  T? _pending;

  /// Completes once [value] (or a newer one) has been run.
  Future<void> run(T value) async {
    _pending = value;
    _hasPending = true;
    if (_running) return;
    _running = true;
    try {
      while (_hasPending) {
        final v = _pending as T;
        _hasPending = false;
        _pending = null;
        try {
          await task(v);
        } catch (_) {
          // A failed run is redrawn by the next change.
        }
      }
    } finally {
      _running = false;
    }
  }
}
