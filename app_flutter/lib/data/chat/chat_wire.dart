// lib/data/chat/chat_wire.dart
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/http/api_client.dart';

/// JSON of the booking-be chat contract (#58) to and from the app models.
/// Times are ISO-8601 UTC; the models carry no Firestore type.

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String? _str(Object? v) => v is String ? v : null;

String? _nonEmpty(Object? v) => v is String && v.isNotEmpty ? v : null;

DateTime? _time(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// A `Chat` of the contract. `startedBy` has no field in the model.
ChatThread chatThreadFromJson(Object? json) {
  final m = _map(json);
  final id = _nonEmpty(m['id']);
  final isGroup = m['kind'] == 'group';
  // A group has no customer slot (null on the wire); keep the model's id
  // non-null with ''.
  final customerId = isGroup
      ? (_str(m['customerId']) ?? '')
      : _str(m['customerId']);
  final photographerId = _str(m['photographerId']);
  if (id == null || customerId == null || photographerId == null) {
    _malformed();
  }
  return ChatThread(
    id: id,
    kind: switch (m['kind']) {
      'booking' => ChatKind.booking,
      'collab' => ChatKind.collab,
      'group' => ChatKind.group,
      _ => ChatKind.inquiry,
    },
    customerId: customerId,
    photographerId: photographerId,
    bookingId: _str(m['bookingId']),
    photographerRepliedAt: _time(m['photographerRepliedAt']),
    customerMessagesBeforeReply:
        (m['customerMessagesBeforeReply'] as num?)?.toInt() ?? 0,
    lastMessageAt: _time(m['lastMessageAt']),
    lastMessagePreview: _str(m['lastMessagePreview']),
    lastSenderId: _str(m['lastSenderId']),
    readOnlyAt: _time(m['readOnlyAt']),
    rescheduleUsed: m['rescheduleUsed'] == true,
    blockedAt: _time(m['blockedAt']),
    createdAt: _time(m['createdAt']),
    updatedAt: _time(m['updatedAt']),
    bookingStatus: _str(m['bookingStatus']),
    assigneeId: _nonEmpty(m['assigneeId']),
    jobId: _str(m['jobId']),
    title: _nonEmpty(m['title']),
    memberCount: (m['memberCount'] as num?)?.toInt(),
    contactLocked: m['contactLocked'] is bool
        ? m['contactLocked'] as bool
        : null,
  );
}

/// A `ChatMember` of the contract.
ChatMember chatMemberFromJson(Object? json) {
  final m = _map(json);
  final userId = _nonEmpty(m['userId']);
  final displayName = _str(m['displayName']);
  final joinedAt = _time(m['joinedAt']);
  final role = switch (m['role']) {
    'owner' => ChatMemberRole.owner,
    'member' => ChatMemberRole.member,
    _ => null,
  };
  final side = switch (m['side']) {
    'studio' => ChatMemberSide.studio,
    'customer' => ChatMemberSide.customer,
    _ => null,
  };
  if (userId == null ||
      displayName == null ||
      joinedAt == null ||
      role == null ||
      side == null) {
    _malformed();
  }
  return ChatMember(
    userId: userId,
    displayName: displayName,
    avatarUrl: _nonEmpty(m['avatarUrl']),
    role: role,
    side: side,
    joinedAt: joinedAt,
    removedAt: _time(m['removedAt']),
  );
}

/// A `ChatMessage` of the contract: `image.fileId` goes to
/// [ChatMessage.imagePath] and `image.url` to [ChatMessage.imageUrl].
ChatMessage chatMessageFromJson(Object? json) {
  final m = _map(json);
  final id = _nonEmpty(m['id']);
  final createdAt = _time(m['createdAt']);
  if (id == null || createdAt == null) _malformed();
  final type = switch (m['type']) {
    'image' => MessageType.image,
    'location' => MessageType.location,
    'system' => MessageType.system,
    _ => MessageType.text,
  };
  final image = m['image'];
  final point = m['point'];
  final system = m['system'];
  final lat = point is Map ? (point['lat'] as num?)?.toDouble() : null;
  final lng = point is Map ? (point['lng'] as num?)?.toDouble() : null;
  return ChatMessage(
    id: id,
    senderId: _str(m['senderId']),
    type: type,
    body: _str(m['body']),
    imagePath: image is Map ? _str(image['fileId']) : null,
    imageUrl: image is Map ? _nonEmpty(image['url']) : null,
    point: lat != null && lng != null ? (lat: lat, lng: lng) : null,
    system: system is Map<String, dynamic>
        ? SystemPayload.fromMap(system)
        : null,
    createdAt: createdAt,
  );
}

ChatListItem chatListItemFromJson(Object? json) {
  final m = _map(json);
  return ChatListItem(
    thread: chatThreadFromJson(m['chat']),
    unreadCount: (m['unreadCount'] as num?)?.toInt() ?? 0,
  );
}

/// Rows that cannot be read are left out instead of failing the page.
List<T> listFromJson<T>(Object? items, T Function(Object?) parse) => [
  if (items is List)
    for (final i in items)
      ?(() {
        try {
          return parse(i);
        } on ApiException {
          return null;
        }
      })(),
];

/// Body of `POST /v1/chats/{chatId}/messages`.
Map<String, Object?> sendMessageBody(
  String type,
  String clientId, {
  String? body,
  String? fileId,
  ({double lat, double lng})? point,
}) => {
  'clientId': clientId,
  'type': type,
  'body': ?body,
  'fileId': ?fileId,
  if (point != null) 'point': {'lat': point.lat, 'lng': point.lng},
};

/// The same mapping as `FirestoreChatRepository.mapFunctionsError`, over the
/// API's stable error codes.
ChatErrorCode chatErrorCodeOf(String code) => switch (code) {
  'limit_exceeded' => ChatErrorCode.limitExceeded,
  'not_eligible' => ChatErrorCode.notEligible,
  'permission_denied' || 'unauthenticated' => ChatErrorCode.permissionDenied,
  'not_found' => ChatErrorCode.notFound,
  'conflict' => ChatErrorCode.conflict,
  'day_taken' => ChatErrorCode.dayTaken,
  'invalid_argument' => ChatErrorCode.invalidArgument,
  'blocked' => ChatErrorCode.blocked,
  'contact_leak' => ChatErrorCode.contactLeak,
  ApiException.network => ChatErrorCode.network,
  _ => ChatErrorCode.unknown,
};
