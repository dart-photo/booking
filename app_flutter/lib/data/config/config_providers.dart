import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/config/config_repository.dart';
import 'package:photobooking/data/config/http_config_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';

/// The config comes from the API (the only backend since be#60).
final configRepositoryProvider = Provider<ConfigRepository>((ref) {
  final baseUrl = ref.watch(backendConfigProvider).baseUrl;
  return HttpConfigRepository(
    uriFor: (path) => apiUri(baseUrl, path),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});
