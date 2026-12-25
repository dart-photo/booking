// test/data/contracts/addon_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/addons/addon_repository.dart';
import 'package:photobooking/data/addons/service_addon.dart';

import 'booking_contract_world.dart';

class AddonHarness {
  const AddonHarness({required this.as});
  final AddonRepository Function(String uid) as;
}

/// The owner's add-ons of the contract world; the save case adds one and
/// deletes it again, so the world is unchanged.
void addonRepositoryContract(
  String label,
  Future<AddonHarness> Function() create,
) {
  group('$label AddonRepository contract', () {
    final w = BookingContractWorld.load();
    int order(Map<String, dynamic> a) => w.kindOf(a['id'] as String).index;
    List<String> worldIds(String provider) =>
        ([...w.addonsOf(provider)]..sort((a, b) {
              final k = order(a).compareTo(order(b));
              return k != 0
                  ? k
                  : (a['id'] as String).compareTo(b['id'] as String);
            }))
            .map((a) => a['id'] as String)
            .toList();

    test('activeFor lists the active add-ons of a provider, kind then id', () async {
      final repo = (await create()).as(w.customer);
      final list = await repo.activeFor(w.photographer);
      expect([for (final a in list) a.id], worldIds(w.photographer));
      for (final a in list) {
        final src = w.addon(a.id);
        expect(a.providerId, w.photographer);
        expect(a.name, src['name']);
        expect(a.price, src['price']);
        expect(a.unit.code, src['unit']);
        expect(a.maxQty, src['maxQty']);
        expect(a.serviceIds, src['serviceIds']);
        expect(a.active, isTrue);
      }
      final car = list.firstWhere((a) => a.id == 'ctr_addon_car');
      expect(car.appliesTo(w.service.id), isTrue);
      expect(car.appliesTo(w.services.last.id), isFalse);
    });

    test('watchMine lists the owner add-ons and no one else', () async {
      final h = await create();
      final mine = await h.as(w.photographer).watchMine(w.photographer).first;
      expect([for (final a in mine) a.id], worldIds(w.photographer));
      final studio = await h.as(w.studio).watchMine(w.studio).first;
      expect([for (final a in studio) a.id], ['ctr_addon_outfit']);
    });

    test('save creates an add-on, watchMine shows it, delete removes it', () async {
      final repo = (await create()).as(w.photographer);
      final id = await repo.save(
        const AddonInput(
          kind: AddonKind.other,
          name: 'Album ảnh in',
          price: 150000,
          unit: AddonUnit.perBooking,
        ),
      );
      final after = await repo.watchMine(w.photographer).first;
      final saved = after.firstWhere((a) => a.id == id);
      expect(saved.name, 'Album ảnh in');
      expect(saved.price, 150000);
      expect(saved.unit, AddonUnit.perBooking);
      expect(saved.maxQty, 1);
      expect(saved.active, isTrue);

      final edited = await repo.save(
        const AddonInput(
          kind: AddonKind.other,
          name: 'Album ảnh in 20x30',
          price: 200000,
          unit: AddonUnit.perBooking,
        ),
        addonId: id,
      );
      expect(edited, id);
      final renamed = (await repo.watchMine(w.photographer).first).firstWhere(
        (a) => a.id == id,
      );
      expect(renamed.name, 'Album ảnh in 20x30');
      expect(renamed.price, 200000);

      await repo.delete(id);
      final gone = await repo.watchMine(w.photographer).first;
      expect(gone.map((a) => a.id), isNot(contains(id)));
    });
  });
}
