// test/data/addons/http_addon_repository_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, DebugPrintCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/addons/addon_repository.dart';
import 'package:photobooking/data/addons/http_addon_repository.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

import '../http/mock_api.dart';

Map<String, Object?> _addon(
  String id,
  String kind, {
  bool active = true,
  String provider = 'p1',
}) => {
  'id': id,
  'providerId': provider,
  'kind': kind,
  'name': 'Add-on $id',
  'price': 100000,
  'unit': 'per_item',
  'maxQty': 3,
  'serviceIds': <String>[],
  'active': active,
  'createdAt': '2026-10-01T00:00:00.000Z',
  'updatedAt': '2026-10-01T00:00:00.000Z',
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

  HttpAddonRepository make(MockApi mock) =>
      HttpAddonRepository(mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('activeFor lists the provider add-ons sorted by kind then id, rows it cannot read left out', () async {
    final mock = MockApi({
      'GET /v1/photographers/p1/addons': (_) => (
        200,
        {
          'items': [
            _addon('b', 'retouch'),
            _addon('z', 'makeup'),
            _addon('a', 'retouch'),
            {'id': 'broken'},
          ],
        },
      ),
    });
    final list = await make(mock).activeFor('p1');
    expect(list.map((a) => a.id), ['z', 'a', 'b']);
    expect(list.first.kind, AddonKind.makeup);
    expect(logs.single, contains('addons'));
    expect(logs.single, contains('broken'));
    expect(logs.single, contains('malformed'));
  });

  test('watchMine reads /v1/addons and refetches on user:<uid>:addons', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/addons': (_) {
        round++;
        return (
          200,
          {
            'items': [
              _addon('a1', 'makeup'),
              if (round > 1) _addon('a2', 'outfit', active: false),
            ],
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchMine('p1')
        .listen((l) => seen.add([for (final a in l) a.id]));
    await settle();
    expect(seen.single, ['a1']);
    expect(channel.listenersFor('user:p1:addons'), 1);
    channel.emit(const ChangeEvent(topic: 'user:p1:addons', kind: 'changed'));
    await settle();
    expect(seen.last, ['a1', 'a2']);
    await sub.cancel();
  });

  test('save posts the payload with an Idempotency-Key and returns the id', () async {
    final mock = MockApi({
      'POST /v1/addons': (r) {
        expect(r.headers['idempotency-key'], isNotNull);
        expect(jsonDecode(r.body), {
          'addonId': 'a1',
          'kind': 'makeup',
          'name': 'Trang điểm',
          'price': 800000,
          'unit': 'per_person',
          'maxQty': 4,
          'serviceIds': ['s1'],
          'active': true,
        });
        return (200, {'addonId': 'a1'});
      },
    });
    final id = await make(mock).save(
      const AddonInput(
        kind: AddonKind.makeup,
        name: ' Trang điểm ',
        price: 800000,
        unit: AddonUnit.perPerson,
        maxQty: 4,
        choosePackages: true,
        serviceIds: ['s1'],
      ),
      addonId: 'a1',
    );
    expect(id, 'a1');
  });

  test('delete calls DELETE /v1/addons/{id}', () async {
    final mock = MockApi({'DELETE /v1/addons/a1': (_) => (200, {'deleted': true})});
    await make(mock).delete('a1');
    expect(mock.calls, ['DELETE /v1/addons/a1']);
  });

  test('server codes map to AddonError, with the field', () async {
    Future<AddonError> failWith(String code, {Map<String, Object?>? details}) async {
      final mock = MockApi({
        'POST /v1/addons': (_) => (422, {...apiError(code), 'details': ?details}),
      });
      try {
        await make(mock).save(
          const AddonInput(
            kind: AddonKind.other,
            name: 'x y',
            price: 10000,
            unit: AddonUnit.perBooking,
          ),
        );
      } catch (e) {
        return addonErrorOf(e);
      }
      throw StateError('no error');
    }

    final leak = await failWith('contact_leak', details: {'field': 'name'});
    expect(leak.code, AddonErrorCode.contactLeak);
    expect(leak.field, 'name');
    expect((await failWith('addon_limit')).code, AddonErrorCode.addonLimit);
    final bad = await failWith('invalid_argument', details: {'field': 'price'});
    expect(bad.code, AddonErrorCode.invalidArgument);
    expect(bad.field, 'price');
    expect((await failWith('a_future_code')).code, AddonErrorCode.unknown);
  });

  test('a dropped connection is AddonErrorCode.network', () async {
    final mock = MockApi({
      'DELETE /v1/addons/a1': (_) => throw http.ClientException('down'),
    });
    await expectLater(
      make(mock).delete('a1'),
      throwsA(
        isA<AddonException>().having(
          (e) => addonErrorOf(e).code,
          'code',
          AddonErrorCode.network,
        ),
      ),
    );
  });
}
