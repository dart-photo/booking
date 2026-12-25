// test/data/contracts/fake_delivery_cluster_harness.dart
//
// The in-memory fakes of the delivery cluster seeded with the contract
// world's `delivery` block, and for delivery a viewer model of what the
// server decides by caller (who submits, who sees the link, which status
// allows what), so the same contract suites run against the Fake and the HTTP
// adapters.
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/delivery/delivery_repository.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/support/support_thread.dart';

import '../../support/fake_booking_repository.dart';
import '../../support/fake_delivery_repository.dart';
import '../../support/fake_dispute_repository.dart';
import '../../support/fake_review_repository.dart';
import '../../support/fake_support_repository.dart';
import 'contract_world.dart';
import 'delivery_contract.dart';
import 'dispute_contract.dart';
import 'review_contract.dart';
import 'support_contract.dart';

final _now = DateTime.utc(2026, 12, 1, 3);

DateTime _ago(int hours) => _now.subtract(Duration(hours: hours));

DeliveryHarness fakeDeliveryHarness(DeliveryWorld w) {
  final bookings = FakeBookingRepository(customerId: w.customer);
  final fake = FakeDeliveryRepository();
  final model = _DeliveryModel(w, bookings, fake);
  const link = 'https://drive.google.com/drive/folders/ctr-seeded';

  for (final MapEntry(:key, :value) in w.statuses.entries) {
    bookings.seedBooking(
      Booking(
        id: key,
        customerId: w.customer,
        photographerId: w.provider,
        serviceId: w.serviceId,
        serviceSnapshot: BookingServiceSnapshot(
          name: 'Gói hợp đồng',
          price: w.price,
          durationMinutes: 120,
        ),
        day: '2026-11-20',
        start: '09:00',
        end: '11:00',
        place: const BookingPlace(name: 'Công viên Thống Nhất'),
        status: bookingStatusFromCode(value)!,
        deposit: 300000,
        remaining: 700000,
        createdAt: _ago(800),
        updatedAt: _ago(1),
        deliveryRound: const {'delivered', 'approved', 'reviewed'}.contains(value) ? 1 : 0,
      ),
    );
  }
  // Round 1 of the delivered booking: locked link. The approved one: unlocked.
  for (final (id, unlocked) in [(w.delivered, false), (w.approved, true)]) {
    fake.seedRound(
      id,
      DeliveryRound(
        bookingId: id,
        round: 1,
        samples: [
          for (var n = 0; n < w.samples; n++)
            DeliverySampleRef(
              fileId: 'ctr_file_${id}_$n',
              path: 'https://storage.test/$id/$n.jpg',
              thumbPath: 'https://storage.test/$id/$n.t.jpg',
              width: 1600,
              height: 1067,
            ),
        ],
        photoCount: 120,
        linkHost: 'drive.google.com',
        submittedAt: _ago(20),
        submittedBy: w.provider,
      ),
    );
    fake.seedLink(
      id,
      DeliveryLink(
        link: link,
        round: 1,
        unlockedAt: unlocked ? _ago(1) : null,
      ),
    );
  }
  return DeliveryHarness(
    delivery: (uid) => _DeliveryViewer(model, uid),
    bookings: (uid) => bookings,
    image: const PickedImage(path: '/tmp/sample.jpg', name: 'sample.jpg'),
  );
}

/// The checks the server makes on the delivery calls, over the fakes.
class _DeliveryModel {
  _DeliveryModel(this.w, this.bookings, this.fake);
  final DeliveryWorld w;
  final FakeBookingRepository bookings;
  final FakeDeliveryRepository fake;

  Booking booking(String id) {
    final b = bookings.bookings[id];
    if (b == null) throw const DeliveryException('not_found');
    return b;
  }

  void requireParty(String uid, Booking b) {
    if (uid != b.customerId && uid != b.photographerId) {
      throw const DeliveryException('permission_denied');
    }
  }
}

class _DeliveryViewer implements DeliveryRepository {
  _DeliveryViewer(this._m, this._uid);
  final _DeliveryModel _m;
  final String _uid;

  FakeDeliveryRepository get _f => _m.fake;

