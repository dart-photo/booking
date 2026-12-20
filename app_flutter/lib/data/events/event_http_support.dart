// lib/data/events/event_http_support.dart
import 'dart:async';
import 'dart:io' show SocketException;

import 'package:photobooking/data/chat/chat_wire.dart' show listFromJson;
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/upload_rejected.dart';

/// Runs [run] and leaves a failure as an [EventError] with the server's code
/// (the same mapping as `HttpEventRepository`).
Future<T> guardEvent<T>(Future<T> Function() run) async {
  try {
    return await run();
  } on ApiException catch (e) {
    throw switch (e.code) {
      ApiException.network => const EventError('network'),
      ApiException.malformed => const EventError('unknown'),
      final code => EventError(code, field: e.field),
    };
  } on EventError {
    rethrow;
  } on UploadRejected {
    rethrow; // be#84: the screen explains the refusal
  } on TimeoutException {
    throw const EventError('network');
  } on SocketException {
    throw const EventError('network');
  } on Object {
    throw const EventError('unknown');
  }
}

Map<String, dynamic> asObject(Object? json) => json is Map<String, dynamic>
    ? json
    : throw const ApiException(200, ApiException.malformed);

/// Every row of a paged list, following `next` until it is exhausted.
Future<List<T>> allPages<T>(
  ApiClient api,
  String path,
  T Function(Object?) parse, {
  Map<String, String> query = const {},
}) async {
  final out = <T>[];
  String? after;
  final seen = <String>{};
  do {
    final page = asObject(
      await api.get(path, query: {...query, 'after': ?after}),
    );
    out.addAll(listFromJson(page['items'], parse));
    final next = page['next'];
    after = next is String && next.isNotEmpty && seen.add(next) ? next : null;
  } while (after != null);
  return out;
}
