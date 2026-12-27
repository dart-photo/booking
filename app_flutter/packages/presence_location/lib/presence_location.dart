/// The app's own OS location service (be#193). It only speaks in channel
/// types; the app maps them to its domain (`NativeFixSource`).
library;

import 'package:flutter/services.dart';

/// How often and how precisely positions come.
class PresenceMode {
  const PresenceMode({
    required this.intervalMs,
    required this.priority,
    this.minDistanceM = 0,
  });

  final int intervalMs;

  /// `low`, `balanced` or `high`.
  final String priority;
  final int minDistanceM;

  Map<String, Object?> toMap() => {
    'intervalMs': intervalMs,
    'minDistanceM': minDistanceM,
    'priority': priority,
  };
}

/// The ongoing notification; every text comes from the app's strings.
class PresenceNotification {
  const PresenceNotification({
    required this.title,
    required this.body,
    required this.stopLabel,
    required this.channelName,
  });

  final String title;
  final String body;

  /// The action that ends the service.
  final String stopLabel;

  /// The name of the notification channel in the system settings.
  final String channelName;

  Map<String, Object?> toMap() => {
    'title': title,
    'body': body,
    'stopLabel': stopLabel,
    'channelName': channelName,
  };
}

class PresenceLocation {
  PresenceLocation();

  static const _methods = MethodChannel('presence_location');
  static const _events = EventChannel('presence_location/events');

  /// `{type: 'fix', lat, lng, accuracyM, atMs, batteryPct, charging}` or
  /// `{type: 'stopped', reason}`. One broadcast stream for all listeners.
  late final Stream<Object?> events = _events.receiveBroadcastStream();

  Future<void> start(PresenceMode mode, PresenceNotification notification) =>
      _methods.invokeMethod('start', {
        ...mode.toMap(),
        ...notification.toMap(),
      });

  Future<void> setMode(PresenceMode mode, PresenceNotification notification) =>
      _methods.invokeMethod('setMode', {
        ...mode.toMap(),
        ...notification.toMap(),
      });

  Future<void> stop() => _methods.invokeMethod('stop');

  Future<void> prompt({required String title, required String body}) =>
      _methods.invokeMethod('prompt', {'title': title, 'body': body});

  /// One `fix` event has been handled: the CPU may sleep.
  Future<void> done() => _methods.invokeMethod('done');
}
