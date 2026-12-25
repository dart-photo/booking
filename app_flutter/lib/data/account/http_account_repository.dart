// lib/data/account/http_account_repository.dart
import 'dart:async';

import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

class HttpAccountRepository implements AccountRepository {
  HttpAccountRepository({
    required this.api,
    this.channel,
    this.currentUid,
  });

  final ApiClient api;
  final RealtimeChannel? channel;
  final String Function()? currentUid;

  AccountException _mapError(Object e) {
    if (e is ApiException) {
      return AccountException(e.code);
    }
    return AccountException(e.toString());
  }

  @override
  Future<List<DeletionBlocker>> deletionBlockers() async {
    try {
      final res = await api.get(ApiPaths.deletionBlockers);
      final list = (res is Map ? res['blockers'] as List? : null) ?? [];
      return [
        for (final item in list)
          if (item is Map)
            DeletionBlocker.fromJson(Map<String, dynamic>.from(item)),
      ].whereType<DeletionBlocker>().toList();
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<DateTime> requestDeletion() async {
    try {
      final res = await api.post(
        ApiPaths.accountDeletion,
        const {},
        idempotencyKey: newUlid(),
      );
      if (res is! Map) throw const AccountException('invalid_response');
      final rawDate = res['restoreUntil'] as String?;
      if (rawDate == null) throw const AccountException('invalid_response');
      final date = DateTime.tryParse(rawDate);
      if (date == null) throw const AccountException('invalid_date');
      return date;
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> restore() async {
    try {
      await api.post(ApiPaths.accountRestore, const {});
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Stream<AccountLock?> watchLock(String uid) {
    return watchQuery<AccountLock?>(
      topics: ['user:$uid:account'],
      channel: channel,
      fetch: () async {
        try {
          final res = await api.get(ApiPaths.account);
          if (res is! Map) return null;
          final status = res['status'];
          final restoreUntil = res['restoreUntil'];
          if (status == 'deletion_pending' && restoreUntil is String) {
            final date = DateTime.tryParse(restoreUntil);
            if (date != null) return AccountLock(date);
          }
          return null;
        } on ApiException catch (e) {
          if (e.code == 'not_found') return null;
          rethrow;
        }
      },
    );
  }

  @override
  Future<DataExport> requestExport() async {
    try {
      final res = await api.post(
        ApiPaths.dataExports,
        const {},
        idempotencyKey: newUlid(),
      );
      if (res is! Map) throw const AccountException('invalid_export_response');
      final exp = DataExport.fromJson(Map<String, dynamic>.from(res));
      if (exp != null) return exp;
      final id = res['id'] as String?;
      if (id != null) {
        return DataExport(
          path: 'exports/$id.json',
          sizeBytes: 0,
          createdAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(days: 7)),
        );
      }
      throw const AccountException('invalid_export_response');
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Stream<DataExport?> watchExport(String uid) {
    return watchQuery<DataExport?>(
      topics: ['user:$uid:account'],
      channel: channel,
      fetch: () async {
        try {
          final res = await api.get(ApiPaths.latestDataExport);
          if (res is! Map) return null;
          return DataExport.fromJson(Map<String, dynamic>.from(res));
        } on ApiException catch (e) {
          if (e.code == 'not_found') return null;
          rethrow;
        }
      },
    );
  }

  @override
  Future<Uri> exportDownloadUrl(String path) async {
    try {
      var segment = path.split('/').last;
      if (segment.endsWith('.json')) {
        segment = segment.substring(0, segment.length - 5);
      }
      final res = await api.get(ApiPaths.dataExportDownload(segment));
      if (res is! Map || res['url'] is! String) {
        throw const AccountException('invalid_response');
      }
      return Uri.parse(res['url'] as String);
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> setHiddenFromDiscovery(String uid, bool hidden) async {
    try {
      await api.put(ApiPaths.discoveryVisibility, {'hidden': hidden});
    } on Object catch (e) {
      throw _mapError(e);
    }
  }

  void dispose() {}
}
