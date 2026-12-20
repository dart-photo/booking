import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/review/review.dart';

import '../../support/fake_review_repository.dart';

void main() {

  test('studio reason codes match the server list', () {
    expect(StudioReviewReason.values.map((r) => r.code), [
      'late_assignment',
      'slow_response',
      'price_changed',
      'poor_assignment',
      'other',
    ]);
    expect(
      StudioReviewReason.fromCode('poor_assignment'),
      StudioReviewReason.poorAssignment,
    );
    expect(StudioReviewReason.fromCode('late'), isNull);
  });

  test('the fake stores both documents of a studio submit', () async {
    final fake = FakeReviewRepository()
      ..bookingPhotographerIds['b1'] = 'cuc';
    await fake.submit(
      bookingId: 'b1',
      verdict: Verdict.tomato,
      hits: 5,
      reasons: const [],
      text: 'Thợ An chụp rất có tâm',
      studio: const StudioReviewDraft(
        verdict: Verdict.tomato,
        hits: 2,
        reasons: [],
        text: 'Studio trả lời nhanh',
      ),
    );
    expect(fake.submitCalls.single['studio'], isA<StudioReviewDraft>());
    expect(fake.reviews.keys, containsAll(['b1', 'b1_studio']));
    expect(fake.reviews['b1_studio']!.subjectType, 'studio');
    expect(fake.reviews['b1_studio']!.photographerId, 'cuc');
  });
}
