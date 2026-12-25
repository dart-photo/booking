// lib/data/user/http_user_contact_repository.dart
import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';

/// UserContactRepository over the self-hosted API (user_contacts, owner only).
class HttpUserContactRepository implements UserContactRepository {
  HttpUserContactRepository({required this.api, this.channel});
  final ApiClient api;
  final RealtimeChannel? channel;

  Future<UserContact?> getContact(String uid) async {
    try {
      return userContactFromJson(await api.get(ApiPaths.userContact(uid)));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Stream<UserContact?> watch(String uid) => watchQuery<UserContact?>(
    topics: ['user:$uid:contact'],
    fetch: () => getContact(uid),
    channel: channel,
  );

  /// One PUT: the server keeps or resets `phoneVerified` itself, so there is
  /// no read-before-write like the Firestore adapter needs.
  @override
  Future<void> save(
    String uid, {
    required String phone,
    required bool allowZalo,
    required bool allowWhatsApp,
  }) async {
    await api.put(
      ApiPaths.userContact(uid),
      saveContactBody(
        phone: phone,
        allowZalo: allowZalo,
        allowWhatsApp: allowWhatsApp,
      ),
    );
  }

  void dispose() {}
}
