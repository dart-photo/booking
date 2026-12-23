// test/data/contracts/fake_booking_cluster_harness.dart
//
// The in-memory fakes of the booking cluster seeded with the contract world,
// and, for bookings, a viewer model of what the server decides by caller
// (who may transition, who reads a contact), so the same contract suites run
// against the Fake and the HTTP adapters.
import 'dart:convert';
import 'dart:io';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/passes/pass_repository.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/pricing/day_pricing.dart' show Weekday;
import 'package:photobooking/data/pricing/price_rules.dart';

import '../../support/fake_addon_repository.dart';
import '../../support/fake_booking_repository.dart';
import '../../support/fake_pass_repository.dart';
import '../../support/fake_price_rule_repository.dart';
import 'addon_contract.dart';
import 'availability_contract.dart';
import 'booking_contract.dart';
import 'booking_contract_world.dart';
import 'contract_world.dart';
import 'pass_contract.dart';
import 'price_rule_contract.dart';

final _t0 = DateTime.utc(2026, 10, 1, 10);

BookingHarness fakeBookingHarness() {
  final w = BookingContractWorld.load();
  final world =
      jsonDecode(File(contractWorldPath).readAsStringSync())
          as Map<String, dynamic>;
  final fake = FakeBookingRepository(customerId: w.customer);
  final service = w.service;
  BookingServiceSnapshot snapshot() => BookingServiceSnapshot(
    name: 'Gói hợp đồng',
    price: service.price,
    durationMinutes: service.durationMinutes,
  );
  Booking base(String id, String photographerId, BookingStatus status, String day) =>
      Booking(
        id: id,
        customerId: w.customer,
        photographerId: photographerId,
        serviceId: service.id,
        serviceSnapshot: snapshot(),
        day: day,
        start: '09:00',
        end: '11:00',
        place: const BookingPlace(name: 'Công viên Thống Nhất'),
        status: status,
        deposit: 300000,
        remaining: 700000,
        createdAt: _t0,
        updatedAt: _t0,
      );
  for (final b in (world['bookings'] as List).cast<Map<String, dynamic>>()) {
    fake.seedBooking(
      base(
        b['id'] as String,
        b['photographerId'] as String,
        BookingStatus.values.byName(b['status'] as String),
        b['day'] as String,
      ),
    );
  }
  final lines = [
    for (final l
        in ((world['booking'] as Map<String, dynamic>)['bookingAddons'] as List)
            .cast<Map<String, dynamic>>())
      _line(w, l['addonId'] as String, l['qty'] as int),
  ];
  fake.seedBooking(
    base(
      w.addonsBooking,
      w.photographer,
      BookingStatus.accepted,
      '2026-11-08',
    ).copyWith(addons: lines),
  );
  fake.seedContact(
    w.addonsBooking,
    BookingContactSnapshot(
      name: w.contact['name'] as String,
      phone: w.contact['phone'] as String,
      allowZalo: w.contact['allowZalo'] as bool,
    ),
  );
  fake.seedBooking(
    base(
      w.studioBooking,
      w.studio,
      BookingStatus.accepted,
      w.studioBookingDay,
    ).copyWith(
      studio: StudioBookingInfo(
        assigneeId: w.member,
        assigneeKind: 'member',
        assignStatus: StudioAssignStatus.assigned,
        assignDeadline: _t0,
        assignments: [
          StudioAssignment(assigneeId: w.member, at: _t0, by: w.studio),
        ],
      ),
    ),
  );
  fake.seedEvents('ctr_b_completed_recent', [
    BookingEventRecord(
      id: 'ctr_b_completed_recent_completed',
      bookingId: 'ctr_b_completed_recent',
      status: BookingStatus.completed,
      at: _t0,
    ),
  ]);
  return BookingHarness(as: (uid) => _FakeBookingViewer(fake, uid, w));
}

BookingAddonLine _line(BookingContractWorld w, String id, int qty) {
  final a = w.addon(id);
  return BookingAddonLine(
    addonId: id,
    kind: w.kindOf(id),
    name: a['name'] as String,
    unit: AddonUnit.fromCode(a['unit'])!,
    unitPrice: a['price'] as int,
    qty: qty,
    amount: (a['price'] as int) * qty,
  );
}

