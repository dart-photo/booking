// test/data/backend_config_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/backend_config.dart';

void main() {
  test('BASE_URL is required', () {
    expect(() => BackendConfig.parse(), throwsArgumentError);
    expect(() => BackendConfig.parse(baseUrl: 'ftp://x'), throwsArgumentError);
    expect(() => BackendConfig.parse(baseUrl: 'http://'), throwsArgumentError);
  });

  test('release builds need https', () {
    // `flutter test` is a debug build, so the https refusal of release mode is
    // pinned on its source; https itself is always accepted.
    expect(
      BackendConfig.parse(baseUrl: 'https://api.example.vn').baseUrl,
      Uri.parse('https://api.example.vn'),
    );
    final src = File('lib/data/backend_config.dart').readAsStringSync();
    expect(src, contains('kReleaseMode && !uri.isScheme'));
  });

  test('BACKEND=firebase is refused with a message naming '
      'thanhngochoang/booking-be#60', () {
    expect(
      () => BackendConfig.parse(
        backend: 'firebase',
        baseUrl: 'http://10.0.2.2:8787',
      ),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('thanhngochoang/booking-be#60'),
        ),
      ),
    );
    expect(
      () => BackendConfig.parse(backend: 'supabase', baseUrl: 'http://x'),
      throwsArgumentError,
    );
  });

  test('no define means selfhosted', () {
    final c = BackendConfig.parse(baseUrl: 'http://10.0.2.2:8787');
    expect(c.baseUrl, Uri.parse('http://10.0.2.2:8787'));
    expect(
      BackendConfig.parse(backend: '', baseUrl: 'http://10.0.2.2:8787').baseUrl,
      c.baseUrl,
    );
  });
}
