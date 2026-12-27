import 'package:geolocator/geolocator.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum RawPermission { denied, deniedForever, granted }

/// The few platform calls the repository needs, so the permission logic can
/// be tested without a device.
abstract class LocationGateway {
  Future<bool> serviceEnabled();
  Future<RawPermission> checkPermission();
  Future<RawPermission> requestPermission();

  /// Throws on failure or timeout.
  Future<({double lat, double lng})> lowAccuracyPosition(Duration timeout);

  /// A fix with the platform's accuracy (`Position.accuracy`, metres).
  /// Throws on failure or timeout.
  Future<({double lat, double lng, double accuracyM, bool mocked})> position(
    Duration timeout, {
    required bool highAccuracy,
  });
  Future<bool> openAppSettings();

  /// Whether the platform gives precise (not approximate) positions.
  Future<bool> isPrecise();

  /// Asks the OS for a temporary full-accuracy grant (iOS 14+; other
  /// platforms ignore it). Throws on failure.
  Future<void> requestTemporaryFullAccuracy(String purposeKey);

  /// The platform's position stream (no timeout; ends on cancel).
  Stream<
    ({double lat, double lng, double accuracyM, DateTime? at, bool mocked})
  >
  positionStream({required bool highAccuracy});

  /// The system's location switch page.
  Future<bool> openLocationSettings();
}

class GeolocatorGateway implements LocationGateway {
  const GeolocatorGateway();

  RawPermission _map(LocationPermission p) => switch (p) {
    LocationPermission.always ||
    LocationPermission.whileInUse => RawPermission.granted,
    LocationPermission.deniedForever => RawPermission.deniedForever,
    LocationPermission.denied ||
    LocationPermission.unableToDetermine => RawPermission.denied,
  };

  @override
  Future<bool> serviceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<RawPermission> checkPermission() async =>
      _map(await Geolocator.checkPermission());

  @override
  Future<RawPermission> requestPermission() async =>
      _map(await Geolocator.requestPermission());

  @override
  Future<({double lat, double lng})> lowAccuracyPosition(
    Duration timeout,
  ) async {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: timeout,
      ),
    );
    return (lat: p.latitude, lng: p.longitude);
  }

  @override
  Future<({double lat, double lng, double accuracyM, bool mocked})> position(
    Duration timeout, {
    required bool highAccuracy,
  }) async {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: highAccuracy ? LocationAccuracy.high : LocationAccuracy.low,
        timeLimit: timeout,
      ),
    );
    return (
      lat: p.latitude,
      lng: p.longitude,
      accuracyM: p.accuracy,
      mocked: p.isMocked,
    );
  }

  @override
  Stream<
    ({double lat, double lng, double accuracyM, DateTime? at, bool mocked})
  >
  positionStream({required bool highAccuracy}) =>
      Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: highAccuracy
              ? LocationAccuracy.best
              : LocationAccuracy.medium,
          distanceFilter: 0,
        ),
      ).map(
        (p) => (
          lat: p.latitude,
          lng: p.longitude,
          accuracyM: p.accuracy,
          at: p.timestamp,
          mocked: p.isMocked,
        ),
      );

  @override
  Future<bool> isPrecise() async =>
      await Geolocator.getLocationAccuracy() != LocationAccuracyStatus.reduced;

  @override
  Future<void> requestTemporaryFullAccuracy(String purposeKey) async {
    await Geolocator.requestTemporaryFullAccuracy(purposeKey: purposeKey);
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

class GeolocatorLocationRepository implements LocationRepository {
  GeolocatorLocationRepository({
    required this._gateway,
    required this._prefs,
    DateTime Function()? now,
  }) : _now = now ?? (() => DateTime.now().toUtc());

  /// Set the first time we show the OS dialog. The platform reports "denied"
  /// both before the first request and after one refusal; this flag tells
  /// the two apart.
  static const askedKey = 'locationAsked';

  final LocationGateway _gateway;
  final SharedPreferences _prefs;
  final DateTime Function() _now;

  @override
  Future<LocationPermissionStatus> permissionStatus() async {
    if (!await _gateway.serviceEnabled()) {
      return LocationPermissionStatus.serviceOff;
    }
    return switch (await _gateway.checkPermission()) {
      RawPermission.granted => LocationPermissionStatus.granted,
      RawPermission.deniedForever => LocationPermissionStatus.deniedForever,
      RawPermission.denied =>
        _prefs.getBool(askedKey) == true
            ? LocationPermissionStatus.denied
            : LocationPermissionStatus.notAsked,
    };
  }

  @override
  Future<LocationPermissionStatus> request() async {
    if (!await _gateway.serviceEnabled()) {
      return LocationPermissionStatus.serviceOff;
    }
    final result = await _gateway.requestPermission();
    await _prefs.setBool(askedKey, true);
    return switch (result) {
      RawPermission.granted => LocationPermissionStatus.granted,
      RawPermission.deniedForever => LocationPermissionStatus.deniedForever,
      RawPermission.denied => LocationPermissionStatus.denied,
    };
  }

  @override
  Future<ApproxLocation?> currentApproxLocation({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      final p = await _gateway.lowAccuracyPosition(timeout).timeout(timeout);
      return ApproxLocation(lat: p.lat, lng: p.lng, capturedAt: _now());
    } on Exception catch (_) {
      return null;
    }
  }

  @override
  Future<({double lat, double lng})?> currentPosition({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      final status = await permissionStatus();
      if (status != LocationPermissionStatus.granted) {
        return null;
      }
      return await _gateway.lowAccuracyPosition(timeout).timeout(timeout);
    } on Exception catch (_) {
      return null;
    }
  }

  @override
  Future<LocationFix?> currentFix({
    bool highAccuracy = false,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      if (await permissionStatus() != LocationPermissionStatus.granted) {
        return null;
      }
      final p = await _gateway
          .position(timeout, highAccuracy: highAccuracy)
          .timeout(timeout);
      return LocationFix(
        lat: p.lat,
        lng: p.lng,
        accuracyM: p.accuracyM,
        mocked: p.mocked,
      );
    } on Exception catch (_) {
      return null;
    }
  }

  @override
  Stream<LocationFix> watchFixes({bool highAccuracy = true}) async* {
    if (await permissionStatus() != LocationPermissionStatus.granted) return;
    yield* _gateway
        .positionStream(highAccuracy: highAccuracy)
        .map(
          (p) => LocationFix(
            lat: p.lat,
            lng: p.lng,
            accuracyM: p.accuracyM,
            at: p.at,
            mocked: p.mocked,
          ),
        );
  }

  /// Must match the key of `NSLocationTemporaryUsageDescriptionDictionary`
  /// in Info.plist.
  static const purposeKey = 'viewpointCapture';

  @override
  Future<bool> ensurePreciseAccuracy() async {
    try {
      if (await _gateway.isPrecise()) return true;
      await _gateway.requestTemporaryFullAccuracy(purposeKey);
      // Not the answer of the request: other platforms report precise
      // without changing anything.
      return await _gateway.isPrecise();
    } on Object catch (_) {
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    await _gateway.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await _gateway.openLocationSettings();
  }
}