/// One signed-in user over a shared [FakeBookingRepository]: the checks the
/// server makes by caller, then the fake's own behaviour.
class _FakeBookingViewer implements BookingRepository {
  _FakeBookingViewer(this._f, this._uid, this._w);

  final FakeBookingRepository _f;
  final String _uid;
  final BookingContractWorld _w;

  bool _party(Booking? b) =>
      b != null &&
      (b.customerId == _uid ||
          b.photographerId == _uid ||
          b.studio?.confirmedAssigneeId == _uid);

  Booking? _read(Booking? b) => _party(b) ? b : null;

  Never _denied() => throw const BookingException('permission_denied');

  @override
  Stream<Booking?> watchBooking(String id) =>
      _f.watchBooking(id).map(_read);

  @override
  Future<Booking?> getBooking(String id) async => _read(await _f.getBooking(id));

  @override
  Stream<List<Booking>> watchCustomerBookings(String customerId) =>
      _f.watchCustomerBookings(customerId);

  @override
  Stream<List<Booking>> watchPhotographerBookings(String photographerId) =>
      _f.watchPhotographerBookings(photographerId);

  @override
  Stream<List<Booking>> watchAssignedBookings(String uid) => Stream.value([
    for (final b in _f.bookings.values)
      if (b.studio?.confirmedAssigneeId == uid &&
          b.studio?.assignStatus == StudioAssignStatus.assigned)
        b,
  ]);

  @override
  Stream<BookingContactSnapshot?> watchBookingContact(String bookingId) =>
      _party(_f.bookings[bookingId])
          ? _f.watchBookingContact(bookingId)
          : Stream.value(null);

  @override
  Stream<List<BookingEventRecord>> watchEvents(String bookingId) =>
      _f.watchEvents(bookingId);

  @override
  Stream<BookingMilestones?> watchMilestones(String bookingId) =>
      _f.watchMilestones(bookingId);

  @override
  Future<List<BackupCandidate>> backupCandidates({
    required String photographerId,
    required String serviceId,
    required String day,
    required String start,
    required double lat,
    required double lng,
  }) => _f.backupCandidates(
    photographerId: photographerId,
    serviceId: serviceId,
    day: day,
    start: start,
    lat: lat,
    lng: lng,
  );

  @override
  Future<Booking> createBooking({
    required String photographerId,
    required String serviceId,
    required String day,
    required String start,
    required BookingPlace place,
    String? note,
    int? expectedPrice,
    List<AddonPick> addons = const [],
    BookingPlace? pickup,
    int? expectedTotal,
    String? spotScheduleId,
    String? slotOfferId,
    BookingEntryRequest? entry,
    List<({String photographerId, String serviceId})> backups = const [],
  }) async {
    final b = await _f.createBooking(
      photographerId: photographerId,
      serviceId: serviceId,
      day: day,
      start: start,
      place: place,
      note: note,
      expectedPrice: expectedPrice,
      addons: addons,
      pickup: pickup,
      expectedTotal: expectedTotal,
      spotScheduleId: spotScheduleId,
      slotOfferId: slotOfferId,
      entry: entry,
      backups: backups,
    );
    // The server prices the package and the picks.
    final priced = b.copyWith(
      serviceSnapshot: BookingServiceSnapshot(
        name: 'Gói hợp đồng',
        price: _w.service.price,
        durationMinutes: _w.service.durationMinutes,
      ),
      addons: [for (final p in addons) _line(_w, p.addonId, p.qty)],
    );
    // A booking of the studio carries the studio fields, unassigned.
    final out = photographerId == _w.studio
        ? priced.copyWith(
            studio: StudioBookingInfo(assignDeadline: _t0.add(const Duration(days: 365))),
          )
        : priced;
    _f.seedBooking(out);
    return out;
  }

  @override
  Future<BookingCheckout> createPayment({
    required String bookingId,
    required PayMethod method,
  }) => _f.createPayment(bookingId: bookingId, method: method);

  @override
  Future<CheckPaymentResponse> checkPayment({required String bookingId}) =>
      _f.checkPayment(bookingId: bookingId);

  @override
  Future<String> confirmFakePayment({
    required String paymentId,
    FakeTransferKind kind = FakeTransferKind.exact,
  }) => _f.confirmFakePayment(paymentId: paymentId, kind: kind);

