import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/http_booking_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/money/http_normalisation_repository.dart';
import 'package:photobooking/data/money/normalisation.dart';

import '../http/mock_api.dart';

Map<String, Object?> _wire(int left, {String? via}) => {
  'freeOrdersLeft': left,
  'freeOrdersTotal': 3,
  'gateActive': left == 0,
  'items': [
    {'code': 'phone_verified', 'met': via != null, 'via': via},
  ],
  'standardisedAt': null,
};

void main() {
  late FakeRealtimeChannel channel;
  setUp(() {
    channel = FakeRealtimeChannel();
    RealtimeChannelHolder.current = channel;
  });
  tearDown(() => RealtimeChannelHolder.current = null);

  test(
    'status reads /v1/me/normalisation and refetches on its topic',
    () async {
      var round = 0;
      final api = MockApi({
        'GET /v1/me/normalisation': (_) =>
            (200, _wire(round++ == 0 ? 3 : 2, via: 'staff')),
      });
      final got = <NormalisationStatus>[];
      final sub = HttpNormalisationRepository(api.api())
          .watchStatus('u1')
          .listen(got.add);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(got.single.freeOrdersLeft, 3);
      expect(got.single.items.single.via, 'staff');
      expect(got.single.standardisedAt, isNull);
      channel.emit(
        const ChangeEvent(topic: 'user:u1:normalisation', kind: 'changed'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(got.last.freeOrdersLeft, 2);
      await sub.cancel();
    },
  );

  test('a body of the wrong shape is a FormatException', () {
    expect(() => NormalisationStatus.fromJson('x'), throwsFormatException);
    expect(
      () => NormalisationStatus.fromJson({'items': []}),
      throwsFormatException,
    );
  });

  Map<String, Object?> proposal(String id, {String status = 'pending'}) => {
    'id': id,
    'code': 'payout_account',
    'status': status,
    'createdAt': '2026-12-18T08:00:00.000Z',
    'decidedAt': null,
    'expiresAt': '2026-12-25T08:00:00.000Z',
    'preview': {
      'bankCode': 'VCB',
      'accountLast4': '6789',
      'holderName': 'NGUYEN VAN A',
    },
  };

  test('proposals read the page and keep only the masked preview', () async {
    final api = MockApi({
      'GET /v1/me/normalisation/proposals': (_) => (
        200,
        {
          'items': [proposal('p1')],
          'next': null,
        },
      ),
    });
    final list = await HttpNormalisationRepository(api.api())
        .watchProposals('u1')
        .first;
    expect(list.single.isPending, isTrue);
    expect(list.single.preview, {
      'bankCode': 'VCB',
      'accountLast4': '6789',
      'holderName': 'NGUYEN VAN A',
    });
  });

  test(
    'confirm sends an Idempotency-Key and reject posts without one',
    () async {
      final api = MockApi({
        'POST /v1/me/normalisation/proposals/p1/confirm': (r) {
          expect(r.headers['idempotency-key'], 'key-1');
          return (200, proposal('p1', status: 'confirmed'));
        },
        'POST /v1/me/normalisation/proposals/p2/reject': (r) =>
            (200, proposal('p2', status: 'rejected')),
      });
      final repo = HttpNormalisationRepository(api.api());
      final c = await repo.confirm('p1', idempotencyKey: 'key-1');
      expect(c.status, NormalisationProposalStatus.confirmed);
      final r = await repo.reject('p2');
      expect(r.status, NormalisationProposalStatus.rejected);
      expect(api.calls, [
        'POST /v1/me/normalisation/proposals/p1/confirm',
        'POST /v1/me/normalisation/proposals/p2/reject',
      ]);
    },
  );

  test('confirm and reject map the refusals to typed errors', () async {
    final api = MockApi({
      'POST /v1/me/normalisation/proposals/old/confirm': (_) =>
          (403, apiError('not_eligible')),
      'POST /v1/me/normalisation/proposals/gone/reject': (_) =>
          (404, apiError('not_found')),
      'POST /v1/me/normalisation/proposals/busy/confirm': (_) =>
          (409, apiError('conflict')),
    });
    final repo = HttpNormalisationRepository(api.api());
    Matcher fails(NormalisationError e) => throwsA(
      isA<NormalisationException>().having((x) => x.error, 'error', e),
    );
    await expectLater(
      repo.confirm('old', idempotencyKey: 'k'),
      fails(NormalisationError.notEligible),
    );
    await expectLater(repo.reject('gone'), fails(NormalisationError.notFound));
    await expectLater(
      repo.confirm('busy', idempotencyKey: 'k'),
      fails(NormalisationError.conflict),
    );
  });

  test('normalisation_required maps to the typed exception', () async {
    final api = MockApi({
      'POST /v1/bookings': (_) => (422, apiError('normalisation_required')),
    });
    final repo = HttpBookingRepository(api.api(), channel: channel);
    Object? caught;
    try {
      await repo.createBooking(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-12-30',
        start: '09:00',
        place: const BookingPlace(name: 'Hồ Gươm'),
      );
    } on Object catch (e) {
      caught = e;
    }
    expect(caught, isA<BookingException>());
    expect(bookingErrorOf(caught!), BookingErrorCode.normalisationRequired);
    expect(
      const InstantError('normalisation_required').kind,
      InstantErrorKind.normalisationRequired,
    );
  });
}
