// test/data/contracts/review_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

import 'contract_world.dart';

/// [as] gives the repository acting as one user.
class ReviewHarness {
  const ReviewHarness({required this.as});
  final ReviewRepository Function(String uid) as;
}

/// Run against a world that has just been seeded: the first case reviews the
/// booking with the open dispute (approved, not yet reviewed), which the seed
/// does not undo (see README.md next to it).
void reviewRepositoryContract(
  String name,
  Future<ReviewHarness> Function(DeliveryWorld world) make,
) {
  group('$name ReviewRepository contract', () {
    final world = DeliveryWorld.load();

    test('submit then watchReview returns it', () async {
      final h = await make(world);
      final repo = h.as(world.customer);
      final id = world.disputed;
      expect(await repo.watchReview(id).first, isNull);

      await repo.submit(
        bookingId: id,
        verdict: Verdict.tomato,
        hits: 3,
        reasons: const [],
        text: 'Ảnh đẹp, giao đúng hẹn, thợ ảnh thân thiện.',
      );

      final review = await repo.watchReview(id).first;
      expect(review, isNotNull);
      expect(review!.bookingId, id);
      expect(review.verdict, Verdict.tomato);
      expect(review.hits, 3);
      expect(review.reasons, isEmpty);
      expect(review.text, 'Ảnh đẹp, giao đúng hẹn, thợ ảnh thân thiện.');
      expect(review.customerId, world.customer);
      expect(review.photographerId, world.provider);
    });

    test('a second submit fails conflict', () async {
      final h = await make(world);
      final repo = h.as(world.customer);
      final id = world.reviewed;
      final seeded = world.reviews.firstWhere((r) => r['bookingId'] == id);

      final first = await repo.watchReview(id).first;
      expect(first, isNotNull, reason: 'the world reviewed this booking');
      expect(first!.verdict.code, seeded['verdict']);
      expect(first.hits, seeded['hits']);

      await expectLater(
        repo.submit(
          bookingId: id,
          verdict: Verdict.brick,
          hits: 2,
          reasons: const [ReviewReason.late],
          text: 'Một đánh giá nữa cho cùng buổi chụp.',
        ),
        throwsA(
          isA<ReviewException>().having(
            (e) => e.code,
            'code',
            ReviewErrorCode.conflict,
          ),
        ),
      );
      // The first review stays.
      expect((await repo.watchReview(id).first)!.verdict.code, seeded['verdict']);
    });
  });
}
