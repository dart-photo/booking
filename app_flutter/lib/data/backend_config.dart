// lib/data/backend_config.dart
import 'package:flutter/foundation.dart';

/// Where the self-hosted API (booking-be) lives. Set at build time:
/// `--dart-define=BASE_URL=http://10.0.2.2:8787`.
///
/// The only backend is the API since thanhngochoang/booking-be#60; `BACKEND`
/// is still read so an old `BACKEND=firebase` fails loudly instead of silently
/// talking to the API.
class BackendConfig {
  const BackendConfig(this.baseUrl);

  factory BackendConfig.parse({
    String backend = 'selfhosted',
    String baseUrl = '',
  }) {
    switch (backend) {
      case '':
      case 'selfhosted':
        break;
      case 'firebase':
        throw ArgumentError(
          'BACKEND=firebase was removed in thanhngochoang/booking-be#60',
        );
      default:
        throw ArgumentError.value(backend, 'BACKEND', 'must be selfhosted');
    }
    final uri = Uri.tryParse(baseUrl);
    final ok =
        uri != null &&
        (uri.isScheme('http') || uri.isScheme('https')) &&
        uri.host.isNotEmpty;
    if (!ok) {
      throw ArgumentError.value(
        baseUrl,
        'BASE_URL',
        'must be an http(s) URL (--dart-define=BASE_URL=...)',
      );
    }
    if (kReleaseMode && !uri.isScheme('https')) {
      throw ArgumentError.value(
        baseUrl,
        'BASE_URL',
        'release builds need https',
      );
    }
    return BackendConfig(uri);
  }

  factory BackendConfig.fromEnvironment() => BackendConfig.parse(
    backend: const String.fromEnvironment(
      'BACKEND',
      defaultValue: 'selfhosted',
    ),
    baseUrl: const String.fromEnvironment('BASE_URL'),
  );

  final Uri baseUrl;
}
