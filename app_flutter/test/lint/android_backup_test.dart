import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// be#24: app data (prefs with cached pass codes, tokens) must not leave the
// device through Google backup or device-to-device transfer.
void main() {
  const manifest = 'android/app/src/main/AndroidManifest.xml';
  const rules = 'android/app/src/main/res/xml/data_extraction_rules.xml';

  test('the application element turns backup off', () {
    final text = File(manifest).readAsStringSync();
    final app = RegExp(r'<application[\s\S]*?>').firstMatch(text)!.group(0)!;
    expect(app, contains('android:allowBackup="false"'));
    expect(app, contains('android:fullBackupContent="false"'));
    expect(
      app,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('data extraction rules exclude every domain from both channels', () {
    final text = File(rules).readAsStringSync();
    for (final section in ['cloud-backup', 'device-transfer']) {
      final body = RegExp('<$section>([\\s\\S]*?)</$section>')
          .firstMatch(text)!
          .group(1)!;
      for (final domain in [
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
      ]) {
        expect(
          body,
          contains('<exclude domain="$domain"'),
          reason: '$section must exclude $domain',
        );
      }
    }
  });
}
