// test/data/http/http_review_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/review/http_review_repository.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

import 'mock_api.dart';

Map<String, Object?> _view({
  String bookingId = 'b1',
  String subjectType = 'photographer',
  String subjectId = 'p1',
  String text = 'tốt',
  String? photoPostId,
}) => {
  'bookingId': bookingId,
  'subjectType': subjectType,
  'subjectId': subjectId,
  'customerId': 'u1',
  'customerName': 'Lan',
  'serviceName': 'Gói',
  'bookingDay': '2026-11-02',
  'verdict': 'tomato',
  'hits': 3,
  'reasons': <String>[],
  'text': text,
  'photos': <Object?>[],
  'photoPostId': photoPostId,
  'createdAt': '2026-11-03T00:00:00.000Z',
};

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpReviewRepository make(MockApi mock) =>
      HttpReviewRepository(api: mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchReview emits null, then the review after a booking:b1:review event', () async {
    Object? body = {'review': null, 'studioReview': null};
    final mock = MockApi({
      'GET /v1/bookings/b1/review': (_) => (200, body),
    });
    final seen = <Review?>[];
    final sub = make(mock).watchReview('b1').listen(seen.add);
    await settle();
    expect(seen, [null]);
    body = {'review': _view(), 'studioReview': null};
    channel.emit(const ChangeEvent(topic: 'booking:b1:review', kind: 'changed'));
    await settle();
    expect(seen.last!.text, 'tốt');
    expect(seen.last!.verdict, Verdict.tomato);
    await sub.cancel();
  });

  test('watchReview(<id>_studio) reads the base booking and emits its studioReview, live on booking:<id>:review', () async {
    Object? body = {'review': _view(), 'studioReview': null};
    final mock = MockApi({
      'GET /v1/bookings/b1/review': (_) => (200, body),
    });
    final seen = <Review?>[];
    final sub = make(mock).watchReview(studioReviewDocId('b1')).listen(seen.add);
    await settle();
    expect(mock.calls, ['GET /v1/bookings/b1/review']);
    expect(seen, [null]);
    expect(channel.listenersFor('booking:b1:review'), 1);
    body = {
      'review': _view(),
      'studioReview': _view(subjectType: 'studio', subjectId: 's1', text: 'studio tốt'),
    };
    channel.emit(const ChangeEvent(topic: 'booking:b1:review', kind: 'changed'));
    await settle();
    expect(seen.last!.subjectType, 'studio');
    expect(seen.last!.subjectId, 's1');
    expect(seen.last!.text, 'studio tốt');
    await sub.cancel();
  });

  test('reviewFromJson maps photoPostId; null maps to null', () {
    expect(reviewFromJson(_view(photoPostId: 'post9')).photoPostId, 'post9');
    expect(reviewFromJson(_view()).photoPostId, isNull);
  });

  test('forPhotographer(after: next) sends ?after and ?limit and returns next', () async {
    final mock = MockApi({
      'GET /v1/photographers/p1/reviews': (r) {
        return (
          200,
          {
            'items': [_view()],
            'next': r.url.queryParameters['after'] == null ? 'c2' : null,
          },
        );
      },
    });
    final repo = make(mock);
    final first = await repo.forPhotographer('p1', limit: 5);
    expect(first.next, 'c2');
    expect(first.hasMore, isTrue);
    expect(mock.requests.last.url.queryParameters, {'limit': '5'});
    final second = await repo.forPhotographer('p1', after: 'c2', limit: 5);
    expect(second.next, isNull);
    expect(mock.requests.last.url.queryParameters, {'after': 'c2', 'limit': '5'});
  });

  test('submit maps photos to {fileId, w, h, blurHash}, omits studio, sends an Idempotency-Key and returns postId', () async {
    final mock = MockApi({
      'POST /v1/bookings/b1/review': (_) =>
          (200, {'review': _view(), 'postId': 'post1'}),
    });
    final postId = await make(mock).submit(
      bookingId: 'b1',
      verdict: Verdict.brick,
      hits: 2,
      reasons: const [ReviewReason.late],
      text: 'trễ',
      photos: const [
        ReviewPhoto(
          url: 'https://x',
          storagePath: 'file1',
          blurHash: 'LEHV6n',
          width: 800,
          height: 600,
        ),
      ],
    );
    expect(postId, 'post1');
    final req = mock.requests.single;
    expect(req.headers['idempotency-key'], isNotEmpty);
    final body = jsonDecode(req.body) as Map;
    expect(body['photos'], [
      {'fileId': 'file1', 'w': 800, 'h': 600, 'blurHash': 'LEHV6n'},
    ]);
    expect(body['reasons'], ['late']);
    expect(body.containsKey('studio'), isFalse);
  });

  test('submit sends the studio block when given', () async {
    final mock = MockApi({
      'POST /v1/bookings/b1/review': (_) =>
          (200, {'review': _view(), 'postId': null}),
    });
    final postId = await make(mock).submit(
      bookingId: 'b1',
      verdict: Verdict.tomato,
      hits: 1,
      reasons: const [],
      text: 'ok',
      studio: const StudioReviewDraft(verdict: Verdict.tomato, hits: 1, text: 'ok'),
    );
    expect(postId, isNull);
    expect((jsonDecode(mock.requests.single.body) as Map)['studio'], {
      'verdict': 'tomato',
      'hits': 1,
      'reasons': <String>[],
      'text': 'ok',
    });
  });

  test('server codes map to ReviewErrorCode', () async {
    Future<ReviewErrorCode> code(int status, String c) async {
      final mock = MockApi({
        'POST /v1/bookings/b1/review': (_) => (status, apiError(c)),
      });
      try {
        await make(mock).submit(
          bookingId: 'b1',
          verdict: Verdict.tomato,
          hits: 1,
          reasons: const [],
          text: 'x',
        );
      } on ReviewException catch (e) {
        return e.code;
      }
      fail('did not throw');
    }

    expect(await code(409, 'conflict'), ReviewErrorCode.conflict);
    expect(await code(409, 'not_eligible'), ReviewErrorCode.notEligible);
    expect(await code(403, 'permission_denied'), ReviewErrorCode.permissionDenied);
    expect(await code(404, 'not_found'), ReviewErrorCode.notFound);
    expect(await code(400, 'invalid_argument'), ReviewErrorCode.invalidArgument);
    expect(await code(500, 'internal'), ReviewErrorCode.unknown);
  });

  test('contact_leak maps to ReviewErrorCode.contactLeak with details.field (be#18)', () async {
    Future<ReviewException> refused(String field) async {
      final mock = MockApi({
        'POST /v1/bookings/b1/review': (_) => (
          422,
          {...apiError('contact_leak'), 'details': {'field': field}},
        ),
      });
      try {
        await make(mock).submit(
          bookingId: 'b1',
          verdict: Verdict.tomato,
          hits: 1,
          reasons: const [],
          text: 'ib zalo em nhé',
        );
      } on ReviewException catch (e) {
        return e;
      }
      fail('did not throw');
    }

    final text = await refused('text');
    expect(text.code, ReviewErrorCode.contactLeak);
    expect(text.field, 'text');
    final studio = await refused('studio.text');
    expect(studio.code, ReviewErrorCode.contactLeak);
    expect(studio.field, 'studio.text');
  });
}
