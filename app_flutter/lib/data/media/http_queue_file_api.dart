// lib/data/media/http_queue_file_api.dart
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';

/// [QueueFileApi] over HTTP (`/v1/files` and the presigned store POST).
class HttpQueueFileApi implements QueueFileApi {
  const HttpQueueFileApi(
    this._api, {
    this._storeClient,
    this._storeTimeout = const Duration(seconds: 120),
  });

  final ApiClient _api;
  final http.Client? _storeClient;
  final Duration _storeTimeout;

  @override
  Future<FileTicket> createPhotoFile({
    required ImagePurpose purpose,
    required int sizeBytes,
    required String idempotencyKey,
  }) async => fileTicketFromJson(
    await _api.post(ApiPaths.files, {
      'purpose': purpose.code,
      'contentType': 'image/jpeg',
      'size': sizeBytes,
    }, idempotencyKey: idempotencyKey),
  );

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) async {
    final request = http.MultipartRequest('POST', ticket.url);
    request.fields.addAll(ticket.fields);
    request.files.add(
      http.MultipartFile(
        'file',
        jpeg.openRead(),
        await jpeg.length(),
        filename: 'image.jpg',
      ),
    );
    final client = _storeClient ?? http.Client();
    try {
      final res = await client.send(request).timeout(_storeTimeout);
      await res.stream.drain<void>().timeout(_storeTimeout);
      return res.statusCode;
    } on TimeoutException {
      throw const ApiException(0, ApiException.network);
    } on http.ClientException {
      throw const ApiException(0, ApiException.network);
    } on SocketException {
      throw const ApiException(0, ApiException.network);
    } finally {
      if (_storeClient == null) client.close();
    }
  }

  @override
  Future<FileState> completeFile(String fileId) async => fileStateFromJson(
    await _api.post(ApiPaths.fileComplete(fileId), const {}),
  );
}

Never _malformed() => throw const ApiException(200, ApiException.malformed);

FileTicket fileTicketFromJson(Object? json) {
  if (json case {
    'fileId': final String fileId,
    'upload': {'url': final String rawUrl, 'fields': final Map fields},
  }) {
    final url = Uri.tryParse(rawUrl);
    if (url == null || !url.hasScheme) _malformed();
    return FileTicket(
      fileId: fileId,
      url: url,
      fields: {
        for (final e in fields.entries)
          e.key.toString(): e.value is String
              ? e.value as String
              : _malformed(),
      },
    );
  }
  _malformed();
}

FileState fileStateFromJson(Object? json) => switch (json) {
  {'status': final String status} => FileState.tryParse(status) ?? _malformed(),
  _ => _malformed(),
};
