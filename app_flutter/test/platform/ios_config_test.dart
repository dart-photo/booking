import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps the iOS config honest without Xcode: every secret or personal value
/// in `Info.plist` is a `$(VARIABLE)` from the gitignored
/// `ios/Flutter/Secrets.xcconfig`, whose committed example lists them all.
void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  final entitlements = File('ios/Runner/Runner.entitlements')
      .readAsStringSync();
  final example = File('ios/Flutter/Secrets.xcconfig.example')
      .readAsStringSync();
  final gitignore = File('.gitignore').readAsStringSync();

  /// The `<string>` values of the `<array>` right after `<key>key</key>`.
  List<String> arrayAfter(String key) {
    final m = RegExp(
      '<key>${RegExp.escape(key)}</key>\\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist);
    if (m == null) return const [];
    return RegExp('<string>(.*?)</string>')
        .allMatches(m.group(1)!)
        .map((s) => s.group(1)!)
        .toList();
  }

  String? stringAfter(String key) =>
      RegExp('<key>${RegExp.escape(key)}</key>\\s*<string>(.*?)</string>')
          .firstMatch(plist)
          ?.group(1);

  test('Google and Facebook keys read the secrets xcconfig', () {
    expect(stringAfter('GIDClientID'), r'$(GOOGLE_IOS_CLIENT_ID)');
    expect(stringAfter('FacebookAppID'), r'$(FACEBOOK_APP_ID)');
    expect(stringAfter('FacebookClientToken'), r'$(FACEBOOK_CLIENT_TOKEN)');
    expect(stringAfter('FacebookDisplayName'), isNotEmpty);
  });

  test('AdMob reads its app id from the secrets xcconfig (#431)', () {
    expect(stringAfter('GADApplicationIdentifier'), r'$(GOOGLE_ADMOB_APP_ID)');
    final networks = RegExp(
      r'<key>SKAdNetworkIdentifier</key>\s*<string>(.*?)</string>',
    ).allMatches(plist).map((m) => m.group(1)!).toList();
    expect(networks, contains('cstr6suwn9.skadnetwork'));
    expect(networks.toSet(), hasLength(networks.length));
    for (final n in networks) {
      expect(n, matches(RegExp(r'^[a-z0-9]+\.skadnetwork$')), reason: n);
    }
  });

  test('AdMob app id defaults to the test app before the secrets include', () {
    for (final name in ['Debug', 'Release']) {
      final xc = File('ios/Flutter/$name.xcconfig').readAsStringSync();
      final def = xc.indexOf(
        'GOOGLE_ADMOB_APP_ID = ca-app-pub-3940256099942544~1458002511',
      );
      expect(def, isNonNegative, reason: name);
      expect(def, lessThan(xc.indexOf('#include? "Secrets.xcconfig"')));
    }
  });

  test('no tracking prompt: ads are non-personalised only (#431)', () {
    expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
  });

  test('URL types cover Google, Facebook and phone-auth reCAPTCHA', () {
    final types = RegExp(
      r'<key>CFBundleURLTypes</key>\s*<array>(.*?)</array>\s*<key>',
      dotAll: true,
    ).firstMatch(plist)?.group(1);
    expect(types, isNotNull);
    for (final scheme in [
      r'$(GOOGLE_REVERSED_CLIENT_ID)',
      r'fb$(FACEBOOK_APP_ID)',
      r'$(FIREBASE_ENCODED_APP_ID)',
    ]) {
      expect(types, contains('<string>$scheme</string>'), reason: scheme);
    }
  });

  test('query schemes keep tel and add Facebook', () {
    expect(
      arrayAfter('LSApplicationQueriesSchemes'),
      containsAll([
        'tel',
        'fbapi',
        'fb-messenger-share-api',
        'fbauth2',
        'fbshareextension',
      ]),
    );
  });

  test('the only background mode is remote-notification', () {
    expect(arrayAfter('UIBackgroundModes'), ['remote-notification']);
  });

  test('every permission prompt is Vietnamese', () {
    final prompts = RegExp(
      r'<key>(NS\w+UsageDescription)</key>\s*<string>(.*?)</string>',
    ).allMatches(plist).toList();
    expect(
      prompts.map((m) => m.group(1)),
      containsAll([
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
        'NSLocationWhenInUseUsageDescription',
      ]),
    );
    for (final m in prompts) {
      expect(
        m.group(2),
        matches(RegExp('[à-ỹÀ-Ỹđ]')),
        reason: '${m.group(1)} must be Vietnamese with diacritics',
      );
    }
  });

  test('no literal secret in Info.plist', () {
    expect(plist, isNot(matches(RegExp(r'\b\d{15,16}\b'))));
    expect(plist, isNot(contains('.apps.googleusercontent.com')));
  });

  test('every plist variable is listed in Secrets.xcconfig.example', () {
    final used = RegExp(r'\$\(((?:GOOGLE|FACEBOOK|FIREBASE)_\w+)\)')
        .allMatches(plist)
        .map((m) => m.group(1)!)
        .toSet();
    expect(used, isNotEmpty);
    final declared = RegExp(
      r'^(\w+)\s*=',
      multiLine: true,
    ).allMatches(example).map((m) => m.group(1)!).toSet();
    expect(declared, containsAll(used));
    expect(declared, contains('DEVELOPMENT_TEAM'));
  });

  test('Debug and Release include the optional secrets file', () {
    for (final name in ['Debug', 'Release']) {
      expect(
        File('ios/Flutter/$name.xcconfig').readAsStringSync(),
        contains('#include? "Secrets.xcconfig"'),
        reason: name,
      );
    }
  });

  test('secrets and the Firebase plist stay out of git', () {
    expect(gitignore, contains('ios/Flutter/Secrets.xcconfig\n'));
    expect(gitignore, contains('ios/Runner/GoogleService-Info.plist'));
  });

  test('entitlements: push, Sign in with Apple and App Attest', () {
    expect(entitlements, contains('<key>aps-environment</key>'));
    expect(
      entitlements,
      contains('<key>com.apple.developer.applesignin</key>'),
    );
    expect(
      entitlements,
      contains(
        '<key>com.apple.developer.devicecheck.appattest-environment</key>',
      ),
    );
  });

  test('only the permissions the app uses have a prompt', () {
    // Under Swift Package Manager permission_handler compiles in the
    // permission APIs whose usage description is in Info.plist; an unused one
    // is an App Store rejection (ITMS-90683).
    final keys = RegExp(r'<key>(NS\w+UsageDescription(?:Dictionary)?)</key>')
        .allMatches(plist)
        .map((m) => m.group(1))
        .toSet();
    expect(keys, {
      'NSCameraUsageDescription',
      'NSPhotoLibraryUsageDescription',
      'NSLocationWhenInUseUsageDescription',
      'NSLocationTemporaryUsageDescriptionDictionary',
    });
  });

  test('plugins come through Swift Package Manager, not CocoaPods', () {
    expect(File('ios/Podfile').existsSync(), isFalse);
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains('FlutterGeneratedPluginSwiftPackage'),
    );
  });

  test('the privacy manifest ships in the app bundle, with no tracking', () {
    final manifest = File('ios/Runner/PrivacyInfo.xcprivacy')
        .readAsStringSync();
    expect(
      manifest,
      matches(RegExp(r'<key>NSPrivacyTracking</key>\s*<false/>')),
    );
    expect(manifest, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains('PrivacyInfo.xcprivacy in Resources'),
    );
  });

  test('the launch screen sits on the dark aurora canvas', () {
    final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard')
        .readAsStringSync();
    // tokens.json dark background (forest.900) = #031A0D.
    expect(storyboard, contains('red="0.011764705882352941"'));
    expect(storyboard, contains('green="0.10196078431372549"'));
    expect(storyboard, contains('blue="0.050980392156862744"'));
  });
}
