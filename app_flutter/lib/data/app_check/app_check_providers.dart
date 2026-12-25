// lib/data/app_check/app_check_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/app_check/app_check_token_source.dart';

/// The App Check token for API calls (be#27). Lazy: Firebase is read only when
/// a token is asked for. Tests override it with `NoAppCheckTokenSource`.
final appCheckTokenSourceProvider = Provider<AppCheckTokenSource>(
  (ref) => FirebaseAppCheckTokenSource(),
);
