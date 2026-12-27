// test/support/staff_support_world.dart
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/http/mock_api.dart';
import 'staff_world.dart';

/// One thread on the server.
class DeskThread {
  DeskThread(
    this.id, {
    this.kind = 'help',
    this.owner = 'Nguyễn Thanh Hà',
    this.disputeId,
    this.waited = const Duration(hours: 1),
    this.holder,
    this.holderName,
    this.open = true,
    this.awaiting = true,
  });

  final String id;
  final String kind;
  final String? owner;
  final String? disputeId;
  final Duration waited;
  String? holder;
  String? holderName;
  bool open;
  bool awaiting;
  final messages = <Map<String, Object?>>[];
  final notes = <Map<String, Object?>>[];
}

/// The server's support inbox (S23.06), with the rules the phone relies on:
/// ids that make a repeat harmless, `expectedAssigneeId`, `since` and pages.
class FakeSupportDesk {
  FakeSupportDesk(this.world) {
    _on('GET', 'counts', (_) {
      final mine = threads.where((t) => t.open && t.holder == world.uid);
      return (
        200,
        {
          'awaiting': _waiting.length,
          'overdue': _waiting.where((t) => t.waited.inHours >= 12).length,
          'mine': mine.length,
        },
      );
    });
    _on('GET', 'threads', _list);
  }

  final FakeStaffWorld world;
  final threads = <DeskThread>[];
  int pageSize = 30;

  /// Every request fails like a phone without network.
  bool offline = false;

  /// The next write reaches the server, but its answer is lost.
  bool loseAnswer = false;

  Iterable<DeskThread> get _waiting =>
      threads.where((t) => t.open && t.awaiting);

  static const _root = '/v1/staff/support';

  void _on(String method, String path, MockHandler handler) {
    world.api.routes['$method $_root/$path'] = (request) {
      if (offline) throw http.ClientException('down');
      final answer = handler(request);
      if (method == 'POST' && loseAnswer) {
        loseAnswer = false;
        throw http.ClientException('lost');
      }
      return answer;
    };
  }

  /// Replaces what the server does for `[method] /v1/staff/support/[path]`.
  void answer(String method, String path, int status, String code) =>
      _on(method, path, (_) => (status, apiError(code)));

  List<http.Request> posts(String action) => [
    for (final r in world.api.requests)
      if (r.method == 'POST' && r.url.path.endsWith('/$action')) r,
  ];

  static Map<String, dynamic> bodyOf(http.Request r) =>
      jsonDecode(r.body) as Map<String, dynamic>;

  DeskThread add(DeskThread t) {
    threads.add(t);
    final path = 'threads/${t.id}';
    _on('GET', path, (r) => (200, _detail(t, r.url.queryParameters['since'])));
    _on('POST', '$path/assign', (r) {
      if (!t.open) return (403, apiError('not_eligible'));
      final body = bodyOf(r);
      final wanted = body['assigneeId'] as String?;
      if (body.containsKey('expectedAssigneeId') &&
          t.holder != wanted &&
          t.holder != body['expectedAssigneeId']) {
        return (409, apiError('conflict'));
      }
      t
        ..holder = wanted
        ..holderName = wanted == null ? null : 'Ngọc Anh';
      return (200, {'assigneeId': wanted});
    });
    _on('POST', '$path/reply', (r) {
      if (!t.open && t.kind == 'dispute') {
        return (403, apiError('not_eligible'));
      }
      final body = bodyOf(r);
      final id = body['messageId'] as String;
      if (!t.messages.any((m) => m['id'] == id)) {
        say(t, body['body'] as String, id: id, role: 'staff', name: 'Hỗ trợ');
      }
      t
        ..open = true
        ..awaiting = false;
      return (200, {'threadId': t.id, 'messageId': id});
    });
    _on('POST', '$path/notes', (r) {
      final body = bodyOf(r);
      if (!t.notes.any((n) => n['id'] == body['id'])) {
        note(t, body['body'] as String, id: body['id'] as String);
      }
      return (200, {'noteId': body['id']});
    });
    _on('POST', '$path/close', (r) {
      if (t.kind == 'dispute') return (403, apiError('not_eligible'));
      t.open = false;
      return (200, <String, Object?>{});
    });
    return t;
  }

  /// A message, one second after the last one.
  void say(
    DeskThread t,
    String body, {
    String? id,
    String role = 'customer',
    String name = 'Nguyễn Thanh Hà',
  }) {
    final n = t.messages.length;
    t.messages.add({
      'id': id ?? '${t.id}-m$n',
      'senderRole': role,
      'senderName': name,
      'body': body,
      'createdAt': world.signedInAt.add(Duration(seconds: n)).toIso8601String(),
    });
  }

  void note(DeskThread t, String body, {String? id}) => t.notes.add({
    'id': id ?? '${t.id}-n${t.notes.length}',
    'authorId': world.uid,
    'authorName': 'Ngọc Anh',
    'body': body,
    'createdAt': world.now.toIso8601String(),
  });

  Map<String, Object?> _row(DeskThread t) {
    final at = world.signedInAt.subtract(const Duration(days: 9));
    return {
      'id': t.id,
      'kind': t.kind,
      'status': t.open ? 'open' : 'closed',
      'awaitingStaff': t.awaiting,
      'overdue': t.waited.inHours >= 12,
      'ownerName': t.owner,
      'disputeId': t.disputeId,
      'assigneeId': t.holder,
      'preview': t.messages.lastOrNull?['body'],
      'lastSenderRole': t.messages.lastOrNull?['senderRole'],
      'lastMessageAt': world.now.subtract(t.waited).toIso8601String(),
      'createdAt': at.toIso8601String(),
    };
  }

  Map<String, Object?> _detail(DeskThread t, String? since) {
    final all = t.messages;
    final messages = since == null
        ? all.skip(all.length > 50 ? all.length - 50 : 0)
        : all
              .where(
                (m) =>
                    DateTime.parse(m['createdAt']! as String)
                        .isAfter(DateTime.parse(since)),
              )
              .take(50);
    return {
      ..._row(t),
      'messages': [...messages],
      'assignee': t.holder == null
          ? null
          : {'id': t.holder, 'displayName': t.holderName},
      'notes': t.notes,
    };
  }

  (int, Object?) _list(http.Request r) {
    final query = r.url.queryParameters;
    final rows = [
      for (final t in threads)
        if (query['kind'] == null || t.kind == query['kind'])
          if (switch (query['filter']) {
            'mine' => t.open && t.holder == world.uid,
            'closed' => !t.open,
            _ => t.open && t.awaiting,
          })
            t,
    ];
    final from = int.parse(query['after'] ?? '0');
    final to = from + pageSize;
    return (
      200,
      {
        'items': [for (final t in rows.skip(from).take(pageSize)) _row(t)],
        'next': to < rows.length ? '$to' : null,
      },
    );
  }
}
