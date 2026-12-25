// test/data/passes/http_pass_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/passes/http_pass_repository.dart';
import 'package:photobooking/data/passes/pass_repository.dart';

import '../http/mock_api.dart';

Map<String, Object?> _view(String code) => {
  'code': code,
  'day': '2026-12-12',
  'bookingId': null,
  'eventId': 'e1',
  'registrationIds': ['r1'],
  'createdAt': '2026-11-01T00:00:00.000Z',
};

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpPassRepository make(MockApi mock) =>
      HttpPassRepository(mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchBookingPass reads the code, null before the payment, and refetches on booking:<id>', () async {
    var paid = false;
    final mock = MockApi({
      'GET /v1/bookings/b1/pass': (_) =>
          paid ? (200, _view('K8M2P4R7')) : (404, apiError('not_found')),
    });
    final seen = <String?>[];
    final sub = make(mock).watchBookingPass('b1').listen(seen.add);
    await settle();
    expect(seen, [null]);
    expect(channel.listenersFor('booking:b1'), 1);
    paid = true;
    channel.emit(const ChangeEvent(topic: 'booking:b1', kind: 'changed'));
    await settle();
    expect(seen, [null, 'K8M2P4R7']);
    await sub.cancel();
  });

  test('watchRegistrationPass reads the holder pass and listens to event_registration:<id>', () async {
    final mock = MockApi({
      'GET /v1/events/e1/registrations/r1/pass': (_) => (200, _view('K8M2P4R7')),
      'GET /v1/events/e1/registrations/r2/pass': (_) => (404, apiError('not_found')),
    });
    final repo = make(mock);
    expect(await repo.watchRegistrationPass('e1', 'r1').first, 'K8M2P4R7');
    expect(await repo.watchRegistrationPass('e1', 'r2').first, isNull);
    final sub = repo.watchRegistrationPass('e1', 'r1').listen((_) {});
    expect(channel.listenersFor('event_registration:r1'), 1);
    await sub.cancel();
  });

  test('an id that cannot be a path segment is no pass and calls nothing', () async {
    final mock = MockApi();
    final repo = make(mock);
    expect(await repo.watchBookingPass('').first, isNull);
    expect(await repo.watchRegistrationPass('e/1', 'r1').first, isNull);
    expect(mock.requests, isEmpty);
  });

  test('a refused read is a PassError on the stream', () async {
    final mock = MockApi({
      'GET /v1/bookings/b1/pass': (_) => (403, apiError('permission_denied')),
    });
    await expectLater(
      make(mock).watchBookingPass('b1'),
      emitsError(
        isA<PassError>().having((e) => e.code, 'code', PassErrorCode.permissionDenied),
      ),
    );
  });

  test('scan posts the normalised code with an Idempotency-Key and returns the result', () async {
    final mock = MockApi({
      'POST /v1/passes/scan': (r) {
        expect(r.headers['idempotency-key'], isNotNull);
        expect(jsonDecode(r.body), {'code': 'K8M2P4R7'});
        return (
          200,
          {
            'booking': null,
            'registrations': [
              {'id': 'r1', 'eventTitle': 'Vé', 'quantity': 2, 'kind': 'entry'},
            ],
            'waived': null,
            'todayCount': 2,
          },
        );
      },
    });
    final r = await make(mock).scan('ve-k8m2-p4r7');
    expect(r.gateCount, 2);
    expect(r.todayCount, 2);
  });

  test('a refused scan is a PassError with the details of the refusal', () async {
    Future<PassError> failWith(int status, String code, {Map<String, Object?>? details}) async {
      final mock = MockApi({
        'POST /v1/passes/scan': (_) => (status, {...apiError(code), 'details': ?details}),
      });
      try {
        await make(mock).scan('K8M2P4R7');
      } catch (e) {
        return passErrorOf(e);
      }
      throw StateError('no error');
    }

    final day = await failWith(422, 'wrong_day', details: {'day': '2026-12-12'});
    expect(day.code, PassErrorCode.wrongDay);
    expect(day.day, '2026-12-12');
    final early = await failWith(422, 'too_early', details: {'opensAt': '2026-12-12T00:00:00.000Z'});
    expect(early.code, PassErrorCode.tooEarly);
    expect(early.opensAt, DateTime.utc(2026, 12, 12));
    final again = await failWith(409, 'already_checked_in', details: {'at': '2026-12-12T01:00:00.000Z'});
    expect(again.code, PassErrorCode.alreadyCheckedIn);
    expect(again.at, DateTime.utc(2026, 12, 12, 1));
    expect((await failWith(403, 'not_your_pass')).code, PassErrorCode.notYourPass);
    expect((await failWith(409, 'refunded')).code, PassErrorCode.refunded);
    expect((await failWith(404, 'not_found')).code, PassErrorCode.notFound);
    expect((await failWith(429, 'limit_exceeded')).code, PassErrorCode.limitExceeded);
    expect((await failWith(409, 'a_future_code')).code, PassErrorCode.unknown);
  });

  test('a dropped connection is PassErrorCode.network', () async {
    final mock = MockApi({
      'POST /v1/passes/scan': (_) => throw http.ClientException('down'),
    });
    await expectLater(
      make(mock).scan('K8M2P4R7'),
      throwsA(isA<PassError>().having((e) => e.code, 'code', PassErrorCode.network)),
    );
  });
}
