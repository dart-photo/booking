import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/geolocator_location_repository.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Gateway implements LocationGateway {
  bool service = true;
  RawPermission raw = RawPermission.denied;
  RawPermission afterRequest = RawPermission.granted;
  Object? positionError;
  bool hang = false;
  int settingsCalls = 0;
  int locationSettingsCalls = 0;

  bool precise = true;
  bool preciseAfterAsk = true;
  Object? askError;
  final asked = <String>[];

  @override
  Future<bool> isPrecise() async => precise;
  @override
  Future<void> requestTemporaryFullAccuracy(String purposeKey) async {
    asked.add(purposeKey);
    if (askError != null) throw askError!;
    precise = preciseAfterAsk;
  }

  @override
  Future<bool> serviceEnabled() async => service;
  @override
  Future<RawPermission> checkPermission() async => raw;
  @override
  Future<RawPermission> requestPermission() async => raw = afterRequest;
  @override
  Future<({double lat, double lng})> lowAccuracyPosition(
    Duration timeout,
  ) async {
    if (hang) {
      await Completer<void>().future;
    }
    if (positionError != null) {
      throw positionError!;
    }
    return (lat: 10.7769, lng: 106.7009);
  }

  /// What [position] reports; `positionError` and `hang` apply too.
  double accuracyM = 42;
  bool mocked = false;
  bool? lastHighAccuracy;

  @override
  Future<({double lat, double lng, double accuracyM, bool mocked})> position(
    Duration timeout, {
    required bool highAccuracy,
  }) async {
    lastHighAccuracy = highAccuracy;
    final p = await lowAccuracyPosition(timeout);
    return (lat: p.lat, lng: p.lng, accuracyM: accuracyM, mocked: mocked);
  }

  final stream =
      StreamController<
        ({double lat, double lng, double accuracyM, DateTime? at, bool mocked})
      >.broadcast();
  bool? streamHighAccuracy;

  @override
  Stream<
    ({double lat, double lng, double accuracyM, DateTime? at, bool mocked})
  >
  positionStream({required bool highAccuracy}) {
    streamHighAccuracy = highAccuracy;
    return stream.stream;
  }

  @override
  Future<bool> openAppSettings() async {
    settingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsCalls++;
    return true;
  }
}

Future<(GeolocatorLocationRepository, _Gateway, SharedPreferences)>
_make() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final gateway = _Gateway();
  final repo = GeolocatorLocationRepository(
    gateway: gateway,
    prefs: prefs,
    now: () => DateTime.utc(2026, 10, 1, 5),
  );
  return (repo, gateway, prefs);
}

