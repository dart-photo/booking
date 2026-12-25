// lib/data/support/http_support_repository.dart
import 'dart:async';

import 'package:photobooking/data/delivery/delivery_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/support/support_repository.dart';
import 'package:photobooking/data/support/support_thread.dart';

/// `SupportRepository` over the booking-be API (#55). A thread and its
/// messages are live on `support:<threadId>`. A help thread exists only after
/// its first message, so until then the server answers `permission_denied`,
/// which reads as "no thread" here. A refusal leaves as [SupportError] with the
/// server code.
class HttpSupportRepository implements SupportRepository {
  HttpSupportRepository({required this.api, this.channel});

  final ApiClient api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw SupportError(e.code);
    }
  }

  @override
  String helpThreadIdFor(String uid) => 'help_$uid';

  @override
  Stream<SupportThread?> watchThread(String threadId) => watchQuery(
    topics: [DeliveryTopics.support(threadId)],
    channel: channel,
    fetch: () => _guard(() async {
      try {
        return supportThreadFromJson(
          await api.get(ApiPaths.supportThread(threadId)),
        );
      } on ApiException catch (e) {
        if (e.code == 'permission_denied' || e.code == 'not_found') return null;
        rethrow;
      }
    }),
  );

  /// The newest [limit] messages, oldest first (the screen's order); the
  /// server sends them newest first.
  @override
  Stream<List<SupportMessage>> watchMessages(
    String threadId, {
    int limit = 30,
  }) => watchQuery(
    topics: [DeliveryTopics.support(threadId)],
    channel: channel,
    fetch: () => _guard(() async {
      final res = await api.get(
        ApiPaths.supportThreadMessages(threadId),
        query: {'limit': '$limit'},
      );
      if (res is! Map<String, dynamic>) {
        throw const ApiException(200, ApiException.malformed);
      }
      return listReported(
        res['items'],
        supportMessageFromJson,
        list: 'support messages',
      ).reversed.toList();
    }),
  );

  @override
  Future<String> send({
    String? threadId,
    required String text,
    required String clientId,
  }) => _guard(() async {
    final res = await api.post(
      ApiPaths.supportMessages,
      sendSupportBody(threadId: threadId, text: text, clientId: clientId),
    );
    final id = res is Map ? res['threadId'] : null;
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    return id;
  });
}
