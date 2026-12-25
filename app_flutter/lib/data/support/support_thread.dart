import 'package:flutter/foundation.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/http/wire.dart';

enum SupportThreadKind { help, dispute }

enum SupportSenderRole { customer, provider, user, staff, system }

@immutable
class SupportThread {
  const SupportThread({
    required this.id,
    required this.kind,
    this.ownerId,
    this.disputeId,
    required this.participants,
    required this.status,
    required this.awaitingStaff,
    this.lastMessageAt,
    this.lastMessagePreview,
    this.lastSenderRole,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final SupportThreadKind kind;
  final String? ownerId;
  final String? disputeId;
  final List<String> participants;
  final String status; // 'open' | 'closed'
  final bool awaitingStaff;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final SupportSenderRole? lastSenderRole;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// The wire form (`SupportThreadView`); a missing required field is
  /// `ApiException.malformed`. The view has no participants or `ownerId`.
  factory SupportThread.fromJson(Map<String, dynamic> json) =>
      supportThreadFromJson(json);
}

@immutable
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.threadId,
    this.senderId,
    required this.senderRole,
    required this.senderName,
    required this.body,
    required this.createdAt,
    this.sendState = MessageSendState.sent,
  });

  final String id;
  final String threadId;
  final String? senderId;
  final SupportSenderRole senderRole;
  final String senderName;
  final String body;
  final DateTime createdAt;
  final MessageSendState sendState;

  SupportMessage copyWith({
    String? id,
    String? threadId,
    String? senderId,
    SupportSenderRole? senderRole,
    String? senderName,
    String? body,
    DateTime? createdAt,
    MessageSendState? sendState,
  }) {
    return SupportMessage(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      senderId: senderId ?? this.senderId,
      senderRole: senderRole ?? this.senderRole,
      senderName: senderName ?? this.senderName,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      sendState: sendState ?? this.sendState,
    );
  }

  /// The wire form (`SupportMessageView`).
  factory SupportMessage.fromJson(Map<String, dynamic> json) =>
      supportMessageFromJson(json);
}
