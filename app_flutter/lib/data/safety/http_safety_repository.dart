// lib/data/safety/http_safety_repository.dart
import 'dart:async';

import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/safety/safety_repository.dart';

class HttpSafetyRepository implements SafetyRepository {
  HttpSafetyRepository({
    required this.api,
    this.channel,
    String Function()? currentUid,
  }) : _currentUid = currentUid ?? (() => '');

  final ApiClient api;
  final RealtimeChannel? channel;
  final String Function() _currentUid;

  SafetyError _mapError(Object e) {
    if (e is ApiException) {
      final mapped = switch (e.code) {
        'limit_exceeded' || 'resource-exhausted' => 'limit_exceeded',
        'not_found' || 'not-found' => 'not_found',
        'permission_denied' || 'permission-denied' => 'permission_denied',
        'unauthenticated' => 'unauthenticated',
        'invalid_argument' || 'invalid-argument' => 'invalid_argument',
        'failed_precondition' || 'failed-precondition' => 'failed_precondition',
        'unavailable' || 'deadline-exceeded' || 'network' => 'network',
        _ => e.code,
      };
      return SafetyError(mapped);
    }
    if (e is SafetyError) return e;
    return SafetyError('network', e.toString());
  }

  @override
  Stream<BlockIndex> watchIndex() {
    final uid = _currentUid();
    if (uid.isEmpty) {
      return Stream.value(const BlockIndex());
    }

    return watchQuery<BlockIndex>(
      topics: ['user:$uid:blocks'],
      channel: channel,
      fetch: () async {
        if (_currentUid().isEmpty) return const BlockIndex();
        try {
          final res = await api.get(ApiPaths.blockIndex);
          if (res is! Map) return const BlockIndex();
          final blockedIds = (res['blockedIds'] as List?)
                  ?.map((e) => e.toString())
                  .toSet() ??
              const {};
          final blockedByIds = (res['blockedByIds'] as List?)
                  ?.map((e) => e.toString())
                  .toSet() ??
              const {};
          return BlockIndex(
            blockedIds: blockedIds,
            blockedByIds: blockedByIds,
          );
        } on ApiException catch (e) {
          if (e.code == 'not_found') return const BlockIndex();
          rethrow;
        }
      },
    );
  }

  @override
  Future<List<BlockedUser>> blocked({int limit = 50}) async {
    try {
      final res = await api.get(
        ApiPaths.blocks,
        query: {'limit': limit.toString()},
      );
      if (res is! Map) return const [];
      final items = res['items'] as List? ?? const [];
      return [
        for (final item in items)
          if (item is Map)
            BlockedUser(
              userId: (item['userId'] as String?) ?? '',
              displayName: (item['displayName'] as String?) ?? '',
              avatarUrl: item['avatarUrl'] as String?,
              blockedAt: DateTime.tryParse(item['blockedAt'] as String? ?? '') ??
                  DateTime.now(),
            ),
      ];
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> block(String userId, {String source = 'menu'}) async {
    try {
      await api.put(ApiPaths.block(userId), {'source': source});
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> unblock(String userId) async {
    try {
      await api.delete(ApiPaths.block(userId));
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ReportResult> report(ReportDraft draft) async {
    try {
      final payload = <String, dynamic>{
        'type': draft.target.type.name,
        'targetId': draft.target.id,
        'reason': draft.reason.code,
      };
      final text = draft.text?.trim();
      if (text != null && text.isNotEmpty) {
        payload['details'] = text;
      }
      if (draft.target.chatId != null) {
        payload['chatId'] = draft.target.chatId;
      }
      if (draft.block) {
        payload['blockUser'] = true;
      }

      final res = await api.post(
        ApiPaths.reports,
        payload,
        idempotencyKey: newUlid(),
      );
      if (res is! Map) {
        throw const SafetyError('invalid_response');
      }
      return ReportResult(
        reportId: (res['reportId'] as String?) ?? '',
        duplicate: (res['duplicate'] as bool?) ?? false,
        blocked: (res['blocked'] as bool?) ?? false,
      );
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  void dispose() {}
}
