// lib/data/staff/staff_support_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_support.dart';

/// The support inbox as staff see it (S23.06). Apart from `lib/data/support`,
/// which is the signed-in user's own conversation.
abstract interface class StaffSupportRepository {
  Future<StaffSupportCounts> counts();

  /// [helpOnly] for a role that may not read disputes.
  Future<StaffThreadPage> threads(
    StaffInboxFilter filter, {
    bool helpOnly = false,
    String? after,
  });

  /// The newest [staffThreadPageSize] messages, or with [since] the oldest
  /// ones created after it.
  Future<StaffThreadDetail> thread(String id, {DateTime? since});

  /// Gives the conversation to [assigneeId] (null releases it), only while
  /// [expected] still holds it; else 409 `conflict`. Not idempotent for the
  /// caller: after a lost answer, read the thread before trying again.
  Future<void> assign(
    String id, {
    required String? assigneeId,
    required String? expected,
  });

  /// Answers the customer as "Hỗ trợ". A retry must pass the same
  /// [messageId] (a ULID) and [body]; it never makes a second message.
  Future<void> reply(
    String id, {
    required String messageId,
    required String body,
  });

  /// Adds an internal note; a retry works as in [reply].
  Future<void> addNote(
    String id, {
    required String noteId,
    required String body,
  });

  /// Help conversations only. Not idempotent, see [assign].
  Future<void> close(String id, {required String reason});
}

class HttpStaffSupportRepository implements StaffSupportRepository {
  const HttpStaffSupportRepository(this._api);

  final ApiClient _api;

  @override
  Future<StaffSupportCounts> counts() async =>
      StaffSupportCounts.fromJson(await _api.get(StaffPaths.supportCounts));

  @override
  Future<StaffThreadPage> threads(
    StaffInboxFilter filter, {
    bool helpOnly = false,
    String? after,
  }) async {
    final json = StaffJson(
      await _api.get(
        StaffPaths.supportThreads,
        query: {
          'filter': filter.name,
          if (helpOnly) 'kind': 'help',
          'after': ?after,
        },
      ),
    );
    return StaffThreadPage(
      items: json.list('items', StaffThread.fromJson),
      next: json.optStr('next'),
    );
  }

  @override
  Future<StaffThreadDetail> thread(String id, {DateTime? since}) async =>
      StaffThreadDetail.fromJson(
        await _api.get(
          StaffPaths.supportThread(id),
          query: {'since': ?since?.toUtc().toIso8601String()},
        ),
      );

  @override
  Future<void> assign(
    String id, {
    required String? assigneeId,
    required String? expected,
  }) => _api.post(StaffPaths.supportAssign(id), {
    'assigneeId': assigneeId,
    // Sent even when null: left out, the last caller would win.
    'expectedAssigneeId': expected,
  });

  @override
  Future<void> reply(
    String id, {
    required String messageId,
    required String body,
  }) => _api.post(StaffPaths.supportReply(id), {
    'messageId': messageId,
    'body': body,
  }, idempotencyKey: messageId);

  @override
  Future<void> addNote(
    String id, {
    required String noteId,
    required String body,
  }) => _api.post(StaffPaths.supportNotes(id), {
    'id': noteId,
    'body': body,
  }, idempotencyKey: noteId);

  @override
  Future<void> close(String id, {required String reason}) =>
      _api.post(StaffPaths.supportClose(id), {'reason': reason});
}

final staffSupportRepositoryProvider = Provider<StaffSupportRepository>(
  (ref) => HttpStaffSupportRepository(ref.watch(apiClientProvider)),
);
