// lib/data/user/http_user_repository.dart
import 'dart:async';

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/user/user_repository.dart';

/// UserRepository over the self-hosted API (users table).
class HttpUserRepository implements UserRepository {
  HttpUserRepository({required this.api, this.channel});
  final ApiClient api;
  final RealtimeChannel? channel;

  Future<UserProfile?> getUser(String uid) async {
    try {
      return profileFromJson(await api.get(ApiPaths.user(uid)));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Stream<UserProfile?> watch(String uid) => watchQuery<UserProfile?>(
    topics: ['user:$uid'],
    fetch: () => getUser(uid),
    channel: channel,
  );

  @override
  Future<UserProfile> ensureProfile(AuthUser user) async {
    final p = profileFromJson(
      await api.put(ApiPaths.me, ensureProfileBody(user)),
    ).copyWith(email: user.email);
    return p;
  }

  @override
  Future<void> setRole(String uid, UserRole role) async {
    await api.put(ApiPaths.userRole(uid), setRoleBody(role));
  }

  /// Safe to race ensureProfile, like the Firestore adapter: creates the
  /// profile when it does not exist yet.
  @override
  Future<void> setDisplayName(String uid, String name) async {
    try {
      await api.patch(ApiPaths.user(uid), updateUserBody(name));
    } on ApiException catch (e) {
      if (e.code != 'not_found') rethrow;
      await api.put(ApiPaths.me, updateUserBody(name));
      await api.patch(ApiPaths.user(uid), updateUserBody(name));
    }
  }

  @override
  Future<String?> setAvatar(
    String uid, {
    required String url,
    required String storagePath,
  }) async {
    throw UnimplementedError(
      'setAvatar is not supported on the phase 2 HTTP adapter',
    );
  }

  void dispose() {}
}
