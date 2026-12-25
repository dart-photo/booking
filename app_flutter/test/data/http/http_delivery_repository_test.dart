// test/data/http/http_delivery_repository_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, DebugPrintCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/delivery/delivery_repository.dart';
import 'package:photobooking/data/delivery/delivery_topics.dart';
import 'package:photobooking/data/delivery/http_delivery_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import 'mock_api.dart';

Map<String, Object?> _round(int n, {String bookingId = 'b1'}) => {
  'bookingId': bookingId,
  'round': n,
  'samples': [
    {
      'fileId': 'f1',
      'url': 'https://media.test/f1.jpg?sig=1',
      'thumbUrl': 'https://media.test/f1_t.jpg?sig=1',
      'width': 1200,
      'height': 800,
    },
  ],
  'photoCount': 40,
  'linkHost': 'drive.google.com',
  'note': null,
  'submittedAt': '2026-11-01T08:00:00.000Z',
  'submittedBy': 'p1',
  'decision': null,
};

class _FakeUploader implements MediaUploader {
  ({String storagePath, ImagePurpose purpose})? last;
  final List<String> deleted = [];
  String serverFileId = 'srv1';
  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    last = (storagePath: storagePath, purpose: purpose);
    yield const UploadEvent.progress(0.5);
    yield UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/x.jpg',
        storagePath: serverFileId,
        fileId: serverFileId,
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async => deleted.add(storagePath);
}

