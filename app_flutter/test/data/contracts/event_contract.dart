// test/data/contracts/event_contract.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_registration.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/media/image_picker_port.dart';

import 'contract_world.dart';

/// [as] gives the repository acting as one user; [pay] settles the payment of
/// a held ticket the way the stack's fake gateway does (the Fake marks it paid
/// for the next `checkTicketPayment`); [image] is a real cover for the stack.
class EventHarness {
  const EventHarness({
    required this.as,
    required this.pay,
    required this.image,
  });
  final EventRepository Function(String uid) as;
  final Future<void> Function(String uid, String paymentId) pay;
  final PickedImage image;
}

final _random = Random();

/// A host publishes an event on a day of its own: the host's availability is
/// booked per day, so two events never share one. The first day is random; a
/// refused publish (`day_taken`: an earlier run on the same database holds
/// it) moves the event to the next day, up to 60 days on, so repeated runs
/// without a new seed do not fail. Returns the event id. Free unless [price]
/// is set.
Future<String> publishOwnEvent(
  EventRepository host,
  EventWorld world,
  PickedImage cover, {
  int price = 0,
  int capacity = 10,
}) async {
  final now = DateTime.now().toUtc();
  final first = 20 + _random.nextInt(300);
  final id = newUlid();
  final url = await host.uploadCover(id, cover);
  for (var attempt = 0; attempt < 60; attempt++) {
    // 09:00 to 12:00 in Việt Nam (UTC+7), on one local day.
    final start = DateTime.utc(now.year, now.month, now.day, 2)
        .add(Duration(days: first + attempt));
    final saved = await host.saveDraft(
      EventDraft(
        eventId: id,
        title: 'Buổi chụp thử ${id.substring(id.length - 6)}',
        type: EventType.photoWalk,
        description: 'Đi bộ chụp ảnh cùng nhau.',
        coverUrl: url,
        coverPath: host.coverPathOf(url),
        startsAt: start,
        endsAt: start.add(const Duration(hours: 3)),
        place: const EventPlace(
          name: 'Hồ Gươm',
          lat: 21.0285,
          lng: 105.8542,
          meetingPoint: 'Cổng đền Ngọc Sơn',
          areaId: 'hn',
        ),
        capacity: capacity,
        priceVnd: price,
        spotDecided: true,
        venue: EventVenue(
          kind: VenueKind.publicPlace,
          commitmentAt: now.subtract(const Duration(minutes: 5)),
          termsVersion: organizerTermsVersion,
        ),
      ),
    );
    expect(saved.eventId, id);
    try {
      await host.publish(id);
      return id;
    } on EventError catch (e) {
      if (e.code != 'day_taken') rethrow;
    }
  }
  fail('no free day for the host in 60 days');
}

Future<List<String>> _listedIds(EventRepository repo) async {
  final ids = <String>[];
  String? cursor;
  var pages = 0;
  do {
    final page = await repo.list(
      type: EventType.photoWalk,
      freeOnly: true,
      from: DateTime.now().toUtc(),
      cursor: cursor,
      limit: 50,
    );
    ids.addAll([for (final e in page.events) e.id]);
    cursor = page.nextCursor;
  } while (cursor != null && ++pages < 40);
  return ids;
}

/// Each case that needs an event publishes its own, so a run leaves the seeded
/// ones as they were (the paid ticket case buys and cancels on the seeded
/// priced event): no new seed before another run.
void eventRepositoryContract(
  String name,
  Future<EventHarness> Function(EventWorld world) make,
) {
  group('$name EventRepository contract', () {
    final world = EventWorld.load();

    test('a host saves, publishes and sees the event in watchMine; a stranger sees it in list', () async {
      final h = await make(world);
      final host = h.as(world.host);
      final id = await publishOwnEvent(host, world, h.image);

      final mine = await host.watchMine().first;
      final row = mine.where((e) => e.id == id).singleOrNull;
      expect(row, isNotNull);
      expect(row!.status, EventStatus.open);
      expect(row.isFree, isTrue);
      expect(row.hostId, world.host);

      final stranger = h.as(world.otherCustomer);
      expect(await _listedIds(stranger), contains(id));
      final seen = await stranger.watchEvent(id).first;
      expect(seen, isNotNull);
      expect(seen!.summary.status, EventStatus.open);
      expect(seen.summary.capacity, 10);
    });

    test('registering a free event makes the ticket paid; the seat count drops on watchEvent', () async {
      final h = await make(world);
      final id = await publishOwnEvent(h.as(world.host), world, h.image);
      final repo = h.as(world.customer);
      final before = (await repo.watchEvent(id).first)!.summary;
      expect(before.seatsLeft, 10);

      final outcome = await repo.register(id, quantity: 1, name: 'Lan Anh');
      expect(outcome.status, RegistrationStatus.paid);
      expect(outcome.instructions, isNull);

      final ticket = await repo.watchMyRegistration(id).first;
      expect(ticket, isNotNull);
      expect(ticket!.id, outcome.registrationId);
      expect(ticket.status, RegistrationStatus.paid);
      expect(ticket.amount, 0);
      expect(ticket.contactEligible, isFalse);
      final after = (await repo.watchEvent(id).first)!.summary;
      expect(after.seatsLeft, 9);
    });

    test('cancelling a paid ticket early shows refundPercent 100', () async {
      final h = await make(world);
      final repo = h.as(world.customer);
      final eventId = world.paid.id;

      // A priced event needs the method it is paid by.
      final outcome = await repo.register(
        eventId,
        quantity: 1,
        name: 'Lan Anh',
        method: PayMethod.bankQr,
      );
      expect(outcome.status, RegistrationStatus.held);
      final paymentId = outcome.paymentId;
      expect(paymentId, isNotNull);
      await h.pay(world.customer, paymentId!);
      final checked = await repo.checkTicketPayment(
        eventId,
        outcome.registrationId,
      );
      expect(checked.paid, isTrue);
      expect(checked.status, RegistrationStatus.paid);

      final cancelled = await repo.cancelRegistration(
        eventId,
        outcome.registrationId,
      );
      expect(cancelled.refundPercent, 100);
      final ticket = await repo.watchMyRegistration(eventId).first;
      expect(ticket!.id, outcome.registrationId);
      expect(ticket.refundPercent, 100);
      expect(ticket.isActive, isFalse);
    });

    test('a stranger cannot read a draft', () async {
      final h = await make(world);
      final draftId = world.draftInvitation.id;

      expect(await h.as(world.customer).watchEvent(draftId).first, isNull);
      final asHost = await h.as(world.host).watchEvent(draftId).first;
      expect(asHost, isNotNull);
      expect(asHost!.summary.status, EventStatus.draft);
      expect(asHost.hostConsent, HostConsent.pending);
    });
  });
}