void main() {
  group('ApproxLocation', () {
    final loc = ApproxLocation(
      lat: 10.7769,
      lng: 106.7009,
      capturedAt: DateTime.utc(2026, 10, 1, 5),
    );
    test('derives geohash5 and geohash6 prefixes', () {
      expect(loc.geohash6, startsWith(loc.geohash5));
      expect(loc.geohash5, hasLength(5));
      expect(loc.geohash6, hasLength(6));
    });
    test('is stale after 30 minutes', () {
      expect(loc.isStale(DateTime.utc(2026, 10, 1, 5, 29)), isFalse);
      expect(loc.isStale(DateTime.utc(2026, 10, 1, 5, 31)), isTrue);
    });
    test('toString never prints coordinates', () {
      expect(loc.toString(), 'ApproxLocation(<redacted>)');
    });
  });

  group('FakeLocationRepository', () {
    test('request only moves notAsked or denied', () async {
      final fake = FakeLocationRepository();
      expect(await fake.request(), LocationPermissionStatus.granted);
      final forever = FakeLocationRepository(
        status: LocationPermissionStatus.deniedForever,
      );
      expect(await forever.request(), LocationPermissionStatus.deniedForever);
      final off = FakeLocationRepository(
        status: LocationPermissionStatus.serviceOff,
      );
      expect(await off.request(), LocationPermissionStatus.serviceOff);
      expect(fake.requestCalls, 1);
    });
  });

  group('FakeLocationRepository denied', () {
    test('request moves denied to statusAfterRequest', () async {
      final fake = FakeLocationRepository(
        status: LocationPermissionStatus.denied,
        statusAfterRequest: LocationPermissionStatus.deniedForever,
      );
      expect(await fake.request(), LocationPermissionStatus.deniedForever);
    });
  });

  group('GeolocatorLocationRepository.permissionStatus', () {
    test('service off wins over everything', () async {
      final (repo, gateway, _) = await _make();
      gateway.service = false;
      gateway.raw = RawPermission.granted;
      expect(
        await repo.permissionStatus(),
        LocationPermissionStatus.serviceOff,
      );
    });

    test(
      'denied before any request is "not asked", after one it is "denied"',
      () async {
        final (repo, gateway, _) = await _make();
        expect(
          await repo.permissionStatus(),
          LocationPermissionStatus.notAsked,
        );
        gateway.afterRequest = RawPermission.denied;
        expect(await repo.request(), LocationPermissionStatus.denied);
        expect(await repo.permissionStatus(), LocationPermissionStatus.denied);
      },
    );

    test('granted and denied-forever map straight through', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      expect(await repo.permissionStatus(), LocationPermissionStatus.granted);
      gateway.raw = RawPermission.deniedForever;
      expect(
        await repo.permissionStatus(),
        LocationPermissionStatus.deniedForever,
      );
    });
  });

  group('GeolocatorLocationRepository.request', () {
    test('records that we asked, and returns the new status', () async {
      final (repo, gateway, prefs) = await _make();
      gateway.afterRequest = RawPermission.granted;
      expect(await repo.request(), LocationPermissionStatus.granted);
      expect(prefs.getBool(GeolocatorLocationRepository.askedKey), isTrue);
    });

    test('does not show a dialog when the service is off', () async {
      final (repo, gateway, prefs) = await _make();
      gateway.service = false;
      expect(await repo.request(), LocationPermissionStatus.serviceOff);
      expect(prefs.getBool(GeolocatorLocationRepository.askedKey), isNull);
    });

    test('a refusal that cannot be asked again is denied-forever', () async {
      final (repo, gateway, _) = await _make();
      gateway.afterRequest = RawPermission.deniedForever;
      expect(await repo.request(), LocationPermissionStatus.deniedForever);
    });
  });

  group('GeolocatorLocationRepository.currentApproxLocation', () {
    test('returns the fix stamped with the injected clock', () async {
      final (repo, _, _) = await _make();
      final loc = await repo.currentApproxLocation();
      expect(loc!.capturedAt, DateTime.utc(2026, 10, 1, 5));
      expect(loc.geohash5, hasLength(5));
    });

    test('gives null when the platform throws an Exception', () async {
      final (repo, gateway, _) = await _make();
      gateway.positionError = Exception('no fix');
      expect(await repo.currentApproxLocation(), isNull);
    });

    test('lets an Error (a bug) propagate', () async {
      final (repo, gateway, _) = await _make();
      gateway.positionError = StateError('bug');
      await expectLater(
        repo.currentApproxLocation(),
        throwsA(isA<StateError>()),
      );
    });

    test('gives null when no fix arrives within the timeout', () async {
      final (repo, gateway, _) = await _make();
      gateway.hang = true;
      final loc = await repo.currentApproxLocation(
        timeout: const Duration(milliseconds: 20),
      );
      expect(loc, isNull);
    });

    test('openSettings goes to the OS app settings', () async {
      final (repo, gateway, _) = await _make();
      await repo.openSettings();
      expect(gateway.settingsCalls, 1);
      expect(gateway.locationSettingsCalls, 0);
    });

    test('openLocationSettings goes to the OS location switch', () async {
      final (repo, gateway, _) = await _make();
      await repo.openLocationSettings();
      expect(gateway.locationSettingsCalls, 1);
      expect(gateway.settingsCalls, 0);
    });
  });

  group('currentPosition', () {
    test('returns null when permission is not granted', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.denied;
      final pos = await repo.currentPosition();
      expect(pos, isNull);
    });

    test('returns coordinates when permission is granted', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      final pos = await repo.currentPosition();
      expect(pos, isNotNull);
      expect(pos!.lat, 10.7769);
      expect(pos.lng, 106.7009);
    });

    test('returns null when gateway throws', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      gateway.positionError = Exception('device GPS failed');
      final pos = await repo.currentPosition();
      expect(pos, isNull);
    });
  });

  group('currentFix', () {
    test('returns the platform accuracy, low power by default', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      final fix = await repo.currentFix();
      expect(fix!.lat, 10.7769);
      expect(fix.lng, 106.7009);
      expect(fix.accuracyM, 42);
      expect(fix.mocked, isFalse);
      expect(gateway.lastHighAccuracy, isFalse);
      expect(fix.toString(), isNot(contains('10.77')));
    });

    test('highAccuracy asks the gateway for a GPS-grade fix', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      gateway
        ..accuracyM = 8
        ..mocked = true;
      final fix = await repo.currentFix(highAccuracy: true);
      expect(fix!.accuracyM, 8);
      expect(fix.mocked, isTrue);
      expect(gateway.lastHighAccuracy, isTrue);
    });

    test('returns null without permission, and asks nothing', () async {
      final (repo, gateway, _) = await _make();
      expect(await repo.currentFix(), isNull);
      expect(gateway.lastHighAccuracy, isNull);
    });

    test('returns null when the gateway throws', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      gateway.positionError = Exception('device GPS failed');
      expect(await repo.currentFix(), isNull);
    });
  });

  group('watchFixes', () {
    test('streams fixes with their accuracy and time while granted', () async {
      final (repo, gateway, _) = await _make();
      gateway.raw = RawPermission.granted;
      final got = <LocationFix>[];
      final sub = repo.watchFixes().listen(got.add);
      await Future<void>.delayed(Duration.zero);
      final at = DateTime.utc(2026, 10, 1, 5, 0, 3);
      gateway.stream.add((
        lat: 1.0,
        lng: 2.0,
        accuracyM: 7.0,
        at: at,
        mocked: true,
      ));
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(got, hasLength(1));
      expect(got.single.accuracyM, 7);
      expect(got.single.at, at);
      expect(got.single.mocked, isTrue);
      expect(gateway.streamHighAccuracy, isTrue);
    });

    test('is empty without permission', () async {
      final (repo, _, _) = await _make();
      expect(await repo.watchFixes().toList(), isEmpty);
    });

    test('FakeLocationRepository.emit reaches listeners', () async {
      final fake = FakeLocationRepository();
      final got = <LocationFix>[];
      final sub = fake.watchFixes().listen(got.add);
      fake.emit(const LocationFix(lat: 1, lng: 2, accuracyM: 3));
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(got, hasLength(1));
    });
  });

  group('ensurePreciseAccuracy', () {
    test('precise already: no question to the OS', () async {
      final (repo, gateway, _) = await _make();
      expect(await repo.ensurePreciseAccuracy(), isTrue);
      expect(gateway.asked, isEmpty);
    });

    test('approximate: asks once with the plist purpose key', () async {
      final (repo, gateway, _) = await _make();
      gateway.precise = false;
      expect(await repo.ensurePreciseAccuracy(), isTrue);
      expect(gateway.asked, ['viewpointCapture']);
    });

    test('the guiding asks with its own purpose key', () async {
      final (repo, gateway, _) = await _make();
      gateway.precise = false;
      await repo.ensurePreciseAccuracy(purposeKey: 'mapNavigation');
      expect(gateway.asked, ['mapNavigation']);
    });

    test('still approximate after the ask (refused, or Android)', () async {
      final (repo, gateway, _) = await _make();
      gateway
        ..precise = false
        ..preciseAfterAsk = false;
      expect(await repo.ensurePreciseAccuracy(), isFalse);
    });

    test('a platform error answers not precise', () async {
      final (repo, gateway, _) = await _make();
      gateway
        ..precise = false
        ..askError = StateError('no plist key');
      expect(await repo.ensurePreciseAccuracy(), isFalse);
    });
  });

  test('the repository stores no coordinates', () async {
    final (repo, _, prefs) = await _make();
    await repo.request();
    await repo.currentApproxLocation();
    for (final key in prefs.getKeys()) {
      final value = prefs.get(key).toString();
      expect(value, isNot(contains('10.77')), reason: key);
      expect(value, isNot(contains('106.70')), reason: key);
    }
    expect(prefs.getKeys(), {GeolocatorLocationRepository.askedKey});
  });
}
