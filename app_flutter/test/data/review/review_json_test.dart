// be#55 Task 15: Review and ReviewPage read the wire shape ReviewView / ReviewPage.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/review/review.dart';

import '../http/contract_schema.dart';

Map<String, dynamic> get _world =>
    ((contractWorld['delivery'] as Map)['reviews'] as List).first
        as Map<String, dynamic>;

Map<String, dynamic> _view({Map<String, dynamic>? over}) => {
  'bookingId': _world['bookingId'],
  'subjectType': 'photographer',
  'subjectId': 'ctr_photographer',
  'customerId': contractWorld['customer'],
  'customerName': 'Lan',
  'serviceName': 'Chụp ảnh cưới',
  'bookingDay': '2026-10-01',
  'verdict': _world['verdict'],
  'hits': _world['hits'],
  'reasons': _world['reasons'],
  'text': _world['text'],
  'photos': <Object?>[],
  'photoPostId': null,
  'createdAt': '2026-10-20T08:00:00.000Z',
  ...?over,
};

void main() {
  test('Review.fromJson of the world review', () {
    final json = _view();
    golden(json, 'ReviewView');
    final r = Review.fromJson(json);
    expect(r.bookingId, 'ctr_b_reviewed');
    expect(r.verdict, Verdict.tomato);
    expect(r.hits, 5);
    expect(r.intensity, intensityOf(5));
    expect(r.createdAt.isUtc, isTrue);
    expect(r.createdAt, DateTime.utc(2026, 10, 20, 8));
    expect(r.subjectType, 'photographer');
    expect(r.subjectId, 'ctr_photographer');
    expect(r.photographerId, 'ctr_photographer');
    expect(r.serviceName, 'Chụp ảnh cưới');
    expect(r.viaStudioId, isNull);
    expect(r.photoPostId, isNull);
  });

  test('photoPostId (the post sharing the review photos) is read', () {
    final json = _view(over: {'photoPostId': 'post1'});
    golden(json, 'ReviewView');
    expect(Review.fromJson(json).photoPostId, 'post1');
  });

  test('a brick keeps its known reasons; unknown codes are dropped', () {
    final r = Review.fromJson(_view(over: {
      'verdict': 'brick',
      'hits': 2,
      'reasons': ['not_as_portfolio', 'never_heard_of', 'not_as_portfolio'],
    }));
    expect(r.reasons, [ReviewReason.notAsPortfolio]);
  });

  test('a studio review reads studio reasons and the assignee', () {
    final json = _view(over: {
      'subjectType': 'studio',
      'subjectId': 'ctr_studio',
      'verdict': 'brick',
      'hits': 3,
      'reasons': ['late_assignment'],
      'assigneeId': 'u9',
      'assigneeName': 'An',
    });
    golden(json, 'ReviewView');
    final r = Review.fromJson(json);
    expect(r.isStudioReview, isTrue);
    expect(r.studioReasons, [StudioReviewReason.lateAssignment]);
    expect(r.reasons, isEmpty);
    expect(r.assigneeName, 'An');
    expect(r.subjectId, 'ctr_studio');
  });

  test('a studio-booking member review keeps the studio it came through', () {
    final r = Review.fromJson(_view(over: {
      'viaStudioId': 's1',
      'viaStudioName': 'Studio A',
    }));
    expect((r.viaStudioId, r.viaStudioName), ('s1', 'Studio A'));
  });

  test('an unknown verdict is malformed', () {
    expect(
      () => Review.fromJson(_view(over: {'verdict': 'banana'})),
      throwsA(isA<ApiException>()),
    );
  });

  test('a missing required field is malformed', () {
    final json = _view()..remove('createdAt');
    expect(() => Review.fromJson(json), throwsA(isA<ApiException>()));
  });

  test('ReviewPage keeps an opaque next cursor', () {
    final page = ReviewPage.fromJson({
      'items': [_view(), {'bookingId': 'broken'}],
      'next': 'abc',
    });
    expect(page.items, hasLength(1));
    expect(page.next, 'abc');
    expect(page.hasMore, isTrue);
    final last = ReviewPage.fromJson({'items': <Object?>[], 'next': null});
    expect(last.next, isNull);
    expect(last.hasMore, isFalse);
  });
}
