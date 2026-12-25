import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/widgets/chat_bubble.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/l10n/app_localizations.dart';

BubbleSendState sendStateOf(MessageSendState s) => switch (s) {
      MessageSendState.sending => BubbleSendState.sending,
      MessageSendState.failed => BubbleSendState.failed,
      MessageSendState.sent => BubbleSendState.sent,
    };

/// The system sentence for a booking [status] (also the S07.02 row preview
/// when the last message is a status message); null for the states that post
/// no message (draft, upcoming, shooting, reviewed).
String? bookingStatusSentence(BookingStatus status, AppLocalizations l) =>
    switch (status) {
      BookingStatus.requested => l.chatSysRequested,
      BookingStatus.accepted => l.chatSysAccepted,
      BookingStatus.declined => l.chatSysDeclined,
      BookingStatus.expired => l.chatSysExpired,
      BookingStatus.cancelled => l.chatSysCancelled,
      BookingStatus.completed => l.chatSysCompleted,
      BookingStatus.draft ||
      BookingStatus.upcoming ||
      // S30: the server posts no system message for the scan.
      BookingStatus.shooting ||
      BookingStatus.shot ||
      BookingStatus.delivered ||
      BookingStatus.revisionRequested ||
      BookingStatus.approved ||
      BookingStatus.reviewed => null,
    };

ChatBubbleContent bubbleContentOf(
  ChatMessage m, {
  String? imageUrl,
  String? localPath,
  required AppLocalizations l,
  required String senderName,
  String? currentUserId,
  Map<String, String> memberNames = const {},
  List<Widget> systemActions = const [],
}) {
  if (m.deletedAt != null) {
    return TextContent(l.chatMessageRemoved);
  }
  return switch (m.type) {
    MessageType.text => TextContent(m.body ?? ''),
    MessageType.image => ImageContent(imageUrl ?? '', localPath: localPath),
    MessageType.location => LocationContent(
        label: l.chatLocationOf(senderName),
        mapUrl: m.point != null
            ? 'https://www.google.com/maps?q=${m.point!.lat},${m.point!.lng}'
            : '',
      ),
    MessageType.system => _systemContentOf(
        m,
        l: l,
        currentUserId: currentUserId,
        memberNames: memberNames,
        systemActions: systemActions,
      ),
  };
}

SystemContent _systemContentOf(
  ChatMessage m, {
  required AppLocalizations l,
  String? currentUserId,
  Map<String, String> memberNames = const {},
  List<Widget> systemActions = const [],
}) {
  final sys = m.system;
  if (sys == null) {
    return SystemContent(m.body ?? '', actions: systemActions);
  }

  if (sys.isGroupEvent) {
    return SystemContent(groupEventText(m, sys, l, currentUserId, memberNames));
  }

  if (sys.kind == 'reschedule_proposal' && sys.proposal != null) {
    final prop = sys.proposal!;
    final answer = sys.answer;
    final text = switch (answer) {
      'accepted' => l.chatRescheduleAccepted,
      'declined' => l.chatRescheduleDeclined,
      'expired' => l.chatRescheduleExpired,
      _ => l.chatRescheduleProposal(prop.day, prop.start, prop.end),
    };
    return SystemContent(
      text,
      actions: answer == null ? systemActions : const [],
    );
  }

  final status = sys.status;
  if (status != null) {
    final known = bookingStatusFromCode(status);
    final text =
        (known == null ? null : bookingStatusSentence(known, l)) ??
        m.body ??
        status;
    return SystemContent(text, actions: systemActions);
  }

  return SystemContent(m.body ?? '', actions: systemActions);
}

/// The centred line for a group chat event (be#137 D7). Wire shape: the
/// sender is the actor; `system.name` is the group title (only on
/// `group_created` and `group_renamed`); `system.userId` is the member
/// affected (`member_*`) and no name is sent, so names come from
/// [memberNames] (userId to display name, former members included).
String groupEventText(
  ChatMessage m,
  SystemPayload sys,
  AppLocalizations l,
  String? currentUserId,
  Map<String, String> memberNames,
) {
  // Studio group: the member list. An event group sends `name` (the joiner)
  // with `userId` and has no list; else a generic word.
  String nameOf(String? id) =>
      (id == null ? null : memberNames[id]) ??
      (sys.kind.startsWith('member_') && (sys.name ?? '').isNotEmpty
          ? sys.name!
          : l.chatGroupMemberFallback);
  final actor = m.senderId != null && m.senderId == currentUserId
      ? l.chatGroupYou
      : memberNames[m.senderId] ?? l.chatGroupMemberFallback;
  final target = sys.userId;
  final mine = target != null && target == currentUserId;
  final title = sys.name ?? '';
  final body = m.body ?? '';
  return switch (sys.kind) {
    'group_created' =>
      title.isEmpty ? body : l.chatGroupSysCreated(actor, title),
    'group_renamed' =>
      title.isEmpty ? body : l.chatGroupSysRenamed(actor, title),
    'member_joined' =>
      mine ? l.chatGroupSysJoinedYou : l.chatGroupSysJoined(nameOf(target)),
    'member_left' => l.chatGroupSysLeft(nameOf(target)),
    'member_removed' =>
      mine ? l.chatGroupSysRemovedYou : l.chatGroupSysRemoved(nameOf(target)),
    'group_closed' => l.chatGroupSysClosed,
    _ => body,
  };
}
