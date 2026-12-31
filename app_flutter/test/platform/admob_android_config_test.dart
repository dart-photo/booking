import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// AdMob needs its app id in the manifest or the SDK crashes at start (#431).
/// The id comes from DARTNOW_ADMOB_ANDROID_APP_ID, else Google's public test app.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the manifest reads the AdMob app id from a string resource', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'<meta-data\s+android:name="com\.google\.android\.gms\.ads\.APPLICATION_ID"\s+'
          r'android:value="@string/admob_app_id"\s*/>',
        ),
      ),
    );
  });

  test('the resource comes from the secret, else the public test app id', () {
    expect(
      gradle,
      contains(
        'resValue("string", "admob_app_id", '
        'secret("DARTNOW_ADMOB_ANDROID_APP_ID").ifBlank { "ca-app-pub-3940256099942544~3347511713" })',
      ),
    );
  });
}
