import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/account/http_account_repository.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final repo = HttpAccountRepository(
    api: ref.watch(apiClientProvider),
    currentUid: () => ref.watch(authStateProvider).value?.uid ?? '',
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final accountLockProvider = StreamProvider<AccountLock?>((ref) async* {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) {
    yield null;
    return;
  }
  yield* ref.watch(accountRepositoryProvider).watchLock(user.uid);
});

final dataExportProvider = StreamProvider<DataExport?>((ref) async* {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) {
    yield null;
    return;
  }
  yield* ref.watch(accountRepositoryProvider).watchExport(user.uid);
});
