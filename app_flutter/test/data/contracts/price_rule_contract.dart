// test/data/contracts/price_rule_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/pricing/day_pricing.dart' show Weekday;
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';

import 'booking_contract_world.dart';

class PriceRuleHarness {
  const PriceRuleHarness({required this.as});
  final PriceRuleRepository Function(String uid) as;
}

/// The weekend rule and its exception of the contract world; the save case
/// adds a rule and deletes it again, so the world is unchanged.
void priceRuleRepositoryContract(
  String label,
  Future<PriceRuleHarness> Function() create,
) {
  group('$label PriceRuleRepository contract', () {
    final w = BookingContractWorld.load();
    final worldRule = w.priceRule;
    final exception = worldRule['exception'] as Map<String, dynamic>;

    test('rulesForService returns the weekend rule with its exception', () async {
      final repo = (await create()).as(w.customer);
      final rules = await repo.rulesForService(
        w.photographer,
        worldRule['serviceId'] as String,
      );
      final rule = rules.firstWhere((r) => r.id == worldRule['id']);
      expect(rule.repeat, PriceRepeat.weekly);
      expect(rule.price, worldRule['price']);
      expect(rule.name, worldRule['name']);
      expect(rule.weekdays, {Weekday.sat, Weekday.sun});
      expect(rule.exceptions[exception['day']], exception['price']);
      expect(
        await repo.rulesForService(w.photographer, 'ctr_no_such_service'),
        isEmpty,
      );
    });

    test('watchProviderRules lists the rules of a provider', () async {
      final repo = (await create()).as(w.customer);
      final rules = await repo.watchProviderRules(w.photographer).first;
      expect(rules.map((r) => r.id), contains(worldRule['id']));
      expect(rules.every((r) => r.serviceId.isNotEmpty), isTrue);
    });

    test('saveRule then rulesForService returns it; deleteRule removes it', () async {
      final repo = (await create()).as(w.photographer);
      final service = w.services.last.id;
      final ids = await repo.saveRule(
        PriceRuleInput(
          serviceId: service,
          price: 2500000,
          repeat: PriceRepeat.weekly,
          name: 'Thứ sáu',
          weekdays: const {Weekday.fri},
        ),
      );
      expect(ids, isNotEmpty);
      final saved = (await repo.rulesForService(
        w.photographer,
        service,
      )).firstWhere((r) => r.id == ids.first);
      expect(saved.price, 2500000);
      expect(saved.repeat, PriceRepeat.weekly);
      expect(saved.weekdays, {Weekday.fri});
      expect(saved.name, 'Thứ sáu');

      // "Only this day": a Friday is priced, then its exception cleared.
      var friday = vnToday(DateTime.now().toUtc()).add(const Duration(days: 7));
      while (friday.weekday != DateTime.friday) {
        friday = friday.add(const Duration(days: 1));
      }
      await repo.setException(
        saved.id,
        friday,
        const PriceException.custom(2000000),
      );
      var now = (await repo.rulesForService(
        w.photographer,
        service,
      )).firstWhere((r) => r.id == saved.id);
      expect(now.exceptions[dayKeyOf(friday)], 2000000);
      await repo.setException(saved.id, friday, const PriceException.skip());
      now = (await repo.rulesForService(
        w.photographer,
        service,
      )).firstWhere((r) => r.id == saved.id);
      expect(now.exceptions.containsKey(dayKeyOf(friday)), isTrue);
      expect(now.exceptions[dayKeyOf(friday)], isNull);
      await repo.setException(saved.id, friday, const PriceException.clear());
      now = (await repo.rulesForService(
        w.photographer,
        service,
      )).firstWhere((r) => r.id == saved.id);
      expect(now.exceptions.containsKey(dayKeyOf(friday)), isFalse);

      await repo.deleteRule(saved.id);
      final gone = await repo.rulesForService(w.photographer, service);
      expect(gone.map((r) => r.id), isNot(contains(saved.id)));
    });

    test('a rule of another provider cannot be changed', () async {
      final repo = (await create()).as(w.studio);
      await expectLater(
        repo.deleteRule(worldRule['id'] as String),
        throwsA(isA<PriceRuleException>()),
      );
    });
  });
}