  @override
  Stream<List<DeliveryRound>> watchRounds(String bookingId) =>
      _f.watchRounds(bookingId);

  /// The customer sees the link once it is unlocked; the provider always.
  @override
  Stream<DeliveryLink?> watchLink(String bookingId) =>
      _f.watchLink(bookingId).map((l) {
        if (l == null) return null;
        final b = _m.bookings.bookings[bookingId];
        return b?.customerId == _uid && l.unlockedAt == null ? null : l;
      });

  @override
  Stream<List<StagedSample>> watchStagedSamples(String bookingId) =>
      _f.watchStagedSamples(bookingId);

  @override
  Stream<UploadEvent> uploadSample({
    required String bookingId,
    required String uploaderId,
    required String fileId,
    required PickedImage image,
  }) async* {
    await for (final e in _f.uploadSample(
      bookingId: bookingId,
      uploaderId: uploaderId,
      fileId: fileId,
      image: image,
    )) {
      if (e.isDone) {
        _f.seedStagedSample(
          bookingId,
          StagedSample(
            fileId: fileId,
            status: SampleStatus.ready,
            path: 'https://storage.test/$fileId.jpg',
            thumbPath: 'https://storage.test/$fileId.t.jpg',
          ),
        );
      }
      yield e;
    }
  }

  @override
  Future<void> discardSample({
    required String bookingId,
    required String uploaderId,
    required String fileId,
  }) => _f.discardSample(
    bookingId: bookingId,
    uploaderId: uploaderId,
    fileId: fileId,
  );

  @override
  Future<int> submit({
    required String bookingId,
    required List<String> sampleIds,
    required String link,
    required int photoCount,
    String? note,
  }) async {
    final b = _m.booking(bookingId);
    if (b.photographerId != _uid) {
      throw const DeliveryException('permission_denied');
    }
    if (b.status != BookingStatus.shot &&
        b.status != BookingStatus.revisionRequested) {
      throw const DeliveryException('not_eligible');
    }
    if (sampleIds.length < 3 || sampleIds.length > 20) {
      throw const DeliveryException('invalid_argument');
    }
    final staged = _f.stagedSamples[bookingId] ?? const <StagedSample>[];
    final picked = [
      for (final id in sampleIds)
        staged.where((s) => s.fileId == id && s.status == SampleStatus.ready),
    ];
    if (picked.any((s) => s.isEmpty)) {
      throw const DeliveryException('not_ready');
    }
    final round = b.deliveryRound + 1;
    final at = DateTime.now().toUtc();
    _f.seedRound(
      bookingId,
      DeliveryRound(
        bookingId: bookingId,
        round: round,
        samples: [
          for (final s in picked)
            DeliverySampleRef(
              fileId: s.single.fileId,
              path: s.single.path!,
              thumbPath: s.single.thumbPath!,
              width: 1600,
              height: 1067,
            ),
        ],
        photoCount: photoCount,
        linkHost: Uri.parse(link).host,
        note: note,
        submittedAt: at,
        submittedBy: _uid,
      ),
    );
    _f.seedLink(bookingId, DeliveryLink(link: link, round: round));
    for (final id in sampleIds) {
      await _f.discardSample(
        bookingId: bookingId,
        uploaderId: _uid,
        fileId: id,
      );
    }
    _m.bookings.seedBooking(
      b.copyWith(
        status: BookingStatus.delivered,
        deliveryRound: round,
        deliveredAt: at,
        updatedAt: at,
      ),
    );
    return round;
  }

  @override
  Future<void> approve(String bookingId) async {
    final b = _m.booking(bookingId);
    _m.requireParty(_uid, b);
    if (b.customerId != _uid) {
      throw const DeliveryException('permission_denied');
    }
    if (b.status != BookingStatus.delivered) {
      throw const DeliveryException('not_eligible');
    }
    final at = DateTime.now().toUtc();
    final link = _f.links[bookingId];
    if (link != null) _f.seedLink(bookingId, link.copyWith(unlockedAt: at));
    _m.bookings.seedBooking(
      b.copyWith(status: BookingStatus.approved, approvedAt: at, updatedAt: at),
    );
  }

