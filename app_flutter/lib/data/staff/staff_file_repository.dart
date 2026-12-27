// lib/data/staff/staff_file_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/staff/staff_paths.dart';

/// The private files the phone may open. Only these two exist in the app:
/// identity and business papers are read on the dashboard.
enum StaffFileKind {
  disputeEvidence('dispute_evidence'),
  awardProof('award_proof');

  const StaffFileKind(this.code);

  final String code;
}

/// A short-lived signed link. Anyone holding it can read the file, so it has
/// no readable `toString`.
class StaffFileUrl {
  const StaffFileUrl({required this.url, required this.expiresAt});

  final Uri url;

  /// UTC.
  final DateTime expiresAt;

  @override
  String toString() => 'StaffFileUrl(expiresAt: $expiresAt)';
}

abstract interface class StaffFileRepository {
  /// Asks for a link to [fileId] of the dispute or award [entityId]. The
  /// server logs every call: ask once per opened image.
  Future<StaffFileUrl> open(
    StaffFileKind kind, {
    required String entityId,
    required String fileId,
  });
}

class HttpStaffFileRepository implements StaffFileRepository {
  const HttpStaffFileRepository(this._api);

  final ApiClient _api;

  @override
  Future<StaffFileUrl> open(
    StaffFileKind kind, {
    required String entityId,
    required String fileId,
  }) async {
    final json = StaffJson(
      await _api.post(StaffPaths.fileUrls, {
        'kind': kind.code,
        'entityId': entityId,
        'fileId': fileId,
      }),
    );
    final url = Uri.tryParse(json.str('url'));
    if (url == null || !url.isScheme('https') && !url.isScheme('http')) {
      throw const ApiException(200, ApiException.malformed);
    }
    return StaffFileUrl(url: url, expiresAt: json.time('expiresAt'));
  }
}

final staffFileRepositoryProvider = Provider<StaffFileRepository>(
  (ref) => HttpStaffFileRepository(ref.watch(apiClientProvider)),
);
