import 'package:flutter/foundation.dart';

/// Where the local Firebase Auth emulator listens (booking-be
/// docker/auth-emulator).
class EmulatorConfig {
  const EmulatorConfig(this.host);

  final String host;

  int get authPort => 9099;
}

final _host = RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9.\-]*[A-Za-z0-9])?$');

/// The Auth emulator is used only by debug builds started with
/// `--dart-define=USE_EMULATORS=true`; otherwise null (real Firebase Auth).
/// Default host: `10.0.2.2` on Android (the emulator's alias for this Mac),
/// `127.0.0.1` elsewhere (iOS Simulator). `--dart-define=EMULATOR_HOST=…`
/// overrides it: `10.0.3.2` for Genymotion, the Mac's LAN IP for a real
/// device, `127.0.0.1` with `adb reverse`.
EmulatorConfig? resolveEmulatorConfig({
  required bool debugBuild,
  required bool useEmulators,
  required String hostOverride,
  required TargetPlatform platform,
}) {
  if (!debugBuild || !useEmulators) return null;
  final override = hostOverride.trim();
  if (override.isNotEmpty) {
    if (!_host.hasMatch(override)) {
      throw ArgumentError.value(
        override,
        'EMULATOR_HOST',
        'expected a host name or IPv4 address, without scheme, port or path',
      );
    }
    return EmulatorConfig(override);
  }
  return EmulatorConfig(
    platform == TargetPlatform.android ? '10.0.2.2' : '127.0.0.1',
  );
}

/// [resolveEmulatorConfig] for this build and device.
EmulatorConfig? emulatorConfigFromEnvironment() => resolveEmulatorConfig(
  debugBuild: kDebugMode,
  useEmulators: const bool.fromEnvironment('USE_EMULATORS'),
  hostOverride: const String.fromEnvironment('EMULATOR_HOST'),
  platform: defaultTargetPlatform,
);