  @override
  Future<void> requestRevision({
    required String bookingId,
    String? note,
    List<DeliveryPhotoNote> photoNotes = const [],
    bool extra = false,
  }) => _f.requestRevision(
    bookingId: bookingId,
    note: note,
    photoNotes: photoNotes,
    extra: extra,
  );

  @override
  Future<void> answerExtraRound({
    required String bookingId,
    required bool grant,
  }) => _f.answerExtraRound(bookingId: bookingId, grant: grant);

  @override
  Future<String> imageUrl(String ref) => _f.imageUrl(ref);
}

ReviewHarness fakeReviewHarness(DeliveryWorld w) {
  final byUid = <String, FakeReviewRepository>{};
  return ReviewHarness(
    as: (uid) => byUid.putIfAbsent(uid, () {
      final fake = FakeReviewRepository(currentUserId: uid)
        ..defaultPhotographerId = w.provider;
      for (final r in w.reviews) {
        fake.seedReview(
          Review(
            bookingId: r['bookingId'] as String,
            customerId: w.customer,
            photographerId: w.provider,
            serviceId: w.serviceId,
            verdict: Verdict.fromCode(r['verdict'])!,
            hits: r['hits'] as int,
            reasons: [
              for (final c in (r['reasons'] as List))
                ReviewReason.fromCode(c)!,
            ],
            text: r['text'] as String,
            createdAt: _ago(300),
          ),
        );
      }
      return fake;
    }),
  );
}

DisputeHarness fakeDisputeHarness(DeliveryWorld w) {
  final byUid = <String, FakeDisputeRepository>{};
  Dispute seeded(Map<String, dynamic> d, {required bool resolved}) => Dispute(
    id: d['id'] as String,
    subjectType: DisputeSubjectType.booking,
    subjectId: d['bookingId'] as String,
    customerId: w.customer,
    providerId: w.provider,
    reason: DisputeReason.fromCode(d['reason']),
    description: d['description'] as String,
    title: 'Buổi chụp',
    subtitle: '',
    amountHeld: 0,
    status: resolved ? DisputeStatus.resolved : DisputeStatus.open,
    threadId: 'dispute_${d['id']}',
    createdAt: _ago(d['openedHoursAgo'] as int),
  );
  return DisputeHarness(
    as: (uid) => byUid.putIfAbsent(
      uid,
      () => FakeDisputeRepository(
        uid: uid,
        providerId: w.provider,
        // Only the parties hold the world's disputes: anyone else reads none.
        disputes: uid == w.customer || uid == w.provider
            ? [
                seeded(w.openDispute, resolved: false),
                seeded(w.resolvedDispute, resolved: true),
              ]
            : const [],
        clock: () => _now,
      ),
    ),
  );
}

SupportHarness fakeSupportHarness(DeliveryWorld w) {
  final byUid = <String, FakeSupportRepository>{};
  final threadId = 'help_${w.helpOwner}';
  SupportMessage message(({String id, String body, String from}) m, int i) =>
      SupportMessage(
        id: m.id,
        threadId: threadId,
        senderId: m.from == 'owner' ? w.helpOwner : 'seed-staff-support',
        senderRole: m.from == 'owner'
            ? SupportSenderRole.user
            : SupportSenderRole.staff,
        senderName: m.from == 'owner' ? 'Lan' : 'Hỗ trợ',
        body: m.body,
        createdAt: _ago(30 - i),
      );
  return SupportHarness(
    // The Fake sends as one user, `test_user`.
    freshUid: () => 'test_user',
    as: (uid) => byUid.putIfAbsent(uid, () {
      if (uid != w.helpOwner) return FakeSupportRepository();
      return FakeSupportRepository(
        initialThread: SupportThread(
          id: threadId,
          kind: SupportThreadKind.help,
          ownerId: w.helpOwner,
          participants: [w.helpOwner],
          status: 'open',
          awaitingStaff: false,
          lastMessageAt: _ago(29),
        ),
        initialMessages: [
          for (final (i, m) in w.helpMessages.indexed) message(m, i),
        ],
      );
    }),
  );
}
