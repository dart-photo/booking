// lib/data/media/queue_file_api.dart
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/media/image_purpose.dart';

/// A presigned POST to the file store (`POST /v1/files`).
@immutable
class FileTicket {
  const FileTicket({
    required this.fileId,
    required this.url,
    required this.fields,
  });

  final String fileId;
  final Uri url;
  final Map<String, String> fields;

  List<Object?> get _props => [
    fileId,
    url,
    for (final e in fields.entries) '${e.key}=${e.value}',
  ];

  @override
  bool operator ==(Object other) =>
      other is FileTicket && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);
}

enum FileState {
  pending,
  processing,
  ready,
  failed;

  static FileState? tryParse(Object? code) {
    for (final s in values) {
      if (s.name == code) return s;
    }
    return null;
  }
}

/// The three file calls an offline queue needs, one persisted sub-step each
/// (`MediaUploader` does them in one go and cannot resume after a kill).
abstract interface class QueueFileApi {
  /// `POST /v1/files`; the same [idempotencyKey] answers the same file.
  Future<FileTicket> createPhotoFile({
    required ImagePurpose purpose,
    required int sizeBytes,
    required String idempotencyKey,
  });

  /// HTTP status of the store POST.
  Future<int> postToStore(FileTicket ticket, File jpeg);

  /// `complete`; an `ApiException` `not_ready` while the object is not in
  /// the store.
  Future<FileState> completeFile(String fileId);
}
