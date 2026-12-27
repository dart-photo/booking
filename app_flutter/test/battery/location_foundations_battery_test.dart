import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/location/geolocator_location_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/widgets/widget_host.dart';
import '../support/blur.dart';
import '../support/idle.dart';

class _CountingGateway implements LocationGateway {
  int positionCalls = 0;
  int requestCalls = 0;
  Duration? lastTimeout;

  @override
  Future<bool> isPrecise() async => true;
  @override
  Future<void> requestTemporaryFullAccuracy(String purposeKey) async {}
  @override
  Future<bool> serviceEnabled() async => true;
  @override
  Future<RawPermission> checkPermission() async => RawPermission.granted;
  @override
  Future<RawPermission> requestPermission() async {
    requestCalls++;
    return RawPermission.granted;
  }

  @override
  Future<({double lat, double lng})> lowAccuracyPosition(
    Duration timeout,
  ) async {
    positionCalls++;
    lastTimeout = timeout;
    return (lat: 10.7769, lng: 106.7009);
  }

  @override
  Future<({double lat, double lng, double accuracyM, bool mocked})> position(
    Duration timeout, {
    required bool highAccuracy,
  }) async {
    final p = await lowAccuracyPosition(timeout);
    return (lat: p.lat, lng: p.lng, accuracyM: 50.0, mocked: false);
  }

