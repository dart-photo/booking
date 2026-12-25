import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/user/http_user_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/user/user_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(),
);
final userRepositoryProvider = Provider<UserRepository>((ref) {
  // The channel is passed, not left to `RealtimeChannelHolder`: the profile is
  // the first thing the app watches, before any provider has made the channel.
  final repo = HttpUserRepository(
    api: ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Profile of the signed-in user; ensures users/{uid} exists on first sign-in.
final currentProfileProvider = StreamProvider<UserProfile?>((ref) async* {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) {
    yield null;
    return;
  }
  final repo = ref.watch(userRepositoryProvider);
  await repo.ensureProfile(user);
  // If the doc disappears (deleted by an admin), recreate it without a role
  // so the router sends the user back to onboarding.
  yield* repo
      .watch(user.uid)
      .asyncMap((p) async => p ?? await repo.ensureProfile(user));
});

/// The signed-in user's staff role (ID-token claim); null for everyone else.
/// Read again whenever the signed-in user changes.
final staffRoleProvider = FutureProvider<StaffRole?>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) {
    return null;
  }
  return ref.watch(authRepositoryProvider).staffRole();
});
