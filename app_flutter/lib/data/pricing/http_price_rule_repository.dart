// lib/data/pricing/http_price_rule_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';

/// `PriceRuleRepository` over the booking-be API (#54). A provider's rules are
/// live through `price_rules:<providerId>`; writes are the four price-rule
/// operations. A refusal leaves as a [PriceRuleException] with the server's
/// `code` and the blamed `field`.
class HttpPriceRuleRepository implements PriceRuleRepository {
  HttpPriceRuleRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw PriceRuleException(
        e.code == ApiException.malformed ? 'invalid_response' : e.code,
        field: e.field,
      );
    }
  }

  static Map<String, dynamic> _object(Object? json) => json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  /// In the order of the Firestore adapter; unusable rules are left out.
  Future<List<PriceRule>> _rules(String providerId, {String? serviceId}) =>
      _guard(() async {
        final json = _object(
          await _api.get(
            ApiPaths.providerPriceRules(providerId),
            query: {'serviceId': ?serviceId},
          ),
        );
        return listReported(json['items'], priceRuleFromJson, list: 'price rules')
          ..sort(comparePriceRules);
      });

  @override
  Stream<List<PriceRule>> watchProviderRules(String providerId) => watchQuery(
    topics: [BookingTopics.priceRules(providerId)],
    channel: channel,
    fetch: () => _rules(providerId),
  );

  @override
  Future<List<PriceRule>> rulesForService(
    String providerId,
    String serviceId,
  ) => _rules(providerId, serviceId: serviceId);

  List<String> _ids(Object? json) {
    final ids = _object(json)['ruleIds'];
    if (ids is! List || !ids.every((i) => i is String)) {
      throw const ApiException(200, ApiException.malformed);
    }
    return ids.cast<String>();
  }

  @override
  Future<List<String>> saveRule(
    PriceRuleInput input, {
    String? ruleId,
    bool applyToAll = false,
  }) => _guard(
    () async => _ids(
      await _api.post(
        ApiPaths.priceRules,
        input.toPayload(ruleId: ruleId, applyToAll: applyToAll),
        idempotencyKey: newUlid(),
      ),
    ),
  );

  @override
  Future<List<String>> splitRule(String ruleId, DateTime day, {int? price}) =>
      _guard(
        () async => _ids(
          await _api.post(ApiPaths.priceRuleSplit(ruleId), {
            'day': priceRuleDayKey(day),
            'price': ?price,
          }),
        ),
      );

  @override
  Future<void> setException(
    String ruleId,
    DateTime day,
    PriceException value,
  ) => _guard(
    () => _api.put(
      ApiPaths.priceRuleException(ruleId, priceRuleDayKey(day)),
      priceExceptionBody(value),
    ),
  );

  @override
  Future<void> deleteRule(String ruleId) =>
      _guard(() => _api.delete(ApiPaths.priceRule(ruleId)));
}
