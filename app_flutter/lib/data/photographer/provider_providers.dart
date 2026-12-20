import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/photographer/http_provider_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';

final providerRepositoryProvider = Provider<ProviderRepository>((ref) {
  final repo = HttpProviderRepository(api: ref.watch(apiClientProvider));
  ref.onDispose(repo.dispose);
  return repo;
});
