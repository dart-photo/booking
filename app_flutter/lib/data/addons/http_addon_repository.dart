// lib/data/addons/http_addon_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/addons/addon_repository.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

/// `AddonRepository` over the booking-be API (#54). A provider's own list is
/// live through `user:<uid>:addons`; a customer reads the active ones once.
/// A refusal leaves as an [AddonException] with the server's `code` and the
/// blamed `field` (`contact_leak`, `addon_limit`, ...).
class HttpAddonRepository implements AddonRepository {
  HttpAddonRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw AddonException(
        e.code == ApiException.malformed ? 'invalid_response' : e.code,
        field: e.field,
      );
    }
  }

  static Map<String, dynamic> _object(Object? json) => json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  /// By kind, then id, like the Firestore adapter; rows that cannot be read
  /// are left out.
  List<ServiceAddon> _sorted(Object? json) {
    final list = listReported(_object(json)['items'], addonFromJson, list: 'addons');
    list.sort((a, b) {
      final byKind = a.kind.index.compareTo(b.kind.index);
      return byKind != 0 ? byKind : a.id.compareTo(b.id);
    });
    return list;
  }

  @override
  Future<List<ServiceAddon>> activeFor(String providerId) => _guard(
    () async => _sorted(await _api.get(ApiPaths.providerAddons(providerId))),
  );

  @override
  Stream<List<ServiceAddon>> watchMine(String uid) => watchQuery(
    topics: [BookingTopics.addons(uid)],
    channel: channel,
    fetch: () => _guard(() async => _sorted(await _api.get(ApiPaths.addons))),
  );

  @override
  Future<String> save(AddonInput input, {String? addonId}) => _guard(() async {
    final res = _object(
      await _api.post(
        ApiPaths.addons,
        input.toPayload(addonId: addonId),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['addonId'];
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    return id;
  });

  @override
  Future<void> delete(String addonId) =>
      _guard(() => _api.delete(ApiPaths.addon(addonId)));
}