  @override
  Future<Booking> transitionBooking({
    required String bookingId,
    required String action,
    String? reason,
    bool keepTickets = false,
  }) async {
    final b = _f.bookings[bookingId];
    if (!_party(b)) _denied();
    const providerOnly = {'accept', 'decline', 'mark_shot'};
    if (providerOnly.contains(action) && b!.photographerId != _uid) _denied();
    return _f.transitionBooking(
      bookingId: bookingId,
      action: action,
      reason: reason,
      keepTickets: keepTickets,
    );
  }

  @override
  Future<BookingStatus> answerShootHappened(
    String bookingId, {
    required bool happened,
  }) => _f.answerShootHappened(bookingId, happened: happened);

  @override
  Future<Booking> cancelLateDelivery({required String bookingId}) =>
      _f.cancelLateDelivery(bookingId: bookingId);

  @override
  Future<Booking> assign(
    String bookingId,
    String assigneeId, {
    bool collaborator = false,
    int? agreedFee,
  }) async {
    if (_f.bookings[bookingId]?.photographerId != _uid) _denied();
    return _f.assign(
      bookingId,
      assigneeId,
      collaborator: collaborator,
      agreedFee: agreedFee,
    );
  }

  @override
  Future<Booking> requestChange(String bookingId, {String? note}) =>
      _f.requestChange(bookingId, note: note);

  @override
  Future<Booking> declineChange(String bookingId, String reason) =>
      _f.declineChange(bookingId, reason);

  @override
  Future<Booking> returnAssignment(String bookingId, {String? reason}) =>
      _f.returnAssignment(bookingId, reason: reason);
}

AddonHarness fakeAddonHarness() {
  final w = BookingContractWorld.load();
  final fake = FakeAddonRepository();
  for (final a in w.addons) {
    fake.seed(
      ServiceAddon(
        id: a['id'] as String,
        providerId: a['providerId'] as String,
        kind: w.kindOf(a['id'] as String),
        name: a['name'] as String,
        price: a['price'] as int,
        unit: AddonUnit.fromCode(a['unit'])!,
        maxQty: a['maxQty'] as int,
        serviceIds: (a['serviceIds'] as List).cast<String>(),
        active: true,
        createdAt: _t0,
        updatedAt: _t0,
      ),
    );
  }
  return AddonHarness(
    as: (uid) {
      fake.ownerUid = uid;
      return fake;
    },
  );
}

PriceRuleHarness fakePriceRuleHarness() {
  final w = BookingContractWorld.load();
  final fake = FakePriceRuleRepository();
  final r = w.priceRule;
  final e = r['exception'] as Map<String, dynamic>;
  fake.seed(
    PriceRule(
      id: r['id'] as String,
      serviceId: r['serviceId'] as String,
      price: r['price'] as int,
      repeat: PriceRepeat.weekly,
      name: r['name'] as String,
      weekdays: {Weekday.sat, Weekday.sun},
      exceptions: {e['day'] as String: e['price'] as int},
    ),
    providerId: r['providerId'] as String,
  );
  return PriceRuleHarness(
    as: (uid) {
      fake.ownerUid = uid;
      return fake;
    },
  );
}

AvailabilityHarness fakeAvailabilityHarness() {
  final w = BookingContractWorld.load();
  final fake = FakeAvailabilityRepository();
  fake.seed(
    w.photographer,
    AvailabilityDay(
      day: parseDayKey(w.offDay['day'] as String)!,
      state: DayState.off,
    ),
  );
  fake.seed(
    w.studio,
    AvailabilityDay(
      day: parseDayKey(w.studioBookingDay)!,
      state: DayState.full,
    ),
  );
  return AvailabilityHarness(as: (_) => fake);
}

PassHarness fakePassHarness() {
  final w = BookingContractWorld.load();
  final e = w.entry;
  final fake = FakePassRepository()
    ..setRegistrationPass(e['registrationId'] as String, e['passCode'] as String)
    ..answerScan(
      e['passCode'] as String,
      ScanResult(
        registrations: [
          ScanRegistration(
            id: e['registrationId'] as String,
            eventTitle: e['title'] as String,
            quantity: e['adults'] as int,
            kind: ScanKind.entry,
          ),
        ],
        todayCount: e['adults'] as int,
      ),
    );
  return PassHarness(as: (_) => fake, gateOpenToday: true);
}
