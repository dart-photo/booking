// test/data/contracts/pass_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/passes/pass_repository.dart';

import 'booking_contract_world.dart';

/// [gateOpenToday] is whether the world's entry day is today at the gate, so
/// a scan of its pass lets the holder in; the Fake answers either way.
class PassHarness {
  const PassHarness({required this.as, required this.gateOpenToday});
  final PassRepository Function(String uid) as;
  final bool gateOpenToday;
}

/// The entry pass of the contract world (ticket `ctr_reg_entry`, code
/// `K8M2P4R7`, visit day 2026-12-12). A scan changes the world: seed again
/// before another run.
void passRepositoryContract(
  String label,
  Future<PassHarness> Function() create,
) {
  group('$label PassRepository contract', () {
    final w = BookingContractWorld.load();
    final entry = w.entry;
    final eventId = entry['eventId'] as String;
    final regId = entry['registrationId'] as String;
    final code = entry['passCode'] as String;

    test('watchRegistrationPass gives the holder the pass code', () async {
      final h = await create();
      expect(
        await h.as(w.customer).watchRegistrationPass(eventId, regId).first,
        code,
      );
    });

    test('watchBookingPass is null for a booking without a pass', () async {
      final h = await create();
      expect(
        await h.as(w.customer).watchBookingPass(w.draftBooking).first,
        isNull,
      );
    });

    test('scan of an unknown code throws PassError(notFound)', () async {
      final h = await create();
      await expectLater(
        h.as(w.organizer).scan('ZZZZ-ZZZZ'),
        throwsA(
          isA<PassError>().having((e) => e.code, 'code', PassErrorCode.notFound),
        ),
      );
    });

    test('scan returns ScanResult', () async {
      final h = await create();
      final scanner = h.as(w.organizer);
      if (!h.gateOpenToday) {
        // The server answers by its own clock: off the visit day the pass is
        // refused with that day.
        await expectLater(
          scanner.scan(code),
          throwsA(
            isA<PassError>()
                .having((e) => e.code, 'code', PassErrorCode.wrongDay)
                .having((e) => e.day, 'day', entry['visitDay']),
          ),
        );
        return;
      }
      final r = await scanner.scan(code);
      expect(r.registrations.map((x) => x.id), [regId]);
      expect(r.registrations.single.kind, ScanKind.entry);
      expect(r.gateCount, entry['adults']);
      expect(r.todayCount, isNotNull);
    });
  });
}