  @override
  Stream<
    ({double lat, double lng, double accuracyM, DateTime? at, bool mocked})
  >
  positionStream({required bool highAccuracy}) => const Stream.empty();

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

void main() {
  group('widgets at rest do not keep the frame loop running', () {
    testWidgets('AppChip and SegmentedTabs', (tester) async {
      await tester.pumpWidget(
        hostWidget(
          Column(
            children: [
              AppChip(label: 'Cuối tuần', selected: true, onChanged: (_) {}),
              SegmentedTabs<int>(
                options: const [
                  SegmentOption(value: 0, label: 'Dịch vụ'),
                  SegmentOption(value: 1, label: 'Địa điểm'),
                ],
                value: 0,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      );
      await expectIdle(tester);
    });

    for (final state in [LocationPromptState.ask, LocationPromptState.denied]) {
      testWidgets('LocationPromptCard ${state.name}', (tester) async {
        await tester.pumpWidget(
          hostWidget(
            LocationPromptCard(
              state: state,
              onAllow: () {},
              onLater: () {},
              onChooseArea: () {},
            ),
          ),
        );
        await expectIdle(tester);
        expectBlurBudget(max: 1);
      });
    }

    testWidgets('SliverAdaptiveRows and an open sheet', (tester) async {
      await tester.pumpWidget(
        hostWidget(
          Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showAppSheet<void>(
                    context,
                    builder: (_) => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Nội dung'),
                    ),
                  ),
                  child: const Text('mở'),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverAdaptiveRows(
                        itemCount: 20,
                        itemBuilder: (_, i) =>
                            SizedBox(height: 40, child: Text('Mục $i')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await expectIdle(tester);
      await tester.tap(find.text('mở'));
      await expectIdle(tester);
      expectBlurBudget(max: 1); // the sheet frame is the only blur
    });
  });

  testWidgets('SliverAdaptiveRows builds only what is on screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      hostWidget(
        CustomScrollView(
          slivers: [
            SliverAdaptiveRows(
              itemCount: 2000,
              itemBuilder: (_, i) =>
                  SizedBox(height: 60, child: Text('Mục $i')),
            ),
          ],
        ),
      ),
    );
    final built = find.textContaining('Mục ').evaluate().length;
    expect(
      built,
      lessThan(40),
      reason: 'a lazy list, not a Column of all items',
    );
  });

  group('location is a one-shot, low-accuracy, foreground request', () {
    test(
      'one gateway position call per fix, with a deadline, and none for status',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final gateway = _CountingGateway();
        final repo = GeolocatorLocationRepository(
          gateway: gateway,
          prefs: prefs,
        );
        await repo.permissionStatus();
        expect(
          gateway.positionCalls,
          0,
          reason: 'checking permission never reads a position',
        );
        await repo.currentApproxLocation();
        expect(gateway.positionCalls, 1);
        expect(gateway.lastTimeout, const Duration(seconds: 8));
        await repo.request();
        expect(gateway.requestCalls, 1);
      },
    );

    test(
      'the adapter source has one stream (S29.09), no default high accuracy, '
      'no background',
      () {
        final src = File(
          'lib/data/location/geolocator_location_repository.dart',
        ).readAsStringSync();
        expect(src, contains('getCurrentPosition'));
        expect(src, contains('LocationAccuracy.low'));
        expect(src, contains('timeLimit'));
        // One exception (#140): a one-shot high-accuracy fix the caller asks
        // for explicitly (S14.03 arrival); never a stream, never the default.
        expect(
          'LocationAccuracy.high'.allMatches(src).length,
          1,
          reason: 'only the opt-in one-shot fix',
        );
        expect(
          src,
          contains(
            'highAccuracy ? LocationAccuracy.high : LocationAccuracy.low',
          ),
        );
        // One exception (#362): the collector's capture screen (S29.09) reads a
        // position stream while it is open (watchFixes); no other stream.
        expect('getPositionStream'.allMatches(src).length, 1);
        for (final banned in [
          'getServiceStatusStream',
          'requestAlways',
          'foregroundNotificationConfig',
          'Timer.periodic',
        ]) {
          expect(src, isNot(contains(banned)), reason: banned);
        }
      },
    );

    test('only the S14.03 arrival asks for a high-accuracy fix', () {
      final users = [
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File &&
              f.path.endsWith('.dart') &&
              f.readAsStringSync().contains('highAccuracy: true'))
            f.path.replaceAll(r'\', '/'),
      ];
      expect(users, ['lib/features/instant_work/instant_job_controller.dart']);
      final src = File(users.single).readAsStringSync();
      expect('highAccuracy: true'.allMatches(src).length, 1);
    });

    test('the port has exactly one stream, for the collector', () {
      final src = File('lib/data/location/location_repository.dart')
          .readAsStringSync();
      // The port and its fake.
      expect('Stream<LocationFix> watchFixes'.allMatches(src).length, 2);
      expect('Stream<'.allMatches(src).length, 2);
    });

    test('collecting walks never asks for a position itself (be#198)', () {
      // The maps hand it the fixes they read anyway: no extra GPS.
      final files = [
        for (final dir in ['lib/features/spot_walks', 'lib/data/spot_walks'])
          for (final f in Directory(dir).listSync(recursive: true))
            if (f is File && f.path.endsWith('.dart')) f,
      ];
      expect(
        files.map((f) => f.path.replaceAll(r'\', '/')),
        contains('lib/features/spot_walks/walk_collector.dart'),
      );
      for (final file in files) {
        final src = file.readAsStringSync();
        for (final banned in [
          'LocationRepository',
          'locationRepositoryProvider',
          'watchFixes',
          'currentFix',
          'currentPosition',
          'currentApproxLocation',
          'geolocator',
        ]) {
          expect(src, isNot(contains(banned)), reason: '${file.path}: $banned');
        }
      }
    });

    test('Android asks for foreground location only (fine for S29.09)', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final plugin = File(
        'packages/presence_location/android/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('ACCESS_COARSE_LOCATION'));
      expect(manifest, contains('ACCESS_FINE_LOCATION'));
      for (final m in [manifest, plugin]) {
        expect(m, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
      }
      // be#193: the only location service is the one of an available
      // photographer, in the plugin. The app manifest neither declares nor
      // removes its permission (a "remove" would strip the plugin's too).
      expect(manifest, isNot(contains('FOREGROUND_SERVICE_LOCATION')));
      expect(manifest, isNot(contains('foregroundServiceType="')));
      expect(
        plugin,
        contains(
          '<uses-permission '
          'android:name="android.permission.FOREGROUND_SERVICE_LOCATION"/>',
        ),
      );
      final services = RegExp(r'<service[^>]*>').allMatches(plugin);
      final service = services.single.group(0)!;
      expect(service, contains('android:name=".PresenceLocationService"'));
      expect(service, contains('android:foregroundServiceType="location"'));
      expect(service, contains('android:exported="false"'));
    });

    test('Android keeps the service geolocator streams through', () {
      // geolocator binds GeolocatorLocationService before it starts a position
      // stream; with the service removed, watchFixes never sends a fix.
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final service = RegExp(r'<service[^>]*GeolocatorLocationService[^>]*>')
          .firstMatch(manifest)
          ?.group(0);
      expect(service, isNotNull);
      expect(service, isNot(contains('tools:node="remove"')));
      expect(service, contains('tools:remove="android:foregroundServiceType"'));
    });

    test(
      'iOS asks for when-in-use location only, with a Vietnamese reason',
      () {
        final plist = File('ios/Runner/Info.plist').readAsStringSync();
        expect(
          plist,
          contains('<key>NSLocationWhenInUseUsageDescription</key>'),
        );
        final reason = RegExp(
          r'<key>NSLocationWhenInUseUsageDescription</key>\s*<string>([^<]+)</string>',
        ).firstMatch(plist)!.group(1)!;
        // #362: collectors store the coordinates of a viewpoint (O2).
        expect(reason, contains('gợi ý sự kiện quanh đây'));
        expect(reason, contains('toạ độ chỗ đứng chụp'));
        expect(reason, contains('dẫn đường quanh điểm chụp'));
        for (final banned in [
          'NSLocationAlwaysAndWhenInUseUsageDescription',
          'NSLocationAlwaysUsageDescription',
        ]) {
          expect(plist, isNot(contains(banned)), reason: banned);
        }
        // Customers keep the reduced default; the capture and meeting screens
        // (#362) and the guiding on S29.07 (be#223) ask for a temporary
        // full-accuracy grant, each with its own reason, and nothing else may.
        expect(plist, contains('<key>NSLocationDefaultAccuracyReduced</key>'));
        final temp = RegExp(
          r'<key>NSLocationTemporaryUsageDescriptionDictionary</key>\s*<dict>(.*?)</dict>',
          dotAll: true,
        ).firstMatch(plist)!.group(1)!;
        expect(
          RegExp('<key>([^<]+)</key>').allMatches(temp).map((m) => m.group(1)),
          ['viewpointCapture', 'mapNavigation'],
        );
        // No background mode may include location.
        final modes = RegExp(
          r'<key>UIBackgroundModes</key>\s*<array>(.*?)</array>',
          dotAll: true,
        ).firstMatch(plist);
        expect(modes?.group(1) ?? '', isNot(contains('location')));
      },
    );
  });
}
