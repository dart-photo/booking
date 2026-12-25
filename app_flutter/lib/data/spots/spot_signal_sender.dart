// lib/data/spots/spot_signal_sender.dart
import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// Logs what a person does with spots (impression, click, book_start) through
/// `POST /v1/spots/signals` (be#62) so the hot list can learn.
///
/// Fire and forget: signals are queued, sent in batches of at most [batchSize]
/// every [flushEvery] (or at once when a batch is full, or on [flush] when the
/// app is paused). Any error drops the batch: never retried, never thrown,
/// never awaited by the UI. The server refuses a whole batch past its daily
/// cap (`limit_exceeded`); that is dropped like any other failure.
class SpotSignalSender {
  SpotSignalSender(
    ApiClient this._api, {
    this.flushEvery = const Duration(seconds: 10),
    this.batchSize = 50,
  });

  /// Does nothing: used on Firebase, where no API takes signals.
  SpotSignalSender.disabled()
    : _api = null,
      flushEvery = const Duration(seconds: 10),
      batchSize = 50;

  final ApiClient? _api;
  final Duration flushEvery;
  final int batchSize;

  final _queue = <Map<String, Object?>>[];
  final _seen = <String>{};
  Timer? _timer;
  String? _algorithm;
  bool _disposed = false;
  bool _flushing = false;

  bool get enabled => _api != null;

  /// A new hot list was loaded: its cards count as new impressions, stamped
  /// with the [algorithm] the server ranked them with (null for the plain list).
  void startList(String? algorithm) {
    _algorithm = algorithm;
    _seen.clear();
  }

  /// A card at [rank] (0 based) was built; once per card per list.
  void impression(String spotId, int rank) {
    if (!enabled || !_seen.add(spotId)) return;
    _add({
      'spotId': spotId,
      'kind': 'impression',
      'rank': rank.clamp(0, 32767),
      if (_algorithm != null) 'algorithm': _algorithm,
    });
  }

  void click(String spotId) => _add({'spotId': spotId, 'kind': 'click'});

  void bookStart(String spotId) => _add({'spotId': spotId, 'kind': 'book_start'});

  void _add(Map<String, Object?> item) {
    if (!enabled || _disposed) return;
    _queue.add(item);
    if (_queue.length >= batchSize) {
      unawaited(flush());
    } else {
      _timer ??= Timer(flushEvery, () => unawaited(flush()));
    }
  }

  /// Sends everything queued now (also called when the app is paused).
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final api = _api;
    // One sender loop at a time: a running one also drains what arrives meanwhile.
    if (api == null || _flushing) return;
    _flushing = true;
    while (_queue.isNotEmpty && !_disposed) {
      final n = _queue.length < batchSize ? _queue.length : batchSize;
      final batch = _queue.sublist(0, n);
      _queue.removeRange(0, n);
      try {
        await api.post(ApiPaths.spotSignals, {'items': batch});
      } catch (_) {
        // Dropped on purpose: a lost signal is cheaper than a blocked screen.
      }
    }
    _flushing = false;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _queue.clear();
  }
}
