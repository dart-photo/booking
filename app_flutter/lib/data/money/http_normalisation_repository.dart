// lib/data/money/http_normalisation_repository.dart
import 'dart:async';
import 'dart:io' show SocketException;

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/data/money/normalisation_repository.dart';

/// `NormalisationRepository` over the booking-be API (`getMyNormalisation`,
/// `listMyNormalisationProposals`, `confirmNormalisationProposal`,
/// `rejectNormalisationProposal`).
class HttpNormalisationRepository implements NormalisationRepository {
  HttpNormalisationRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  static String _topic(String uid) => 'user:$uid:normalisation';

  @override
  Stream<NormalisationStatus> watchStatus(String uid) => watchQuery(
    topics: [_topic(uid)],
    channel: channel,
    fetch: () async =>
        NormalisationStatus.fromJson(await _api.get(ApiPaths.myNormalisation)),
  );

  @override
  Stream<List<NormalisationProposal>> watchProposals(String uid) => watchQuery(
    topics: [_topic(uid)],
    channel: channel,
    fetch: () async {
      final page = await _api.get(ApiPaths.myNormalisationProposals);
      final items = page is Map ? page['items'] : null;
      if (items is! List) {
        throw const FormatException('proposals page needs items');
      }
      return List.unmodifiable([
        for (final i in items) NormalisationProposal.fromJson(i),
      ]);
    },
  );

  @override
  Future<NormalisationProposal> confirm(
    String id, {
    required String idempotencyKey,
  }) => _guard(
    () async => NormalisationProposal.fromJson(
      await _api.post(
        ApiPaths.confirmNormalisationProposal(id),
        const {},
        idempotencyKey: idempotencyKey,
      ),
    ),
  );

  @override
  Future<NormalisationProposal> reject(String id) => _guard(
    () async => NormalisationProposal.fromJson(
      await _api.post(ApiPaths.rejectNormalisationProposal(id), const {}),
    ),
  );

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw NormalisationException(switch (e.code) {
        'not_eligible' => NormalisationError.notEligible,
        'not_found' => NormalisationError.notFound,
        'conflict' => NormalisationError.conflict,
        ApiException.network => NormalisationError.network,
        _ => NormalisationError.unknown,
      });
    } on TimeoutException {
      throw const NormalisationException(NormalisationError.network);
    } on SocketException {
      throw const NormalisationException(NormalisationError.network);
    } on FormatException {
      throw const NormalisationException(NormalisationError.unknown);
    }
  }
}
