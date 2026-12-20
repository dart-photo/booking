// lib/data/money/http_normalisation_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/data/money/normalisation_repository.dart';

/// `NormalisationRepository` over the booking-be API (`getMyNormalisation`).
class HttpNormalisationRepository implements NormalisationRepository {
  HttpNormalisationRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  @override
  Stream<NormalisationStatus> watchStatus(String uid) => watchQuery(
    topics: ['user:$uid:normalisation'],
    channel: channel,
    fetch: () async =>
        NormalisationStatus.fromJson(await _api.get(ApiPaths.myNormalisation)),
  );
}
