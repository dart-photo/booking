// lib/data/chat/http_chat_repository.dart
import 'dart:async';

import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/upload_rejected.dart';
import 'package:photobooking/data/media/media_uploader.dart';

/// `ChatRepository` over the booking-be API (#58): a chat lives on
/// `chat:<chatId>`, the caller's list on `user:<uid>:chats`; an event says
/// "something changed" and the first page is fetched again. Failures leave as
/// [ChatException] with the code the Firestore adapter gives the same case.
///
/// `sendImagePath`'s `storagePath` is the `fileId` returned by
/// [uploadChatImage] (the HTTP uploader's file id), not a storage path.
class HttpChatRepository implements ChatRepository {
  HttpChatRepository({
    required this.api,
    required this.uid,
    required this.mediaUploader,
    this.channel,
  });

  final ApiClient api;
  final String? uid;
  final MediaUploader mediaUploader;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  /// Per chat: the createdAt of the oldest message of each page fetched so
  /// far, with the server cursor of the page behind it (null: no more). The
  /// app only knows a message by its time, the server only takes its own
  /// opaque cursors back.
  final Map<String, Map<DateTime, String?>> _older = {};

  /// The first signed URL seen per file id. The server signs a new URL on
  /// every read (an hour long) and every message refetches the page, so
  /// without this each photo bubble would reload on every new message.
  final Map<String, ({String url, DateTime at})> _imageUrls = {};
  static const _imageUrlReuse = Duration(minutes: 50);

