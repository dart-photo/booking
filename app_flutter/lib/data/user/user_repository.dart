import 'dart:async';

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';

abstract class UserRepository {
  Stream<UserProfile?> watch(String uid);

  /// Creates users/{uid} with role null when missing; never overwrites.
  Future<UserProfile> ensureProfile(AuthUser user);

  /// Sets the role. The first switch to photographer creates
  /// photographers/{uid}; later switches keep that doc (and its onboarding
  /// progress) untouched, so people can move between modes freely.
  Future<void> setRole(String uid, UserRole role);

  /// Creates or updates users/{uid}.displayName; safe to race ensureProfile.
  Future<void> setDisplayName(String uid, String name);

  /// Points users/{uid} at a newly uploaded avatar ([url] for display,
  /// [storagePath] so it can be deleted later). Returns the previous
  /// storage path, or null when the old photo was not uploaded by the app.
  Future<String?> setAvatar(
    String uid, {
    required String url,
    required String storagePath,
  });
}

class FakeUserRepository implements UserRepository {
  FakeUserRepository({this.failEnsure = false, this.failSetRole = false});
  final bool failEnsure;
  final bool failSetRole;
  final _profiles = <String, UserProfile>{};
  final photographerDocs = <String>{};
  final avatarPaths = <String, String>{};
  bool failSetAvatar = false;
  final _controllers = <String, StreamController<UserProfile?>>{};

  StreamController<UserProfile?> _c(String uid) => _controllers.putIfAbsent(
    uid,
    () => StreamController<UserProfile?>.broadcast(),
  );

  @override
  Stream<UserProfile?> watch(String uid) async* {
    yield _profiles[uid];
    yield* _c(uid).stream;
  }

  @override
  Future<UserProfile> ensureProfile(AuthUser user) async {
    if (failEnsure) throw StateError('unavailable');
    final existing = _profiles[user.uid];
    if (existing != null) return existing;
    final p = UserProfile(
      uid: user.uid,
      displayName: user.displayName ?? 'Người dùng',
      email: user.email,
      avatarUrl: user.photoUrl,
    );
    _profiles[user.uid] = p;
    _c(user.uid).add(p);
    return p;
  }

  @override
  Future<void> setRole(String uid, UserRole role) async {
    if (failSetRole) throw StateError('unavailable');
    final p = _profiles[uid]!.copyWith(role: role);
    _profiles[uid] = p;
    if (role == UserRole.photographer) photographerDocs.add(uid);
    _c(uid).add(p);
  }

  @override
  Future<void> setDisplayName(String uid, String name) async {
    final p = (_profiles[uid] ?? UserProfile(uid: uid, displayName: name))
        .copyWith(displayName: name);
    _profiles[uid] = p;
    _c(uid).add(p);
  }

  @override
  Future<String?> setAvatar(
    String uid, {
    required String url,
    required String storagePath,
  }) async {
    if (failSetAvatar) throw StateError('unavailable');
    final old = avatarPaths[uid];
    avatarPaths[uid] = storagePath;
    final p =
        (_profiles[uid] ?? UserProfile(uid: uid, displayName: 'Người dùng'))
            .copyWith(avatarUrl: url);
    _profiles[uid] = p;
    _c(uid).add(p);
    return old;
  }

  /// Simulates an admin deleting users/{uid} while the app is open.
  void deleteProfile(String uid) {
    _profiles.remove(uid);
    _c(uid).add(null);
  }
}
