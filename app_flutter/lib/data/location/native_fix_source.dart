// lib/data/location/native_fix_source.dart
import 'package:presence_location/presence_location.dart';

import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';

/// What [mode] asks of the OS. The least distance is always 0: a photographer
/// who stands still must keep getting fixes, or the server takes them for gone.
/// The near route's 16 s is the server's 15 s between two track points plus
/// 1 s of clock jitter.
PresenceMode presenceModeOf(FixMode mode) => switch (mode) {
  FixMode.waitStill => const PresenceMode(intervalMs: 300000, priority: 'low'),
  FixMode.waitMoving => const PresenceMode(intervalMs: 120000, priority: 'low'),
  FixMode.routeFar => const PresenceMode(
    intervalMs: 60000,
    priority: 'balanced',
  ),
  FixMode.routeMid => const PresenceMode(
    intervalMs: 30000,
    priority: 'balanced',
  ),
  FixMode.routeNear => const PresenceMode(intervalMs: 16000, priority: 'high'),
};

/// The OS service of `packages/presence_location`: fixes keep coming with the
/// screen off. Events it does not understand are dropped.
class NativeFixSource implements FixSource {
  NativeFixSource({required this._stopLabel, required this._channelName});

  /// "Tắt" on the ongoing notification.
  final String _stopLabel;

  /// Its channel's name in the system settings.
  final String _channelName;

  final _plugin = PresenceLocation();

  @override
  late final Stream<LocationFix> fixes = _plugin.events
      .map(_fixOf)
      .where((f) => f != null)
      .cast<LocationFix>();

  @override
  late final Stream<FixStop> stops = _plugin.events
      .map(_stopOf)
      .where((s) => s != null)
      .cast<FixStop>();

  @override
  Future<void> start(FixMode mode, FixNotice notice) =>
      _plugin.start(presenceModeOf(mode), _notification(notice));

  @override
  Future<void> setMode(FixMode mode, FixNotice notice) =>
      _plugin.setMode(presenceModeOf(mode), _notification(notice));

  @override
  Future<void> stop() => _plugin.stop();

  @override
  Future<void> prompt({required String title, required String body}) =>
      _plugin.prompt(title: title, body: body);

  @override
  Future<void> done() => _plugin.done();

  PresenceNotification _notification(FixNotice notice) => PresenceNotification(
    title: notice.title,
    body: notice.body,
    stopLabel: _stopLabel,
    channelName: _channelName,
  );

  static LocationFix? _fixOf(Object? event) {
    if (event
        case {
          'type': 'fix',
          'lat': final num lat,
          'lng': final num lng,
          'accuracyM': final num accuracyM,
          'atMs': final int atMs,
        }
        when lat.abs() <= 90 && lng.abs() <= 180 && accuracyM >= 0) {
      // A device may not know its battery; the position is still good.
      final battery = event['batteryPct'];
      final charging = event['charging'];
      return LocationFix(
        lat: lat.toDouble(),
        lng: lng.toDouble(),
        accuracyM: accuracyM.toDouble(),
        at: DateTime.fromMillisecondsSinceEpoch(atMs, isUtc: true),
        batteryPct: battery is int ? battery : null,
        charging: charging is bool ? charging : null,
      );
    }
    return null;
  }

  static FixStop? _stopOf(Object? event) => switch (event) {
    {'type': 'stopped', 'reason': final String reason} =>
      FixStop.values.asNameMap()[reason],
    _ => null,
  };
}