  ChatMessage _stableImage(ChatMessage m) {
    final fileId = m.imagePath;
    final url = m.imageUrl;
    if (fileId == null || url == null) return m;
    final now = DateTime.now();
    final kept = _imageUrls[fileId];
    if (kept != null && now.difference(kept.at) < _imageUrlReuse) {
      if (kept.url == url) return m;
      return ChatMessage(
        id: m.id,
        senderId: m.senderId,
        type: m.type,
        body: m.body,
        imagePath: m.imagePath,
        imageUrl: kept.url,
        point: m.point,
        system: m.system,
        createdAt: m.createdAt,
        sendState: m.sendState,
        senderName: m.senderName,
        deletedAt: m.deletedAt,
      );
    }
    _imageUrls[fileId] = (url: url, at: now);
    return m;
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw ChatException(chatErrorCodeOf(e.code), e.toString());
    } on ChatException {
      rethrow;
    } on UploadRejected catch (e) {
      throw ChatException(
        e.kind == UploadRejection.suspended
            ? ChatErrorCode.uploadSuspended
            : ChatErrorCode.imageContact,
        e.toString(),
        e.until,
      );
    } on TimeoutException catch (e) {
      throw ChatException(ChatErrorCode.network, e.toString());
    } on Object catch (e) {
      throw ChatException(ChatErrorCode.unknown, e.toString());
    }
  }

  Future<Map<String, dynamic>> _object(Future<Object?> call) async {
    final json = await call;
    if (json is Map<String, dynamic>) return json;
    throw const ApiException(200, ApiException.malformed);
  }

  /// One page, newest first as the server sends it; remembers the cursor.
  Future<List<ChatMessage>> _page(
    String chatId,
    int limit, {
    String? after,
  }) async {
    final page = await _object(
      api.get(
        ApiPaths.chatMessages(chatId),
        query: {'limit': '$limit', 'after': ?after},
      ),
    );
    final items = [
      for (final m in listFromJson(page['items'], chatMessageFromJson))
        _stableImage(m),
    ];
    if (items.isNotEmpty) {
      final next = page['next'];
      (_older[chatId] ??= {})[items.last.createdAt] = next is String
          ? next
          : null;
    }
    return items;
  }

  @override
  Stream<ChatThread?> watchThread(String chatId) => watchQuery(
    topics: ['chat:$chatId'],
    channel: channel,
    fetch: () => _guard(() async {
      try {
        return chatThreadFromJson(await api.get(ApiPaths.chat(chatId)));
      } on ApiException catch (e) {
        if (e.code == 'not_found' || e.code == 'permission_denied') {
          return null;
        }
        rethrow;
      }
    }),
  );

  @override
  Stream<List<ChatMessage>> watchMessages(String chatId, {int limit = 50}) =>
      watchQuery(
        topics: ['chat:$chatId'],
        channel: channel,
        fetch: () => _guard(() async {
          final newestFirst = await _page(chatId, limit);
          return newestFirst.reversed.toList();
        }),
      );

  @override
  Future<List<ChatMessage>> olderMessages(
    String chatId, {
    required DateTime before,
    int limit = 50,
  }) => _guard(() async {
    final known = _older[chatId];
    if (known == null) return const <ChatMessage>[];
    // The page that starts just below [before] (or the nearest one above it;
    // rows at or after [before] are dropped below).
    DateTime? key;
    for (final k in known.keys) {
      if (!k.isBefore(before) && (key == null || k.isBefore(key))) key = k;
    }
    final cursor = key == null ? null : known[key];
    if (cursor == null) return const <ChatMessage>[];
    final items = await _page(chatId, limit, after: cursor);
    return [
      for (final m in items.reversed)
        if (m.createdAt.isBefore(before)) m,
    ];
  });

  @override
  Stream<List<ChatListItem>> watchMyChats({int limit = 50}) {
    final uid = this.uid;
    if (uid == null) return Stream.value(const []);
    return watchQuery(
      topics: ['user:$uid:chats'],
      channel: channel,
      fetch: () => _guard(() async {
        final page = await _object(
          api.get(
            ApiPaths.chats,
            query: {'limit': '$limit', 'includeGroups': 'true'},
          ),
        );
        return listFromJson(page['items'], chatListItemFromJson);
      }),
    );
  }

  @override
  Future<String> openInquiry(String photographerId) => _guard(() async {
    final res = await _object(
      api.post(ApiPaths.chatInquiries, {'photographerId': photographerId}),
    );
    final chatId = res['chatId'];
    if (chatId is! String) {
      throw const ChatException(
        ChatErrorCode.unknown,
        'Missing chatId in response',
      );
    }
    return chatId;
  });

  Future<void> _send(String chatId, Map<String, Object?> body) =>
      _guard(() async {
        await api.post(ApiPaths.chatMessages(chatId), body);
      });

  @override
  Future<void> sendText(
    String chatId,
    String text, {
    required String clientId,
  }) => _send(chatId, sendMessageBody('text', clientId, body: text));

  @override
  Future<String> uploadChatImage(
    String chatId,
    PickedImage image, {
    required String clientId,
  }) => _guard(() async {
    final uid = this.uid;
    if (uid == null) {
      throw const ChatException(
        ChatErrorCode.permissionDenied,
        'Unauthenticated',
      );
    }
    final done = await mediaUploader
        .upload(
          image,
          storagePath: 'chats/$chatId/$uid/$clientId.jpg',
          purpose: ImagePurpose.chat,
          chatId: chatId,
        )
        .lastWhere((event) => event.isDone);
    final media = done.media!;
    return media.fileId ?? media.storagePath;
  });

  @override
  Future<void> sendImagePath(
    String chatId,
    String storagePath, {
    required String clientId,
  }) => _send(chatId, sendMessageBody('image', clientId, fileId: storagePath));

  @override
  Future<void> sendLocation(
    String chatId,
    ({double lat, double lng}) point, {
    required String clientId,
  }) => _send(chatId, sendMessageBody('location', clientId, point: point));

  @override
  Future<void> markRead(String chatId) async {
    if (uid == null) return;
    try {
      await api.put(ApiPaths.chatRead(chatId), const {});
    } catch (_) {}
  }

  /// `proposeReschedule` (be#54): the proposal is a system message of the
  /// booking's chat, named by [clientId] (a retry sends the same one).
  @override
  Future<void> proposeReschedule(
    String bookingId, {
    required String day,
    required String start,
    required String clientId,
  }) => _guard(() async {
    await api.post(ApiPaths.bookingRescheduleProposals(bookingId), {
      'day': day,
      'start': start,
      'clientId': clientId,
    });
  });

  /// `answerReschedule` (be#54): accepting moves the booking and its day.
  @override
  Future<void> answerReschedule(
    String chatId,
    String messageId, {
    required bool accept,
  }) => _guard(() async {
    await api.post(ApiPaths.chatMessageAnswer(chatId, messageId), {
      'accept': accept,
    });
  });

  @override
  Future<List<ChatMember>> members(
    String chatId, {
    bool includeFormer = true,
  }) => _guard(() async {
    final page = await _object(
      api.get(
        ApiPaths.chatMembers(chatId),
        query: {'includeFormer': '$includeFormer'},
      ),
    );
    return listFromJson(page['items'], chatMemberFromJson);
  });

  @override
  Future<void> leaveGroup(String chatId) => _guard(() async {
    await api.post(ApiPaths.chatLeave(chatId), const {});
  });
}