void main() {
  late FakeRealtimeChannel channel;
  late _FakeUploader uploader;
  late DebugPrintCallback savedPrint;
  late List<String> logs;

  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _FakeUploader();
    logs = [];
    savedPrint = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m ?? '');
  });
  tearDown(() => debugPrint = savedPrint);

  HttpDeliveryRepository make(MockApi mock) => HttpDeliveryRepository(
    api: mock.api(),
    channel: channel,
    uploader: uploader,
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('the topics are the backend table', () {
    expect(DeliveryTopics.delivery('b1'), 'booking:b1:delivery');
    expect(DeliveryTopics.deliverySamples('b1'), 'booking:b1:delivery_samples');
    expect(DeliveryTopics.review('b1'), 'booking:b1:review');
    expect(DeliveryTopics.dispute('d1'), 'dispute:d1');
    expect(DeliveryTopics.userDisputes('u1'), 'user:u1:disputes');
    expect(DeliveryTopics.support('t1'), 'support:t1');
  });

  test('watchRounds reads GET .../delivery/rounds and refetches on booking:b1:delivery', () async {
    var n = 0;
    final mock = MockApi({
      'GET /v1/bookings/b1/delivery/rounds': (_) {
        n++;
        return (
          200,
          {
            'items': [_round(n)],
          },
        );
      },
    });
    final seen = <List<DeliveryRound>>[];
    final sub = make(mock).watchRounds('b1').listen(seen.add);
    await settle();
    expect(seen.single.single.round, 1);
    expect(seen.single.single.samples.single.path, 'https://media.test/f1.jpg?sig=1');

    channel.emit(const ChangeEvent(topic: 'booking:b1:delivery', kind: 'changed'));
    await settle();
    expect(seen.last.single.round, 2);
    await sub.cancel();
  });

  test('watchRounds keeps the other rounds when one row is malformed and reports it', () async {
    final bad = _round(2)..remove('submittedAt');
    final mock = MockApi({
      'GET /v1/bookings/b1/delivery/rounds': (_) => (
        200,
        {
          'items': [_round(1), bad],
        },
      ),
    });
    final seen = <List<DeliveryRound>>[];
    final sub = make(mock).watchRounds('b1').listen(seen.add);
    await settle();
    expect(seen.single.map((r) => r.round), [1]);
    expect(logs.single, startsWith('delivery rounds: dropped row'));
    await sub.cancel();
  });

  test('watchLink emits null for locked and the link once unlocked', () async {
    Object? body = {'link': null};
    final mock = MockApi({
      'GET /v1/bookings/b1/delivery/link': (_) => (200, body),
    });
    final seen = <DeliveryLink?>[];
    final sub = make(mock).watchLink('b1').listen(seen.add);
    await settle();
    expect(seen, [null]);
    body = {
      'link': {
        'link': 'https://drive.google.com/x',
        'round': 1,
        'unlockedAt': '2026-11-02T08:00:00.000Z',
      },
    };
    channel.emit(const ChangeEvent(topic: 'booking:b1:delivery', kind: 'changed'));
    await settle();
    expect(seen.last!.link, 'https://drive.google.com/x');
    await sub.cancel();
  });

  test('watchLink treats permission_denied as no link', () async {
    final mock = MockApi({
      'GET /v1/bookings/b1/delivery/link': (_) =>
          (403, apiError('permission_denied')),
    });
    expect(await make(mock).watchLink('b1').first, isNull);
  });

  test('watchStagedSamples reads .../delivery/samples on the delivery_samples topic', () async {
    var n = 0;
    final mock = MockApi({
      'GET /v1/bookings/b1/delivery/samples': (_) {
        n++;
        return (
          200,
          {
            'items': [
              {
                'fileId': 'f$n',
                'status': 'processing',
                'failure': null,
                'thumbUrl': null,
                'width': null,
                'height': null,
              },
              {
                'fileId': 'g$n',
                'status': 'failed',
                'failure': 'unreadable',
                'thumbUrl': null,
                'width': null,
                'height': null,
              },
            ],
          },
        );
      },
    });
    final seen = <List<StagedSample>>[];
    final sub = make(mock).watchStagedSamples('b1').listen(seen.add);
    await settle();
    expect(seen.single[0].status, SampleStatus.processing);
    expect(seen.single[1].failure, 'unreadable');
    // A change of the delivery topic does not refetch the samples.
    channel.emit(const ChangeEvent(topic: 'booking:b1:delivery', kind: 'changed'));
    await settle();
    expect(seen, hasLength(1));
    channel.emit(const ChangeEvent(topic: 'booking:b1:delivery_samples', kind: 'changed'));
    await settle();
    expect(seen.last[0].fileId, 'f2');
    await sub.cancel();
  });

  test('submit posts sampleIds, link and photoCount with an Idempotency-Key and returns the round', () async {
    final mock = MockApi({
      'POST /v1/bookings/b1/delivery/submit': (r) => (200, {'round': 2}),
    });
    final round = await make(mock).submit(
      bookingId: 'b1',
      sampleIds: ['f1', 'f2'],
      link: 'https://drive.google.com/x',
      photoCount: 40,
      note: 'ok',
    );
    expect(round, 2);
    final req = mock.requests.single;
    expect(req.headers['idempotency-key'], isNotEmpty);
    expect(jsonDecode(req.body), {
      'sampleIds': ['f1', 'f2'],
      'link': 'https://drive.google.com/x',
      'photoCount': 40,
      'note': 'ok',
    });
  });

  test('submit leaves note out when absent', () async {
    final mock = MockApi({
      'POST /v1/bookings/b1/delivery/submit': (r) => (200, {'round': 1}),
    });
    await make(mock).submit(
      bookingId: 'b1',
      sampleIds: ['f1'],
      link: 'https://x.test',
      photoCount: 1,
    );
    expect(
      (jsonDecode(mock.requests.single.body) as Map).containsKey('note'),
      isFalse,
    );
  });

  test('approve, requestRevision and answerExtraRound hit their paths', () async {
    final mock = MockApi({
      'POST /v1/bookings/b1/delivery/approve': (_) =>
          (200, {'status': 'approved'}),
      'POST /v1/bookings/b1/delivery/request-revision': (_) =>
          (200, {'status': 'revision_requested'}),
      'POST /v1/bookings/b1/delivery/answer-extra-round': (_) =>
          (200, {'status': 'delivered'}),
    });
    final repo = make(mock);
    await repo.approve('b1');
    await repo.requestRevision(
      bookingId: 'b1',
      note: 'sáng quá',
      photoNotes: const [DeliveryPhotoNote(sampleIndex: 0, note: 'tối')],
      extra: true,
    );
    await repo.answerExtraRound(bookingId: 'b1', grant: false);
    expect(mock.calls, [
      'POST /v1/bookings/b1/delivery/approve',
      'POST /v1/bookings/b1/delivery/request-revision',
      'POST /v1/bookings/b1/delivery/answer-extra-round',
    ]);
    expect(jsonDecode(mock.requests[1].body), {
      'note': 'sáng quá',
      'photoNotes': [
        {'sampleIndex': 0, 'note': 'tối'},
      ],
      'extra': true,
    });
    expect(jsonDecode(mock.requests[2].body), {'grant': false});
  });

  test('uploadSample uploads as delivery_sample, attaches with PUT, emits progress then done', () async {
    final mock = MockApi({
      'PUT /v1/bookings/b1/delivery/samples/srv1': (_) => (
        200,
        {
          'fileId': 'srv1',
          'status': 'ready',
          'failure': null,
          'thumbUrl': 'https://media.test/srv1_t.jpg',
          'width': 800,
          'height': 600,
        },
      ),
    });
    final events = await make(mock)
        .uploadSample(
          bookingId: 'b1',
          uploaderId: 'p1',
          fileId: 'local1',
          image: const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        )
        .toList();
    expect(uploader.last!.purpose, ImagePurpose.deliverySample);
    expect(events.map((e) => e.isDone), [false, true]);
    expect(mock.calls, ['PUT /v1/bookings/b1/delivery/samples/srv1']);
  });

  test('a local file id stands for the server file id in staged samples, submit and discard', () async {
    final mock = MockApi({
      'PUT /v1/bookings/b1/delivery/samples/srv1': (_) => (
        200,
        {
          'fileId': 'srv1',
          'status': 'processing',
          'failure': null,
          'thumbUrl': null,
          'width': null,
          'height': null,
        },
      ),
      'GET /v1/bookings/b1/delivery/samples': (_) => (
        200,
        {
          'items': [
            {
              'fileId': 'srv1',
              'status': 'ready',
              'failure': null,
              'thumbUrl': 'https://media.test/t.jpg',
              'width': 10,
              'height': 10,
            },
            {
              'fileId': 'older',
              'status': 'ready',
              'failure': null,
              'thumbUrl': null,
              'width': 10,
              'height': 10,
            },
          ],
        },
      ),
      'POST /v1/bookings/b1/delivery/submit': (_) => (200, {'round': 1}),
      'DELETE /v1/bookings/b1/delivery/samples/srv1': (_) => (204, null),
    });
    final repo = make(mock);
    await repo
        .uploadSample(
          bookingId: 'b1',
          uploaderId: 'p1',
          fileId: 'local1',
          image: const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        )
        .toList();
    final staged = await repo.watchStagedSamples('b1').first;
    expect(staged.map((s) => s.fileId), ['local1', 'older']);
    await repo.submit(
      bookingId: 'b1',
      sampleIds: ['local1', 'older'],
      link: 'https://x.test',
      photoCount: 2,
    );
    expect(
      (jsonDecode(mock.requests[2].body) as Map)['sampleIds'],
      ['srv1', 'older'],
    );
    await repo.discardSample(bookingId: 'b1', uploaderId: 'p1', fileId: 'local1');
    expect(mock.calls.last, 'DELETE /v1/bookings/b1/delivery/samples/srv1');
  });

  test('a staged-samples refetch that lands before the attach PUT returns still shows the local id', () async {
    final release = Completer<void>();
    final client = MockClient((req) async {
      if (req.method == 'PUT') {
        await release.future;
        return jsonResponse(200, {
          'fileId': 'srv1',
          'status': 'processing',
          'failure': null,
          'thumbUrl': null,
          'width': null,
          'height': null,
        });
      }
      return jsonResponse(200, {
        'items': [
          {
            'fileId': 'srv1',
            'status': 'processing',
            'failure': null,
            'thumbUrl': null,
            'width': null,
            'height': null,
          },
        ],
      });
    });
    final repo = HttpDeliveryRepository(
      api: ApiClient(
        baseUrl: Uri.parse('http://api.test'),
        tokens: const StaticIdTokenSource('t0'),
        client: client,
      ),
      channel: channel,
      uploader: uploader,
    );
    final upload = repo
        .uploadSample(
          bookingId: 'b1',
          uploaderId: 'p1',
          fileId: 'local1',
          image: const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        )
        .toList();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // The attach PUT is in flight; the realtime refetch reads the sample.
    final staged = await repo.watchStagedSamples('b1').first;
    expect(staged.single.fileId, 'local1');
    release.complete();
    await upload;
  });

  test('a failed attach forgets the local id again', () async {
    final mock = MockApi({
      'PUT /v1/bookings/b1/delivery/samples/srv1': (_) =>
          (409, apiError('not_ready')),
      'GET /v1/bookings/b1/delivery/samples': (_) => (
        200,
        {
          'items': [
            {
              'fileId': 'srv1',
              'status': 'ready',
              'failure': null,
              'thumbUrl': null,
              'width': 1,
              'height': 1,
            },
          ],
        },
      ),
    });
    final repo = make(mock);
    await repo
        .uploadSample(
          bookingId: 'b1',
          uploaderId: 'p1',
          fileId: 'local1',
          image: const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        )
        .toList()
        .then<void>((_) {}, onError: (Object _) {});
    expect((await repo.watchStagedSamples('b1').first).single.fileId, 'srv1');
  });

  test('discardSample → DELETE .../samples/f1', () async {
    final mock = MockApi({
      'DELETE /v1/bookings/b1/delivery/samples/f1': (_) => (204, null),
    });
    await make(mock).discardSample(bookingId: 'b1', uploaderId: 'p1', fileId: 'f1');
    expect(mock.calls, ['DELETE /v1/bookings/b1/delivery/samples/f1']);
  });

  test('a failed attach is a DeliveryException on the upload stream', () async {
    final mock = MockApi({
      'PUT /v1/bookings/b1/delivery/samples/srv1': (_) =>
          (409, apiError('not_ready')),
    });
    await expectLater(
      make(mock)
          .uploadSample(
            bookingId: 'b1',
            uploaderId: 'p1',
            fileId: 'local1',
            image: const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
          )
          .toList(),
      throwsA(isA<DeliveryException>()),
    );
  });

  group('errors', () {
    Future<Object> failWith(int status, String code) async {
      final mock = MockApi({
        'POST /v1/bookings/b1/delivery/approve': (_) =>
            (status, apiError(code)),
      });
      try {
        await make(mock).approve('b1');
      } catch (e) {
        return e;
      }
      fail('did not throw');
    }

    test('409 conflict → DeliveryException(conflict)', () async {
      final e = await failWith(409, 'conflict');
      expect(e, isA<DeliveryException>());
      expect(deliveryErrorOf(e), DeliveryErrorCode.conflict);
      expect((e as DeliveryException).code, 'conflict');
    });

    test('403 → permissionDenied', () async {
      expect(
        deliveryErrorOf(await failWith(403, 'permission_denied')),
        DeliveryErrorCode.permissionDenied,
      );
    });

    test('the other server codes map as the Firestore adapter did', () async {
      expect(deliveryErrorOf(await failWith(409, 'not_ready')), DeliveryErrorCode.notReady);
      expect(deliveryErrorOf(await failWith(409, 'not_eligible')), DeliveryErrorCode.notEligible);
      expect(deliveryErrorOf(await failWith(404, 'not_found')), DeliveryErrorCode.notFound);
      expect(deliveryErrorOf(await failWith(400, 'invalid_argument')), DeliveryErrorCode.invalidArgument);
      expect(deliveryErrorOf(await failWith(500, 'internal')), DeliveryErrorCode.unknown);
    });

    test('a dropped connection is network', () async {
      final repo = HttpDeliveryRepository(
        api: ApiClient(
          baseUrl: Uri.parse('http://api.test'),
          tokens: const StaticIdTokenSource('t0'),
          client: MockClient((_) async => throw http.ClientException('down')),
        ),
        channel: channel,
        uploader: uploader,
      );
      final e = await repo.approve('b1').then<Object>((_) => 'ok', onError: (Object e) => e);
      expect(deliveryErrorOf(e), DeliveryErrorCode.network);
    });
  });

  test('imageUrl returns the url unchanged', () async {
    final repo = make(MockApi());
    expect(await repo.imageUrl('https://media.test/a.jpg?sig=1'), 'https://media.test/a.jpg?sig=1');
  });
}
