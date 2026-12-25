import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/safety/http_safety_repository.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/safety/safety_repository.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>((ref) {
  final repo = HttpSafetyRepository(
    api: ref.watch(apiClientProvider),
    currentUid: () => ref.watch(authStateProvider).value?.uid ?? '',
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final blockIndexProvider = StreamProvider<BlockIndex>((ref) {
  final repo = ref.watch(safetyRepositoryProvider);
  return repo.watchIndex();
});

final hiddenUsersProvider = Provider<Set<String>>((ref) {
  final index = ref.watch(blockIndexProvider).value;
  return index?.hidden ?? const {};
});
