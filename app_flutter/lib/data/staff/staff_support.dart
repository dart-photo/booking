// lib/data/staff/staff_support.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/support/support_thread.dart'
    show SupportSenderRole, SupportThreadKind;

/// The tabs of S23.06; the name is the wire value of `filter`.
enum StaffInboxFilter { awaiting, mine, closed }

/// Most messages one answer of a thread carries.
const staffThreadPageSize = 50;

/// Limits of a reply and of a note, in characters as the reader sees them.
const staffMessageMax = 1000;

T _enumOf<T extends Enum>(List<T> values, String name) =>
    values.asNameMap()[name] ??
    (throw const ApiException(200, ApiException.malformed));

@immutable
class StaffSupportCounts {
  const StaffSupportCounts({
    required this.awaiting,
    required this.overdue,
    required this.mine,
  });

  factory StaffSupportCounts.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffSupportCounts(
      awaiting: j.integer('awaiting'),
      overdue: j.integer('overdue'),
      mine: j.integer('mine'),
    );
  }

  final int awaiting;
  final int overdue;
  final int mine;
}

/// One conversation of the inbox, as staff see it.
@immutable
class StaffThread {
  const StaffThread({
    required this.id,
    required this.kind,
    required this.open,
    required this.awaitingStaff,
    this.ownerName,
    this.disputeId,
    this.assigneeId,
    this.preview,
    this.lastSenderRole,
    this.lastMessageAt,
    required this.createdAt,
  });

  factory StaffThread.fromJson(Object? json) {
    final j = StaffJson(json);
    final lastRole = j.optStr('lastSenderRole');
    return StaffThread(
      id: j.str('id'),
      kind: _enumOf(SupportThreadKind.values, j.str('kind')),
      open: j.str('status') == 'open',
      awaitingStaff: j.boolean('awaitingStaff'),
      ownerName: j.optStr('ownerName'),
      disputeId: j.optStr('disputeId'),
      assigneeId: j.optStr('assigneeId'),
      preview: j.optStr('preview'),
      // The contract leaves this one a free string.
      lastSenderRole: SupportSenderRole.values.asNameMap()[lastRole],
      lastMessageAt: j.optTime('lastMessageAt'),
      createdAt: j.time('createdAt'),
    );
  }

  final String id;
  final SupportThreadKind kind;
  final bool open;
  final bool awaitingStaff;
  final String? ownerName;
  final String? disputeId;

  /// The staff member who handles it; never shown to the customer.
  final String? assigneeId;
  final String? preview;
  final SupportSenderRole? lastSenderRole;

  /// UTC, like [createdAt].
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  bool get isDispute => kind == SupportThreadKind.dispute;

  /// [assigneeId] is always replaced, null releases.
  StaffThread _with({
    bool? open,
    bool? awaitingStaff,
    required String? assigneeId,
  }) => StaffThread(
    id: id,
    kind: kind,
    open: open ?? this.open,
    awaitingStaff: awaitingStaff ?? this.awaitingStaff,
    ownerName: ownerName,
    disputeId: disputeId,
    assigneeId: assigneeId,
    preview: preview,
    lastSenderRole: lastSenderRole,
    lastMessageAt: lastMessageAt,
    createdAt: createdAt,
  );
}

@immutable
class StaffThreadPage {
  const StaffThreadPage({required this.items, this.next});

  final List<StaffThread> items;

  /// The `after` of the next page; null on the last one.
  final String? next;
}

@immutable
class StaffMessage {
  const StaffMessage({
    required this.id,
    required this.senderRole,
    required this.senderName,
    required this.body,
    required this.createdAt,
  });

  factory StaffMessage.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffMessage(
      id: j.str('id'),
      senderRole: _enumOf(SupportSenderRole.values, j.str('senderRole')),
      senderName: j.str('senderName'),
      body: j.str('body'),
      createdAt: j.time('createdAt'),
    );
  }

  final String id;
  final SupportSenderRole senderRole;

  /// "Hỗ trợ" for every staff member.
  final String senderName;
  final String body;

  /// UTC.
  final DateTime createdAt;
}

/// Written by staff for staff. A type of its own, so that it cannot end up
/// among the messages.
@immutable
class StaffNote {
  const StaffNote({
    required this.id,
    this.authorName,
    required this.body,
    required this.createdAt,
  });

  factory StaffNote.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffNote(
      id: j.str('id'),
      authorName: j.optStr('authorName'),
      body: j.str('body'),
      createdAt: j.time('createdAt'),
    );
  }

  final String id;
  final String? authorName;
  final String body;

  /// UTC.
  final DateTime createdAt;
}

/// One conversation with its messages (oldest first), holder and notes.
@immutable
class StaffThreadDetail {
  const StaffThreadDetail({
    required this.thread,
    this.assigneeName,
    this.messages = const [],
    this.notes = const [],
    this.cut = false,
  });

  factory StaffThreadDetail.fromJson(Object? json) {
    final j = StaffJson(json);
    final thread = StaffThread.fromJson(json);
    final messages = j.list('messages', StaffMessage.fromJson);
    return StaffThreadDetail(
      thread: thread,
      assigneeName: thread.assigneeId == null
          ? null
          : j.object('assignee').optStr('displayName'),
      messages: messages,
      notes: j.list('notes', StaffNote.fromJson),
      cut: messages.length >= staffThreadPageSize,
    );
  }

  final StaffThread thread;
  final String? assigneeName;
  final List<StaffMessage> messages;
  final List<StaffNote> notes;

  /// Older messages may exist; the API has no way back to them.
  final bool cut;

  /// [newer], an answer to `since`, after what is already here. What both
  /// have counts once.
  StaffThreadDetail followedBy(StaffThreadDetail newer) {
    final messageIds = {for (final m in messages) m.id};
    final noteIds = {for (final n in newer.notes) n.id};
    return StaffThreadDetail(
      thread: newer.thread,
      assigneeName: newer.assigneeName,
      messages: [
        ...messages,
        for (final m in newer.messages)
          if (messageIds.add(m.id)) m,
      ],
      notes: [
        for (final n in notes)
          if (!noteIds.contains(n.id)) n,
        ...newer.notes,
      ]..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      cut: cut,
    );
  }

  StaffThreadDetail heldBy(String? uid, String? name) => _copy(
    thread: thread._with(assigneeId: uid),
    assigneeName: name,
  );

  StaffThreadDetail nowOpen(bool open) => _copy(
    thread: thread._with(
      open: open,
      awaitingStaff: false,
      assigneeId: thread.assigneeId,
    ),
    assigneeName: assigneeName,
  );

  StaffThreadDetail withNote(StaffNote note) => _copy(
    thread: thread,
    assigneeName: assigneeName,
    notes: [...notes.where((n) => n.id != note.id), note],
  );

  StaffThreadDetail _copy({
    required StaffThread thread,
    required String? assigneeName,
    List<StaffNote>? notes,
  }) => StaffThreadDetail(
    thread: thread,
    assigneeName: assigneeName,
    messages: messages,
    notes: notes ?? this.notes,
    cut: cut,
  );
}
