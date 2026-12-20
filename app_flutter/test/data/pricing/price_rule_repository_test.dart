import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/pricing/day_pricing.dart' show Weekday;
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';

void main() {

  group('reads', () {
  });

  group('writes go through the callables', () {
  });

  group('errors', () {
  });

  group('priceRuleErrorOf', () {
    test('invalid_argument keeps its field', () {
      final e = priceRuleErrorOf(
        const PriceRuleException('invalid_argument', field: 'to'),
      );
      expect(e.code, PriceRuleErrorCode.invalidArgument);
      expect(e.field, 'to');
    });

    test('the limit codes, permission and not found', () {
      PriceRuleErrorCode of(String c) =>
          priceRuleErrorOf(PriceRuleException(c)).code;
      expect(of('rule_limit'), PriceRuleErrorCode.ruleLimit);
      expect(of('exception_limit'), PriceRuleErrorCode.exceptionLimit);
      expect(of('permission_denied'), PriceRuleErrorCode.permissionDenied);
      expect(of('not_found'), PriceRuleErrorCode.notFound);
      expect(of('failed-precondition'), PriceRuleErrorCode.unknown);
    });

    test('unavailable and socket errors are network; the rest unknown', () {
      expect(
        priceRuleErrorOf(const PriceRuleException('unavailable')).code,
        PriceRuleErrorCode.network,
      );
      expect(
        priceRuleErrorOf(const SocketException('down')).code,
        PriceRuleErrorCode.network,
      );
      expect(
        priceRuleErrorOf(StateError('x')).code,
        PriceRuleErrorCode.unknown,
      );
    });
  });

  group('PriceRuleInput', () {
    test('fromRule copies the form fields and drops server-kept ones', () {
      const rule = PriceRule(
        id: 'r1',
        serviceId: 's1',
        price: 2000000,
        repeat: PriceRepeat.none,
        name: 'Hè',
        from: '2027-06-01',
        to: '2027-06-10',
        start: '2027-05-01',
        exceptions: {'2027-06-02': null},
      );

      expect(PriceRuleInput.fromRule(rule).toPayload(), {
        'serviceId': 's1',
        'price': 2000000,
        'repeat': 'none',
        'name': 'Hè',
        'from': '2027-06-01',
        'to': '2027-06-10',
      });
    });

    test('a blank name is not sent', () {
      const input = PriceRuleInput(
        serviceId: 's1',
        price: 1000000,
        repeat: PriceRepeat.weekly,
        name: '  ',
        weekdays: {Weekday.fri},
      );
      expect(input.toPayload().containsKey('name'), isFalse);
    });

    test('validate names the first bad field', () {
      final today = DateTime.utc(2026, 11, 6);
      const bad = PriceRuleInput(
        serviceId: 's1',
        price: 1000000,
        repeat: PriceRepeat.none,
        from: '2027-06-10',
        to: '2027-06-01',
      );
      expect(
        bad.validate(today: today, serviceIds: ['s1'], creating: true),
        'to',
      );
      expect(
        bad.validate(today: today, serviceIds: ['s2'], creating: true),
        'serviceId',
      );
    });
  });

  group('PriceException', () {
    test('payloads are int, null and "clear"', () {
      expect(const PriceException.custom(1500000).payload, 1500000);
      expect(const PriceException.skip().payload, isNull);
      expect(const PriceException.clear().payload, 'clear');
    });

    test('a switch is exhaustive and values compare', () {
      String label(PriceException e) => switch (e) {
        CustomDayPrice(:final price) => 'price $price',
        SkipDay() => 'skip',
        ClearDayException() => 'clear',
      };
      expect(label(const PriceException.custom(7)), 'price 7');
      expect(label(const PriceException.skip()), 'skip');
      expect(label(const PriceException.clear()), 'clear');
      expect(const PriceException.custom(7), const PriceException.custom(7));
      expect(const PriceException.skip(), isNot(const PriceException.clear()));
    });
  });
}
