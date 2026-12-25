// test/data/pricing/http_price_rule_repository_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, DebugPrintCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/pricing/day_pricing.dart' show Weekday;
import 'package:photobooking/data/pricing/http_price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';

import '../http/mock_api.dart';

Map<String, Object?> _weekly(String id, String service, {int price = 1800000}) => {
  'id': id,
  'serviceId': service,
  'price': price,
  'name': 'Cuối tuần',
  'repeat': 'weekly',
  'weekdays': ['sat', 'sun'],
};

void main() {
  late FakeRealtimeChannel channel;
  late DebugPrintCallback savedPrint;
  late List<String> logs;
  setUp(() {
    channel = FakeRealtimeChannel();
    logs = [];
    savedPrint = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m ?? '');
  });
  tearDown(() => debugPrint = savedPrint);

  HttpPriceRuleRepository make(MockApi mock) =>
      HttpPriceRuleRepository(mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchProviderRules orders by package, tier, first day and refetches on price_rules:<id>', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/photographers/p1/price-rules': (r) {
        expect(r.url.queryParameters.containsKey('serviceId'), isFalse);
        round++;
        return (
          200,
          {
            'items': [
              _weekly('w2', 's2'),
              _weekly('w1', 's1'),
              {
                'id': 'y1',
                'serviceId': 's1',
                'price': 2000000,
                'repeat': 'yearly',
                'from': '12-24',
                'to': '12-26',
              },
              if (round > 1) _weekly('w3', 's3'),
              {'id': 'broken', 'serviceId': 's1'},
            ],
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchProviderRules('p1')
        .listen((l) => seen.add([for (final r in l) r.id]));
    await settle();
    // yearly (tier above weekly) first within a package
    expect(seen.single, ['y1', 'w1', 'w2']);
    expect(logs.single, contains('price rules'));
    expect(logs.single, contains('broken'));
    expect(logs.single, contains('malformed'));
    expect(channel.listenersFor('price_rules:p1'), 1);
    channel.emit(const ChangeEvent(topic: 'price_rules:p1', kind: 'changed'));
    await settle();
    expect(seen.last, ['y1', 'w1', 'w2', 'w3']);
    await sub.cancel();
  });

  test('rulesForService asks for one package', () async {
    final mock = MockApi({
      'GET /v1/photographers/p1/price-rules': (r) {
        expect(r.url.queryParameters['serviceId'], 's1');
        return (200, {'items': [_weekly('w1', 's1')]});
      },
    });
    final rules = await make(mock).rulesForService('p1', 's1');
    expect(rules.single.weekdays, {Weekday.sat, Weekday.sun});
  });

  test('saveRule posts the pattern with an Idempotency-Key and returns the ids', () async {
    final mock = MockApi({
      'POST /v1/price-rules': (r) {
        expect(r.headers['idempotency-key'], isNotNull);
        expect(jsonDecode(r.body), {
          'ruleId': 'w1',
          'serviceId': 's1',
          'price': 1800000,
          'repeat': 'weekly',
          'name': 'Cuối tuần',
          'weekdays': ['sat', 'sun'],
          'applyToAll': true,
        });
        return (200, {'ruleIds': ['w1', 'w9']});
      },
    });
    final ids = await make(mock).saveRule(
      const PriceRuleInput(
        serviceId: 's1',
        price: 1800000,
        repeat: PriceRepeat.weekly,
        name: ' Cuối tuần ',
        weekdays: {Weekday.sat, Weekday.sun},
      ),
      ruleId: 'w1',
      applyToAll: true,
    );
    expect(ids, ['w1', 'w9']);
  });

  test('splitRule posts the day and price; an answer without ids is invalid', () async {
    final mock = MockApi({
      'POST /v1/price-rules/w1/split': (r) {
        final body = jsonDecode(r.body) as Map;
        expect(body['day'], '2026-12-01');
        return (200, {'ruleIds': body.containsKey('price') ? ['w1', 'w2'] : ['w1']});
      },
      'POST /v1/price-rules/w2/split': (_) => (200, {'oops': true}),
    });
    final repo = make(mock);
    expect(await repo.splitRule('w1', DateTime.utc(2026, 12, 1), price: 2000000), ['w1', 'w2']);
    expect(await repo.splitRule('w1', DateTime.utc(2026, 12, 1)), ['w1']);
    await expectLater(
      repo.splitRule('w2', DateTime.utc(2026, 12, 1)),
      throwsA(isA<PriceRuleException>()),
    );
  });

  test('setException puts {mode, price?} on the day path', () async {
    final bodies = <Object?>[];
    final mock = MockApi({
      'PUT /v1/price-rules/w1/exceptions/2026-12-05': (r) {
        bodies.add(jsonDecode(r.body));
        return (200, {'ok': true});
      },
    });
    final repo = make(mock);
    final day = DateTime.utc(2026, 12, 5);
    await repo.setException('w1', day, const PriceException.custom(1500000));
    await repo.setException('w1', day, const PriceException.skip());
    await repo.setException('w1', day, const PriceException.clear());
    expect(bodies, [
      {'mode': 'price', 'price': 1500000},
      {'mode': 'skip'},
      {'mode': 'clear'},
    ]);
  });

  test('deleteRule calls DELETE /v1/price-rules/{id}', () async {
    final mock = MockApi({'DELETE /v1/price-rules/w1': (_) => (200, {'deleted': true})});
    await make(mock).deleteRule('w1');
    expect(mock.calls, ['DELETE /v1/price-rules/w1']);
  });

  test('server codes map to PriceRuleError, with the field', () async {
    Future<PriceRuleError> failWith(String code, {Map<String, Object?>? details}) async {
      final mock = MockApi({
        'DELETE /v1/price-rules/w1': (_) => (422, {...apiError(code), 'details': ?details}),
      });
      try {
        await make(mock).deleteRule('w1');
      } catch (e) {
        return priceRuleErrorOf(e);
      }
      throw StateError('no error');
    }

    expect((await failWith('rule_limit')).code, PriceRuleErrorCode.ruleLimit);
    expect((await failWith('exception_limit')).code, PriceRuleErrorCode.exceptionLimit);
    final leak = await failWith('contact_leak', details: {'field': 'name'});
    expect(leak.code, PriceRuleErrorCode.contactLeak);
    expect(leak.field, 'name');
    final bad = await failWith('invalid_argument', details: {'field': 'weekdays'});
    expect(bad.field, 'weekdays');
    expect((await failWith('not_found')).code, PriceRuleErrorCode.notFound);
    expect((await failWith('a_future_code')).code, PriceRuleErrorCode.unknown);
  });
}
