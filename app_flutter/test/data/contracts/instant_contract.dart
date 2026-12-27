// test/data/contracts/instant_contract.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_repository.dart';

import 'contract_world.dart';

/// The `instant` block of `contract-world.json` (#57): the price list and the
/// customer's cancelled request. Nothing searching or assigned is seeded (it
/// would start the live clock).
class InstantContractWorld {
  InstantContractWorld._(this._j);

  static InstantContractWorld load() => InstantContractWorld._(
    (jsonDecode(File(contractWorldPath).readAsStringSync())
            as Map<String, dynamic>)['instant']
        as Map<String, dynamic>,
  );

  final Map<String, dynamic> _j;

  String get photographer => _j['photographer'] as String;
  Map<String, dynamic> get config => _j['config'] as Map<String, dynamic>;
  Map<String, dynamic> get cancelled =>
      _j['cancelled'] as Map<String, dynamic>;
  String get cancelledId => cancelled['requestId'] as String;
  List<Map<String, dynamic>> get packages =>
      (config['packages'] as List).cast<Map<String, dynamic>>();
}

/// [as] gives the repository acting as one user.
class InstantHarness {
  const InstantHarness({required this.as});
  final InstantRepository Function(String uid) as;
}

/// Reads the seeded world, and one round trip creates and cancels a request of
/// its own (leaving none active), so it can run any number of times. Runs on the HTTP adapter (`--tags selfhosted`); the fake
/// repository has no server to agree with.
void instantRepositoryContract(
  String name,
  Future<InstantHarness> Function(InstantContractWorld world) make,
) {
  group('$name InstantRepository contract', () {
    final world = InstantContractWorld.load();
    final customer = ContactWorld.load().customer;

    test('config is the seeded price list and city names', () async {
      final h = await make(world);
      final cfg = await h.as(customer).config();
      expect(cfg.enabled, isTrue);
      expect(cfg.priceListVersion, world.config['priceListVersion']);
      expect(cfg.platformFeeBp, world.config['platformFeeBp']);
      expect(cfg.packages, hasLength(3));
      expect(cfg.packages.map((p) => p.code), [
        for (final p in world.packages) p['code'],
      ]);
      expect(cfg.packages.map((p) => p.priceVnd), [
        for (final p in world.packages) p['priceVnd'],
      ]);
      expect(cfg.cityNames, [
        for (final c in (world.config['cities'] as List)) (c as Map)['name'],
      ]);
    });

    test('the cancelled request reads for its customer, not for a stranger', () async {
      final h = await make(world);
      final r = await h.as(customer).watchRequest(world.cancelledId).first;
      expect(r, isNotNull);
      expect(r!.status, InstantStatus.cancelledByCustomer);
      expect(r.packageCode, world.cancelled['packageCode']);
      expect(r.genre.code, world.cancelled['genre']);
      expect(r.areaLabel, world.cancelled['areaLabel']);
      expect(r.cancelRule, InstantCancelRule.fullRefund);
      expect(r.refundPercent, 100);
      expect(r.photographerId, isNull);
      expect(r.payMethod, isNotNull);

      final stranger = await h
          .as(world.photographer)
          .watchRequest(world.cancelledId)
          .first;
      expect(stranger, isNull);
    });

    test('a customer has no active request or pending offers; a photographer no job', () async {
      final h = await make(world);
      expect(await h.as(customer).myActiveRequestId(), isNull);
      expect(await h.as(world.photographer).watchMyActiveJob().first, isNull);
      expect(await h.as(world.photographer).watchPendingOffers().first, isEmpty);
    });

    test('a dry run of Live Shutter writes nothing and answers the reasons', () async {
      final h = await make(world);
      final repo = h.as(world.photographer);
      final before = await repo.watchPresence().first;
      final reasons = await repo.setLiveShutter(
        online: true,
        dryRun: true,
        location: (lat: 10.7769, lng: 106.7009, accuracyM: 20),
      );
      expect(reasons, everyElement(isA<LiveShutterReason>()));
      expect((await repo.watchPresence().first)?.online, before?.online);
    });

    test('write round trip: the customer creates a request and cancels it', () async {
      final h = await make(world);
      final repo = h.as(customer);
      // The case leaves nothing active: an earlier active request would make
      // the create `conflict`.
      expect(await repo.myActiveRequestId(), isNull);
      final pkg = world.packages.first;
      final (requestId: id, :discountVnd) = await repo.createRequest(
        packageCode: pkg['code'] as String,
        genre: InstantGenre.portrait,
        lat: 10.7769,
        lng: 106.7009,
        meetPointName: 'Công viên Tao Đàn',
      );
      expect(id, isNotEmpty);
      expect(discountVnd, greaterThanOrEqualTo(0));
      expect(await repo.myActiveRequestId(), id);
      final created = await repo.watchRequest(id).first;
      expect(created?.status, InstantStatus.choosing);
      expect(created?.amountVnd, pkg['priceVnd']);

      // Before any assignment the request is unpaid: the quote is the plain
      // `unpaid` rule with nothing to refund (the server's, not the app's).
      final quote = await repo.cancel(id, dryRun: true);
      expect(quote.rule, InstantCancelRule.unpaid);
      expect(quote.refundVnd, 0);
      expect(quote.amountVnd, 0);
      final done = await repo.cancel(id, dryRun: false, expected: quote);
      expect(done.rule, quote.rule);
      expect(done.refundVnd, 0);
      final after = await repo.watchRequest(id).first;
      expect(after?.status, InstantStatus.cancelledByCustomer);
      expect(await repo.myActiveRequestId(), isNull);
    });

    test('a request nobody can read is null, an unknown id too', () async {
      final h = await make(world);
      expect(await h.as(customer).watchRequest('ctr_instant_missing').first, isNull);
    });
  });
}
