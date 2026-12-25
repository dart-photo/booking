// test/data/http/http_dispute_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/disputes/http_dispute_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import 'mock_api.dart';

Map<String, Object?> _view(String id, {String status = 'open'}) => {
  'id': id,
  'subjectType': 'booking',
  'subjectId': 'b1',
  'eventId': null,
  'customerId': 'u1',
  'providerId': 'p1',
  'reason': 'no_show',
  'description': 'không đến',
  'evidence': [
    {'fileId': 'e1', 'url': 'https://media.test/e1.jpg?sig=1'},
  ],
  'snapshot': {
    'title': 'Gói',
    'subtitle': '01/11',
    'providerName': 'An',
    'thumbUrl': null,
  },
  'amountHeld': 1000000,
  'status': status,
  'outcome': null,
  'threadId': 'dispute_$id',
  'createdAt': '2026-11-01T08:00:00.000Z',
  'resolvedAt': null,
};

class _FakeUploader implements MediaUploader {
  ({String storagePath, ImagePurpose purpose})? last;
  final List<String> deleted = [];
  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    last = (storagePath: storagePath, purpose: purpose);
    yield const UploadEvent.progress(0.5);
    yield const UploadEvent.done(
      UploadedMedia(url: 'https://cdn.test/e.jpg', storagePath: 'e9', fileId: 'e9'),
    );
  }

  @override
  Future<void> delete(String storagePath) async => deleted.add(storagePath);
}

void main() {
  late FakeRealtimeChannel channel;
  late _FakeUploader uploader;
  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _FakeUploader();
  });

  HttpDisputeRepository make(MockApi mock, {String? uid = 'u1'}) =>
      HttpDisputeRepository(
        api: mock.api(),
        uid: uid,
        channel: channel,
        uploader: uploader,
      );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('uploadEvidence uploads as purpose document and the ref comes back as the file id', () async {
    final repo = make(MockApi());
    final ref = repo.evidenceRef('d1', 'ulid1');
    final events = await repo
        .uploadEvidence(const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'), ref)
        .toList();
    expect(uploader.last!.purpose, ImagePurpose.document);
    expect(events.last.media!.storagePath, 'e9');
  });

  test('open sends evidenceFileIds and returns the dispute id', () async {
    final mock = MockApi({
      'POST /v1/disputes': (_) => (200, _view('d1')),
    });
    final id = await make(mock).open(
      const DisputeDraft(
        disputeId: 'd1',
        subjectType: DisputeSubjectType.booking,
        subjectId: 'b1',
        reason: DisputeReason.noShow,
        description: 'không đến',
        evidencePaths: ['e9'],
      ),
    );
    expect(id, 'd1');
    final body = jsonDecode(mock.requests.single.body) as Map;
    expect(body['evidenceFileIds'], ['e9']);
    expect(body.containsKey('eventId'), isFalse);
    expect(body.containsKey('evidencePaths'), isFalse);
  });

  test('mine → GET /v1/disputes?limit=10 and drops a malformed row', () async {
    final bad = _view('d2')..remove('threadId');
    final mock = MockApi({
      'GET /v1/disputes': (_) => (
        200,
        {
          'items': [_view('d1'), bad],
          'next': null,
        },
      ),
    });
    final list = await make(mock).mine();
    expect(list.map((d) => d.id), ['d1']);
    expect(mock.requests.single.url.queryParameters, {'limit': '10'});
  });

  test('mine without a signed-in user is empty and calls nothing', () async {
    final mock = MockApi();
    expect(await make(mock, uid: null).mine(), isEmpty);
    expect(mock.requests, isEmpty);
  });

  test('watch refetches on dispute:d1 and emits null for a dispute that is not mine', () async {
    var status = 'open';
    final mock = MockApi({
      'GET /v1/disputes/d1': (_) => (200, _view('d1', status: status)),
      'GET /v1/disputes/d2': (_) => (403, apiError('permission_denied')),
    });
    final repo = make(mock);
    final seen = <Dispute?>[];
    final sub = repo.watch('d1').listen(seen.add);
    await settle();
    expect(seen.single!.status, DisputeStatus.open);
    status = 'resolved';
    channel.emit(const ChangeEvent(topic: 'dispute:d1', kind: 'changed'));
    await settle();
    expect(seen.last!.status, DisputeStatus.resolved);
    await sub.cancel();
    expect(await repo.watch('d2').first, isNull);
  });

  test('deleteEvidence → DELETE /v1/files/{id} through the uploader', () async {
    final repo = make(MockApi());
    await repo.deleteEvidence('e9');
    expect(uploader.deleted, ['e9']);
  });

  test('evidenceUrl serves the url the server resolved for a fetched dispute', () async {
    final mock = MockApi({
      'GET /v1/disputes/d1': (_) => (200, _view('d1')),
    });
    final repo = make(mock);
    await repo.watch('d1').first;
    expect(await repo.evidenceUrl('e1'), 'https://media.test/e1.jpg?sig=1');
    expect(mock.requests, hasLength(1));
  });

  test('evidenceUrl of an unseen file reads GET /v1/files/{id}', () async {
    final mock = MockApi({
      'GET /v1/files/e7': (_) => (
        200,
        {'fileId': 'e7', 'status': 'ready', 'url': 'https://media.test/e7.jpg'},
      ),
    });
    expect(await make(mock).evidenceUrl('e7'), 'https://media.test/e7.jpg');
  });

  test('server codes become DisputeError(code)', () async {
    final mock = MockApi({
      'POST /v1/disputes': (_) => (409, apiError('conflict')),
    });
    await expectLater(
      make(mock).open(
        const DisputeDraft(
          disputeId: 'd1',
          subjectType: DisputeSubjectType.booking,
          subjectId: 'b1',
          reason: DisputeReason.noShow,
          description: 'x',
        ),
      ),
      throwsA(isA<DisputeError>().having((e) => e.code, 'code', 'conflict')),
    );
  });
}
