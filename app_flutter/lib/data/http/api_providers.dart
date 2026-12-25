// lib/data/http/api_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/app_check/app_check_providers.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_client.dart';

final backendConfigProvider = Provider<BackendConfig>(
  (ref) => BackendConfig.fromEnvironment(),
);

final idTokenSourceProvider = Provider<IdTokenSource>(
  (ref) => FirebaseIdTokenSource(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    baseUrl: ref.watch(backendConfigProvider).baseUrl,
    tokens: ref.watch(idTokenSourceProvider),
    appCheck: ref.watch(appCheckTokenSourceProvider),
  );
  ref.onDispose(client.close);
  return client;
});
