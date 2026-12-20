import 'package:flutter/foundation.dart';
import 'package:photobooking/data/booking/booking_status.dart';

/// `chats.kind`. `collab` (S27 Decision 16) is a studio–collaborator chat:
/// the studio sits in the `customerId` slot, the collaborator in
/// `photographerId`. `group` (be#137) is a studio group chat: the studio owns
/// it, `customerId` is '' and the members come from `ChatRepository.members`.
/// An unknown kind reads as [inquiry].
enum ChatKind { inquiry, booking, collab, group }

/// `ChatMember.role`: the studio owns the group, everyone else is a member.
enum ChatMemberRole { owner, member }

/// `ChatMember.side`: which party the member speaks for.
enum ChatMemberSide { studio, customer }

/// Group chat system line kinds (be#137 D7).
const groupSystemKinds = {
  'group_created',
  'member_joined',
  'member_left',
  'member_removed',
  'group_renamed',
  'group_closed',
};

/// A member of a group chat as the others see them: a public name and avatar,
/// never a phone or e-mail.
@immutable
class ChatMember {
  const ChatMember({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.role,
    required this.side,
    required this.joinedAt,
    this.removedAt,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final ChatMemberRole role;
  final ChatMemberSide side;
  final DateTime joinedAt;

  /// Set for a member who left or was removed (only listed with
  /// `includeFormer`).
  final DateTime? removedAt;

  bool get isFormer => removedAt != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMember &&
          userId == other.userId &&
          displayName == other.displayName &&
          avatarUrl == other.avatarUrl &&
          role == other.role &&
          side == other.side &&
          joinedAt == other.joinedAt &&
          removedAt == other.removedAt;

  @override
  int get hashCode => Object.hash(
    userId,
    displayName,
    avatarUrl,
    role,
    side,
    joinedAt,
    removedAt,
  );
}

enum MessageType { text, image, location, system }

enum MessageSendState { sent, sending, failed }

@immutable
class RescheduleProposal {
  const RescheduleProposal({
    required this.day,
    required this.start,
    required this.end,
    required this.byRole,
  });

  final String day;
  final String start;
  final String end;
  final String byRole;

  factory RescheduleProposal.fromMap(Map<String, dynamic> map) {
    return RescheduleProposal(
      day: map['day'] as String? ?? '',
      start: map['start'] as String? ?? '',
      end: map['end'] as String? ?? '',
      byRole: map['byRole'] as String? ?? 'customer',
    );
  }

  Map<String, dynamic> toMap() => {
    'day': day,
    'start': start,
    'end': end,
    'byRole': byRole,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RescheduleProposal &&
          day == other.day &&
          start == other.start &&
          end == other.end &&
          byRole == other.byRole;

  @override
  int get hashCode => Object.hash(day, start, end, byRole);
}

@immutable
class SystemPayload {
  const SystemPayload({
    required this.kind,
    this.status,
    this.proposal,
    this.answer,
    this.answeredBy,
    this.answeredAt,
    this.name,
    this.userId,
  });

  final String kind;

  /// `member_joined` (event group chat): who joined.
  final String? name;
  final String? userId;

  /// `group_created`, `member_joined`, `member_left`, `member_removed`,
  /// `group_renamed` or `group_closed` (be#137).
  bool get isGroupEvent => groupSystemKinds.contains(kind);
  final String? status;
  final RescheduleProposal? proposal;
  final String? answer;
  final String? answeredBy;
  final DateTime? answeredAt;

  factory SystemPayload.fromMap(Map<String, dynamic> map) {
    DateTime? toDate(dynamic v) {
      if (v is DateTime) return v;
      if (v is String) return DateTime.tryParse(v);
      return null;
    }

    final propMap = map['proposal'];
    return SystemPayload(
      kind: map['kind'] as String? ?? 'booking_status',
      status: map['status'] as String?,
      proposal: propMap is Map<String, dynamic>
          ? RescheduleProposal.fromMap(propMap)
          : null,
      answer: map['answer'] as String?,
      answeredBy: map['answeredBy'] as String?,
      answeredAt: toDate(map['answeredAt']),
      name: map['name'] as String?,
      userId: map['userId'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'kind': kind,
    if (name != null) 'name': name,
    if (userId != null) 'userId': userId,
    if (status != null) 'status': status,
    if (proposal != null) 'proposal': proposal!.toMap(),
    if (answer != null) 'answer': answer,
    if (answeredBy != null) 'answeredBy': answeredBy,
    if (answeredAt != null) 'answeredAt': answeredAt!.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemPayload &&
          kind == other.kind &&
          status == other.status &&
          proposal == other.proposal &&
          answer == other.answer &&
          answeredBy == other.answeredBy &&
          answeredAt == other.answeredAt &&
          name == other.name &&
          userId == other.userId;

  @override
  int get hashCode => Object.hash(
    kind,
    status,
    proposal,
    answer,
    answeredBy,
    answeredAt,
    name,
    userId,
  );
}

@immutable
class ChatThread {
  const ChatThread({
    required this.id,
    required this.kind,
    required this.customerId,
    required this.photographerId,
    this.bookingId,
    this.photographerRepliedAt,
    this.customerMessagesBeforeReply = 0,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.lastSenderId,
    this.readOnlyAt,
    this.rescheduleUsed = false,
    this.blockedAt,
    this.createdAt,
    this.updatedAt,
    this.bookingStatus,
    this.assigneeId,
    this.jobId,
    this.title,
    this.memberCount,
    this.contactLocked,
  });

  final String id;
  final ChatKind kind;

  /// '' for a group chat (it has no customer slot).
  final String customerId;
  final String photographerId;
  final String? bookingId;
  final String? jobId;

  /// Group chats: the name given by the owner.
  final String? title;

  /// Group chats: current members.
  final int? memberCount;

  /// Read with `getChat`: contact is still locked, so a phone number, e-mail
  /// or link is refused (`contact_leak`). Group chats: a customer in the group
  /// has not paid (be#137). `inquiry` / `booking` chats: the pair has no
  /// booking or paid Chụp ngay request that unlocks contact (be#18). Null for
  /// `collab` chats and always null in lists.
  final bool? contactLocked;
  final DateTime? photographerRepliedAt;
  final int customerMessagesBeforeReply;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final String? lastSenderId;
  final DateTime? readOnlyAt;
  final bool rescheduleUsed;

  /// Time when one of the participants blocked the other, making the chat
  /// permanently read-only and disabling the composer.
  final DateTime? blockedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// `BookingStatus` code of [bookingId], mirrored by the server on every
  /// status change; null for inquiries and chats written before it existed.
  final String? bookingStatus;

  /// Studio booking chat: the member who shoots, a third member speaking for
  /// the studio side (#136 Decision 16); null otherwise.
  final String? assigneeId;

  /// The other party [uid] talks to: the customer for the studio side
  /// (studio or assignee), the studio or photographer for the customer.
  String counterpartIdOf(String uid) =>
      uid == customerId ? photographerId : customerId;

  /// Whether [uid] speaks for the provider (the photographer or studio, or
  /// the studio's assignee), as the server's `roleInChat`.
  bool isProviderSide(String uid) =>
      uid.isNotEmpty && (uid == photographerId || uid == assigneeId);

  ChatThread copyWith({
    String? id,
    ChatKind? kind,
    String? customerId,
    String? photographerId,
    String? bookingId,
    DateTime? photographerRepliedAt,
    int? customerMessagesBeforeReply,
    DateTime? lastMessageAt,
    String? lastMessagePreview,
    String? lastSenderId,
    DateTime? readOnlyAt,
    bool? rescheduleUsed,
    DateTime? blockedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? bookingStatus,
    String? assigneeId,
    String? jobId,
    String? title,
    int? memberCount,
    bool? contactLocked,
  }) {
    return ChatThread(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      customerId: customerId ?? this.customerId,
      photographerId: photographerId ?? this.photographerId,
      bookingId: bookingId ?? this.bookingId,
      jobId: jobId ?? this.jobId,
      photographerRepliedAt:
          photographerRepliedAt ?? this.photographerRepliedAt,
      customerMessagesBeforeReply:
          customerMessagesBeforeReply ?? this.customerMessagesBeforeReply,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      readOnlyAt: readOnlyAt ?? this.readOnlyAt,
      rescheduleUsed: rescheduleUsed ?? this.rescheduleUsed,
      blockedAt: blockedAt ?? this.blockedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      assigneeId: assigneeId ?? this.assigneeId,
      title: title ?? this.title,
      memberCount: memberCount ?? this.memberCount,
      contactLocked: contactLocked ?? this.contactLocked,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatThread &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          kind == other.kind &&
          customerId == other.customerId &&
          photographerId == other.photographerId &&
          bookingId == other.bookingId &&
          photographerRepliedAt == other.photographerRepliedAt &&
          customerMessagesBeforeReply == other.customerMessagesBeforeReply &&
          lastMessageAt == other.lastMessageAt &&
          lastMessagePreview == other.lastMessagePreview &&
          lastSenderId == other.lastSenderId &&
          readOnlyAt == other.readOnlyAt &&
          rescheduleUsed == other.rescheduleUsed &&
          blockedAt == other.blockedAt &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          bookingStatus == other.bookingStatus &&
          assigneeId == other.assigneeId &&
          jobId == other.jobId &&
          title == other.title &&
          memberCount == other.memberCount &&
          contactLocked == other.contactLocked;

  @override
  int get hashCode => Object.hashAll([
    id,
    kind,
    customerId,
    photographerId,
    bookingId,
    photographerRepliedAt,
    customerMessagesBeforeReply,
    lastMessageAt,
    lastMessagePreview,
    lastSenderId,
    readOnlyAt,
    rescheduleUsed,
    blockedAt,
    createdAt,
    updatedAt,
    bookingStatus,
    assigneeId,
    jobId,
    title,
    memberCount,
    contactLocked,
  ]);
}

/// Days of silence after which an inquiry is closed (domain
/// `INQUIRY_CLOSE_DAYS`). Closed is derived, never stored: any message reopens it.
const inquiryCloseDays = 14;

extension ChatThreadRules on ChatThread {
  /// Same rule as the domain's `isInquiryClosed`: an inquiry is closed when
  /// [now] is at or past `(lastMessageAt ?? createdAt) + inquiryCloseDays`;
  /// a booking chat never is.
  bool isClosedInquiryAt(DateTime now) {
    if (kind != ChatKind.inquiry) return false;
    final since = lastMessageAt ?? createdAt;
    if (since == null) return false;
    return !now.isBefore(since.add(const Duration(days: inquiryCloseDays)));
  }

  /// [bookingStatus] parsed; null when absent or unknown.
  BookingStatus? get bookingStatusValue => bookingStatusFromCode(bookingStatus);
}

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    this.senderId,
    required this.type,
    this.body,
    this.imagePath,
    this.imageUrl,
    this.point,
    this.system,
    required this.createdAt,
    this.sendState = MessageSendState.sent,
    this.senderName,
    this.deletedAt,
  });

  final String id;
  final String? senderId;

  /// The sender's display name, stored on group chat messages (never a phone).
  final String? senderName;

  /// A moderator deleted the message: it stays as a tombstone.
  final DateTime? deletedAt;
  final MessageType type;
  final String? body;
  final String? imagePath;

  /// Ready-to-show URL of the photo when the server sent one (HTTP messages:
  /// `image.url`, with [imagePath] holding the file id); null for Firestore
  /// messages, whose [imagePath] is resolved through `chatImageUrlProvider`.
  final String? imageUrl;
  final ({double lat, double lng})? point;
  final SystemPayload? system;
  final DateTime createdAt;
  final MessageSendState sendState;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessage &&
          id == other.id &&
          senderId == other.senderId &&
          type == other.type &&
          body == other.body &&
          imagePath == other.imagePath &&
          imageUrl == other.imageUrl &&
          point == other.point &&
          system == other.system &&
          createdAt == other.createdAt &&
          sendState == other.sendState &&
          senderName == other.senderName &&
          deletedAt == other.deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    senderId,
    type,
    body,
    imagePath,
    imageUrl,
    point,
    system,
    createdAt,
    sendState,
    senderName,
    deletedAt,
  );
}

@immutable
class ChatListItem {
  const ChatListItem({required this.thread, required this.unreadCount});

  final ChatThread thread;
  final int unreadCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatListItem &&
          thread == other.thread &&
          unreadCount == other.unreadCount;

  @override
  int get hashCode => Object.hash(thread, unreadCount);
}
