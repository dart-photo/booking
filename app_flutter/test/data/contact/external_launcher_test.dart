import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/contact/external_launcher.dart';

void main() {
  group('isAllowedExternalUri (M13)', () {
    test('allows expected external schemes', () {
      for (final raw in [
        'https://maps.google.com/?q=10,106',
        'tel:+84901234567',
        'mailto:support@dartbooking.vn',
        'geo:10.77,106.69',
        'momo://app?action=pay',
        'zalopay://pay',
        'vnpay://pay',
      ]) {
        expect(isAllowedExternalUri(Uri.parse(raw), allowHttp: false), isTrue, reason: raw);
      }
    });

    test('rejects dangerous schemes and http when allowHttp is false', () {
      for (final raw in [
        'http://example.com',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'data:text/html,<script>',
        'intent://scan/#Intent;end',
        'ftp://files.example.com/a',
      ]) {
        expect(isAllowedExternalUri(Uri.parse(raw), allowHttp: false), isFalse, reason: raw);
      }
      expect(isAllowedExternalUri(Uri.parse('http://10.0.2.2:8787'), allowHttp: true), isTrue);
    });
  });
}
