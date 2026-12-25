// lib/data/events/http_event_chat_repository.dart
import 'dart:async';

import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/chat/http_chat_repository.dart';
import 'package:photobooking/data/events/event_chat.dart';
import 'package:photobooking/data/events/event_chat_repository.dart';
import 'package:photobooking/data/events/event_http_support.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/upload_rejected.dart';

/// `EventChatRepository` over the booking-be API (#56). The group's chat id is
/// `event_{eventId}`: messages, pins and the read marker are #58's chat reads
/// (served by an inner [HttpChatRepository], so paging, cursors and image
/// URLs behave as in 1-1 chats); the chat itself, my member row, the member
/// list and every command are the event endpoints. All of it is told on
/// `chat:event_{eventId}`. Failures leave as [ChatException].
class HttpEventChatRepository implements EventChatRepository {
  HttpEventChatRepository({
    required this.api,
    required this.uid,
    required this.uploader,
    this.urls,
    this.channel,
  }) : _messages = HttpChatRepository(
         api: api,
         uid: uid,
         mediaUploader: uploader,
         channel: channel,
       );

  final ApiClient api;
  final String? uid;
  final MediaUploader uploader;

  /// Turns an image message's file id into a URL; the file id itself when null.
  final MediaUrlResolver? urls;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  final HttpChatRepository _messages;

  static String _chatId(String eventId) => 'event_$eventId';
  static String _topic(String eventId) => 'chat:${_chatId(eventId)}';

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

  Stream<T> _watch<T>(String eventId, Future<T> Function() read) => watchQuery(
    topics: [_topic(eventId)],
    channel: channel,
    fetch: () => _guard(read),
  );

  /// Null when the caller may not read (not a member) or there is no chat.
  Future<T?> _orNull<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on ApiException catch (e) {
      if (e.code == 'not_found' || e.code == 'permission_denied') return null;
      rethrow;
    }
  }

  // ---- reads --------------------------------------------------------------

  @override
  Stream<GroupChatThread?> watchChat(String eventId) => _watch(
    eventId,
    () => _orNull(
      () async => groupChatThreadFromJson(await api.get(ApiPaths.eventChat(eventId))),
    ),
  );

  @override
  Stream<GroupMemberState?> watchMe(String eventId) => _watch(
    eventId,
    () async => groupMemberStateFromJson(
      await api.get(ApiPaths.eventChatMe(eventId)),
    ),
  );

  Future<List<GroupMember>> _members(String eventId) =>
      allPages(
        api,
        ApiPaths.eventChatMembers(eventId),
        groupMemberFromJson,
        query: const {'limit': '100'},
      );

  /// Sender name per pinned message id: the member list is read when the
  /// pinned message changes, not on every chat event.
  final Map<String, String> _pinNames = {};

  @override
  Stream<List<GroupMember>> watchMembers(String eventId) =>
      _watch(eventId, () => _members(eventId));

  @override
  Stream<List<ChatMessage>> watchMessages(String eventId, {int limit = 50}) =>
      _messages.watchMessages(_chatId(eventId), limit: limit);

  @override
  Future<List<ChatMessage>> olderMessages(
    String eventId, {
    required DateTime before,
    int limit = 50,
  }) => _messages.olderMessages(_chatId(eventId), before: before, limit: limit);

  /// The newest pin. The wire has the message only: its sender's name comes
  /// from the member list and `pinnedAt` is the message's own time.
  @override
  Stream<PinnedMessage?> watchLatestPin(String eventId) =>
      _watch(eventId, () async {
        final json = await _orNull(
          () async => asObject(
            await api.get(ApiPaths.chatPins(_chatId(eventId))),
          ),
        );
        final pins = listFromJson(json?['items'], chatMessageFromJson);
        if (pins.isEmpty) return null;
        final pin = pins.first;
        var name = _pinNames[pin.id];
        if (name == null) {
          try {
            name = [
              for (final m in await _members(eventId))
                if (m.uid == pin.senderId) m.name,
            ].firstOrNull ?? '';
            _pinNames[pin.id] = name;
          } on Object {
            // The pin is still worth showing without a name (not cached).
            name = '';
          }
        }
        return PinnedMessage(
          messageId: pin.id,
          body: pin.body ?? '',
          senderName: name,
          pinnedAt: pin.createdAt,
        );
      });

  // ---- writes -------------------------------------------------------------

  Future<void> _send(String eventId, Map<String, Object?> body) =>
      _guard(() async {
        await api.post(ApiPaths.eventChatMessages(eventId), body);
      });

  @override
  Future<void> sendText(
    String eventId,
    String text, {
    required String clientId,
  }) => _send(eventId, sendMessageBody('text', clientId, body: text));

  @override
  Future<void> sendImage(
    String eventId,
    PickedImage image, {
    required String clientId,
  }) => _guard(() async {
    final me = uid;
    if (me == null) {
      throw const ChatException(
        ChatErrorCode.permissionDenied,
        'Unauthenticated',
      );
    }
    final done = await uploader
        .upload(
          image,
          storagePath: 'chats/${_chatId(eventId)}/$me/$clientId.jpg',
          purpose: ImagePurpose.chat,
          chatId: _chatId(eventId),
        )
        .lastWhere((e) => e.isDone);
    final fileId = done.media!.fileId;
    if (fileId == null) {
      throw const ChatException(ChatErrorCode.unknown, 'Missing file id');
    }
    await api.post(
      ApiPaths.eventChatMessages(eventId),
      sendMessageBody('image', clientId, fileId: fileId),
    );
  });

  @override
  Future<void> sendLocation(
    String eventId,
    ({double lat, double lng}) point, {
    required String clientId,
  }) => _send(eventId, sendMessageBody('location', clientId, point: point));

  @override
  Future<void> moderate(String eventId, ChatModeration action) =>
      _guard(() async {
        await api.post(
          ApiPaths.eventChatModeration(eventId),
          action.toCallable(),
        );
      });

  @override
  Future<void> announce(
    String eventId,
    String text, {
    required String clientId,
  }) => _guard(() async {
    await api.post(ApiPaths.eventChatAnnouncements(eventId), {
      'clientId': clientId,
      'text': text,
    });
  });

  @override
  Future<void> markRead(String eventId) => _messages.markRead(_chatId(eventId));

  @override
  Future<String> imageUrl(String imagePath) async =>
      urls == null ? imagePath : urls!.downloadUrl(imagePath);
}
