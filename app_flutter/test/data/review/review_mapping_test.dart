import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/review/review.dart';

void main() {

  group('Review.fromFirestore', () {

    test('equality and hashCode match for identical instances', () {
      final now = DateTime(2026, 10, 3, 10, 0, 0);
      final r1 = Review(
        bookingId: 'b1',
        customerId: 'c1',
        photographerId: 'p1',
        serviceId: 's1',
        verdict: Verdict.tomato,
        hits: 3,
        text: 'Tuyệt',
        photoPostId: 'post1',
        createdAt: now,
      );
      final r2 = Review(
        bookingId: 'b1',
        customerId: 'c1',
        photographerId: 'p1',
        serviceId: 's1',
        verdict: Verdict.tomato,
        hits: 3,
        text: 'Tuyệt',
        photoPostId: 'post1',
        createdAt: now,
      );
      final r3 = Review(
        bookingId: 'b2',
        customerId: 'c1',
        photographerId: 'p1',
        serviceId: 's1',
        verdict: Verdict.tomato,
        hits: 4,
        text: 'Tuyệt',
        photoPostId: null,
        createdAt: now,
      );

      expect(r1, equals(r2));
      expect(r1.hashCode, equals(r2.hashCode));
      expect(r1, isNot(equals(r3)));
    });
  });

  group('ReviewPhoto', () {
    test('toMap includes all properties when set', () {
      const photo = ReviewPhoto(
        url: 'https://storage.googleapis.com/test/photo1.jpg',
        storagePath: 'reviews/photo1.jpg',
        blurHash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
        width: 1920,
        height: 1080,
      );

      final map = photo.toMap();
      expect(map['url'], 'https://storage.googleapis.com/test/photo1.jpg');
      expect(map['storagePath'], 'reviews/photo1.jpg');
      expect(map['blurHash'], 'LEHV6nWB2yk8pyo0adR*.7kCMdnj');
      expect(map['w'], 1920);
      expect(map['h'], 1080);
    });

    test('toMap omits optional blurHash, width, and height when null', () {
      const photo = ReviewPhoto(
        url: 'https://storage.googleapis.com/test/photo2.jpg',
        storagePath: 'reviews/photo2.jpg',
      );

      final map = photo.toMap();
      expect(map['url'], 'https://storage.googleapis.com/test/photo2.jpg');
      expect(map['storagePath'], 'reviews/photo2.jpg');
      expect(map.containsKey('blurHash'), isFalse);
      expect(map.containsKey('w'), isFalse);
      expect(map.containsKey('h'), isFalse);
    });

    test('equality and hashCode', () {
      const p1 = ReviewPhoto(url: 'u', storagePath: 's', width: 100);
      const p2 = ReviewPhoto(url: 'u', storagePath: 's', width: 100);
      const p3 = ReviewPhoto(url: 'u', storagePath: 's', width: 200);

      expect(p1, equals(p2));
      expect(p1.hashCode, equals(p2.hashCode));
      expect(p1, isNot(equals(p3)));
    });
  });

  group('ReviewPage', () {
    test('equality and hashCode compare items, cursor, and hasMore', () {
      final now = DateTime(2026, 10, 3, 10, 0, 0);
      final r = Review(
        bookingId: 'b1',
        customerId: 'c1',
        photographerId: 'p1',
        serviceId: 's1',
        verdict: Verdict.tomato,
        text: 'Tuyệt',
        createdAt: now,
      );

      final page1 = ReviewPage(items: [r], next: 'b1', hasMore: true);
      final page2 = ReviewPage(items: [r], next: 'b1', hasMore: true);
      final page3 = ReviewPage(items: [r], next: 'b1', hasMore: false);

      expect(page1, equals(page2));
      expect(page1.hashCode, equals(page2.hashCode));
      expect(page1, isNot(equals(page3)));
    });
  });

  group('intensityOf (app mirror)', () {
    test('matches the server table', () {
      // packages/domain intensityOf: round2(0.4 + 0.6 * log10(hits)).
      const server = {
        1: 0.4,
        2: 0.58,
        3: 0.69,
        4: 0.76,
        5: 0.82,
        6: 0.87,
        7: 0.91,
        8: 0.94,
        9: 0.97,
        10: 1.0,
      };
      for (final e in server.entries) {
        expect(intensityOf(e.key), e.value, reason: 'hits ${e.key}');
      }
      expect(kReviewHitsMax, 10);
      expect(kTomatoPctMinReviews, 5);
    });
  });
}
