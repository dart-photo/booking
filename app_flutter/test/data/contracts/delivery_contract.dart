// test/data/contracts/delivery_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/delivery/delivery_repository.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import 'contract_world.dart';

/// [delivery] and [bookings] give the repositories acting as one user; a
/// change one user makes shows for another through them (the HTTP stack and
/// the Fake's viewer model). [image] is the picture a sample is uploaded
/// from.
class DeliveryHarness {
  const DeliveryHarness({
    required this.delivery,
    required this.bookings,
    required this.image,
  });
  final DeliveryRepository Function(String uid) delivery;
  final BookingRepository Function(String uid) bookings;
  final PickedImage image;
}

/// Uploads one sample as [uid] and returns the id the screens use for it
/// (`submit` takes it).
Future<String> uploadSampleAs(
  DeliveryHarness h,
  String uid,
  String bookingId,
) async {
  final fileId = newUlid();
  UploadedMedia? done;
  await for (final e in h
      .delivery(uid)
      .uploadSample(
        bookingId: bookingId,
        uploaderId: uid,
        fileId: fileId,
        image: h.image,
      )) {
    done = e.media ?? done;
  }
  expect(done, isNotNull, reason: 'the upload ends with a done event');
  return fileId;
}

Matcher _deliveryError(DeliveryErrorCode code) => throwsA(
  isA<DeliveryException>().having(
    (e) => deliveryErrorOf(e),
    'code',
    code,
  ),
);

/// Run against a world that has just been seeded: the cases submit the
/// shot-late booking's first delivery and approve the delivered booking, which
/// the seed does not undo (see README.md next to it).
void deliveryRepositoryContract(
  String name,
  Future<DeliveryHarness> Function(DeliveryWorld world) make,
) {
  group('$name DeliveryRepository contract', () {
    final world = DeliveryWorld.load();

    test('submit moves the booking to delivered and the customer sees the round', () async {
      final h = await make(world);
      final id = world.shotLate;
      final provider = h.delivery(world.provider);

      // The server takes a round of at least three samples (the world's
      // `samples`).
      final fileIds = [
        for (var n = 0; n < world.samples; n++)
          await uploadSampleAs(h, world.provider, id),
      ];
      final staged = await provider.watchStagedSamples(id).first;
      for (final fileId in fileIds) {
        expect(
          staged.where((s) => s.fileId == fileId).single.status,
          SampleStatus.ready,
        );
      }

      final round = await provider.submit(
        bookingId: id,
        sampleIds: fileIds,
        link: 'https://drive.google.com/drive/folders/ctr-delivery',
        photoCount: 24,
        note: 'Ảnh đợt một',
      );
      expect(round, 1);

      final booking = await h.bookings(world.customer).watchBooking(id).first;
      expect(booking!.status, BookingStatus.delivered);
      expect(booking.deliveryRound, 1);

      final rounds = await h.delivery(world.customer).watchRounds(id).first;
      expect(rounds, hasLength(1));
      final r = rounds.single;
      expect(r.round, 1);
      expect(r.photoCount, 24);
      expect(r.note, 'Ảnh đợt một');
      expect(r.linkHost, 'drive.google.com');
      expect(r.submittedBy, world.provider);
      expect(r.samples, hasLength(world.samples));
      expect(r.decision, isNull);
      // The staged samples went into the round.
      final left = await provider.watchStagedSamples(id).first;
      expect(
        {for (final s in left) s.fileId}.intersection(fileIds.toSet()),
        isEmpty,
      );
    });

    test("the customer's link is null until approve, then present", () async {
      final h = await make(world);
      final id = world.delivered;
      final customer = h.delivery(world.customer);

      expect(await customer.watchLink(id).first, isNull);
      final theirs = await h.delivery(world.provider).watchLink(id).first;
      expect(theirs, isNotNull);
      expect(theirs!.unlockedAt, isNull);

      await customer.approve(id);

      final link = await customer.watchLink(id).first;
      expect(link, isNotNull);
      expect(link!.link, theirs.link);
      expect(link.round, 1);
      expect(link.unlockedAt, isNotNull);
      final booking = await h.bookings(world.customer).watchBooking(id).first;
      expect(booking!.status, BookingStatus.approved);
    });

    test('a second approve fails notEligible', () async {
      final h = await make(world);
      await expectLater(
        h.delivery(world.customer).approve(world.approved),
        _deliveryError(DeliveryErrorCode.notEligible),
      );
    });
  });
}
