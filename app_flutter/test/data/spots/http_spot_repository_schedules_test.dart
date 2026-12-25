// test/data/spots/http_spot_repository_schedules_test.dart
//
// Task 20 of be#54: the spot-schedule, offer, resident and entry-event methods
// of HttpSpotRepository over mock_api.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_repository.dart';
import 'package:photobooking/data/spots/spot_rules.dart';

import '../http/mock_api.dart';
import '../http/studio_cluster_samples.dart';

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpSpotRepository make(MockApi mock) =>
      HttpSpotRepository(mock.api(), channel: channel);
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('openSchedulesAt and openOffersAt ask open=1 and drop unreadable rows', () async {
    final mock = MockApi({
      'GET /v1/spots/s1/schedules': (r) {
        expect(r.url.queryParameters, {'open': '1'});
        return (200, {'items': [scheduleJson(), {'id': 'broken'}]});
      },
      'GET /v1/spots/s1/slot-offers': (r) {
        expect(r.url.queryParameters, {'open': '1'});
        return (200, {'items': [slotOfferJson()]});
      },
    });
    final repo = make(mock);
    expect((await repo.openSchedulesAt('s1')).single.id, 'sc1');
    expect((await repo.openOffersAt('s1')).single.id, 'of1');
  });

  test('schedule, offer and spotDay read one row; not_found is null', () async {
    final mock = MockApi({
      'GET /v1/spot-schedules/sc1': (_) => (200, scheduleJson()),
      'GET /v1/slot-offers/of1': (_) => (200, slotOfferJson()),
      'GET /v1/spot-schedules/sc1/days/2026-12-12': (_) => (200, spotDayJson()),
    });
    final repo = make(mock);
    expect((await repo.schedule('sc1'))?.spotId, 's1');
    expect(await repo.schedule('gone'), isNull);
    expect((await repo.offer('of1'))?.name, 'Gói 30 phút');
    expect(await repo.offer('gone'), isNull);
    expect((await repo.spotDay('sc1', '2026-12-12'))?.taken.length, 2);
    expect(await repo.spotDay('sc1', '2026-12-13'), isNull);
  });

  test('watchMine lists mine=1 open schedules and follows user:<uid>:spot_schedules', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/spot-schedules': (r) {
        round++;
        expect(r.url.queryParameters, {'mine': '1'});
        return (
          200,
          {
            'items': [
              scheduleJson(status: 'cancelled', id: 'x'),
              scheduleJson(),
              if (round > 1) scheduleJson(id: 'sc2'),
            ],
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchMine('an')
        .listen((l) => seen.add([for (final s in l) s.id]));
    await settle();
    expect(seen.single, ['sc1']);
    expect(channel.listenersFor('user:an:spot_schedules'), 1);
    channel.emit(const ChangeEvent(topic: 'user:an:spot_schedules', kind: 'changed'));
    await settle();
    expect(seen.last, ['sc1', 'sc2']);
    await sub.cancel();
  });

  test('watchMyOffers lists open offers on user:<uid>:slot_offers', () async {
    final mock = MockApi({
      'GET /v1/slot-offers': (r) {
        expect(r.url.queryParameters, {'mine': '1'});
        return (200, {'items': [slotOfferJson(), slotOfferJson(id: 'z', status: 'closed')]});
      },
    });
    final repo = make(mock);
    final sub = repo.watchMyOffers('an').listen((_) {});
    await settle();
    expect(channel.listenersFor('user:an:slot_offers'), 1);
    expect((await repo.watchMyOffers('an').first).map((o) => o.id), ['of1']);
    await sub.cancel();
  });

  test('watchResidents follows spot:<id>:residents', () async {
    final mock = MockApi({
      'GET /v1/spots/s1/residents': (_) => (200, {'items': [residentJson()]}),
    });
    final repo = make(mock);
    final sub = repo.watchResidents('s1').listen((_) {});
    await settle();
    expect(channel.listenersFor('spot:s1:residents'), 1);
    expect((await repo.watchResidents('s1').first).single.providerId, 'an');
    await sub.cancel();
  });

  test('watchEntryEvent follows spot:<id>:entry_event; only open or full is on sale; not_found is null', () async {
    final mock = MockApi({
      'GET /v1/spots/s1/entry-event': (_) => (200, entryEventJson()),
      'GET /v1/spots/s2/entry-event': (_) =>
          (200, entryEventJson(extra: {'status': 'closed'})),
    });
    final repo = make(mock);
    final e = await repo.watchEntryEvent('s1').first;
    expect(e?.status, EventStatus.open);
    expect(e?.spotId, 's1');
    expect(await repo.watchEntryEvent('s2').first, isNull);
    expect(await repo.watchEntryEvent('s3').first, isNull);
    final sub = repo.watchEntryEvent('s1').listen((_) {});
    await settle();
    expect(channel.listenersFor('spot:s1:entry_event'), 1);
    await sub.cancel();
  });

  test('saveSchedule posts the input with an Idempotency-Key and returns addedDays', () async {
    final mock = MockApi({
      'POST /v1/spot-schedules': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect(jsonDecode(r.body), {
          'spotId': 's1',
          'days': ['2026-12-12', '2026-12-13'],
          'window': {'start': '06:00', 'end': '09:00'},
          'serviceIds': ['svc1'],
          'assigneeId': 'mem',
        });
        return (200, {'scheduleId': 'sc1', 'addedDays': ['2026-12-12']});
      },
    });
    final r = await make(mock).saveSchedule(
      const SpotScheduleInput(
        spotId: 's1',
        days: ['2026-12-12', '2026-12-13'],
        window: SpotWindow(start: '06:00', end: '09:00'),
        serviceIds: ['svc1'],
        assigneeId: 'mem',
      ),
    );
    expect(r.scheduleId, 'sc1');
    expect(r.addedDays, ['2026-12-12']);
  });

  test('cancelSchedule, saveOffer and closeOffer call their routes', () async {
    final mock = MockApi({
      'DELETE /v1/spot-schedules/sc1': (_) => (204, null),
      'POST /v1/slot-offers': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect((jsonDecode(r.body) as Map)['scheduleId'], 'sc1');
        return (200, {'offerId': 'of1'});
      },
      'POST /v1/slot-offers/of1/close': (_) => (204, null),
    });
    final repo = make(mock);
    await repo.cancelSchedule('sc1');
    expect(
      await repo.saveOffer(
        const SlotOfferInput(
          scheduleId: 'sc1',
          name: 'Gói',
          price: 400000,
          slotMinutes: 30,
          gapMinutes: 10,
          photoCount: 20,
          editedCount: 5,
          deliveryDays: 3,
        ),
      ),
      'of1',
    );
    await repo.closeOffer('of1');
    expect(mock.calls.length, 3);
  });

  test('day_conflict carries the days and reasons; schedule_has_bookings the counts', () async {
    final conflict = MockApi({
      'POST /v1/spot-schedules': (_) => (
        409,
        {
          ...apiError('day_conflict'),
          'details': {
            'field': 'days',
            'days': [
              {'day': '2026-12-12', 'reason': 'off'},
              {'day': '2026-12-13', 'reason': 'full'},
            ],
          },
        },
      ),
    });
    const input = SpotScheduleInput(
      spotId: 's1',
      days: ['2026-12-12'],
      window: SpotWindow(start: '06:00', end: '09:00'),
      serviceIds: ['svc1'],
    );
    try {
      await make(conflict).saveSchedule(input);
      fail('no error');
    } on SpotError catch (e) {
      expect(e.code, SpotErrorCode.dayConflict);
      expect(e.field, 'days');
      expect(e.conflicts, {
        '2026-12-12': SpotDayConflictReason.off,
        '2026-12-13': SpotDayConflictReason.full,
      });
    }
    final bookings = MockApi({
      'DELETE /v1/spot-schedules/sc1': (_) => (
        409,
        {
          ...apiError('schedule_has_bookings'),
          'details': {
            'days': [
              {'day': '2026-12-12', 'count': 2},
            ],
          },
        },
      ),
    });
    try {
      await make(bookings).cancelSchedule('sc1');
      fail('no error');
    } on SpotError catch (e) {
      expect(e.code, SpotErrorCode.scheduleHasBookings);
      expect(e.bookingCounts, {'2026-12-12': 2});
    }
  });

  test('other codes: limit_exceeded, schedule_limit, spot_archived, network', () async {
    for (final (code, expected) in [
      ('limit_exceeded', SpotErrorCode.limitExceeded),
      ('schedule_limit', SpotErrorCode.scheduleLimit),
      ('spot_archived', SpotErrorCode.spotArchived),
      ('permission_denied', SpotErrorCode.permissionDenied),
    ]) {
      final mock = MockApi({
        'POST /v1/slot-offers/of1/close': (_) => (409, apiError(code)),
      });
      await expectLater(
        make(mock).closeOffer('of1'),
        throwsA(isA<SpotError>().having((e) => e.code, 'code', expected)),
      );
    }
    final down = MockApi({
      'POST /v1/slot-offers/of1/close': (_) => throw http.ClientException('x'),
    });
    await expectLater(
      make(down).closeOffer('of1'),
      throwsA(isA<SpotError>().having((e) => e.code, 'code', SpotErrorCode.network)),
    );
  });
}
