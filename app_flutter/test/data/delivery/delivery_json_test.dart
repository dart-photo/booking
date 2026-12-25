// be#55 Task 15: the delivery models read the wire shapes of
// api/schemas/delivery.yaml (snapshot in test/data/contracts/openapi.yaml).
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/http/api_client.dart';

import '../http/contract_schema.dart';

Map<String, dynamic> get _delivery =>
    contractWorld['delivery'] as Map<String, dynamic>;
String get _bookingId =>
    ((_delivery['bookings'] as Map)['delivered'] as Map)['id'] as String;

Map<String, dynamic> _sample(int i) => {
  'fileId': 'f$i',
  'url': 'https://media.test/s$i.jpg?sig=1',
  'thumbUrl': 'https://media.test/s${i}_t.jpg?sig=1',
  'width': 1200,
  'height': 800,
};

Map<String, dynamic> _round({Object? decision}) => {
  'bookingId': _bookingId,
  'round': 1,
  'samples': [for (var i = 0; i < _delivery['samples']; i++) _sample(i)],
  'photoCount': 40,
  'linkHost': 'drive.google.com',
  'note': null,
  'submittedAt': '2026-11-01T08:00:00.000Z',
  'submittedBy': 'ctr_photographer',
  'decision': decision,
};

void main() {
  test('DeliveryRound.fromJson: samples hold the server url and the file id', () {
    final json = _round();
    golden(json, 'DeliveryRound');
    final r = DeliveryRound.fromJson(json);
    expect(r.bookingId, _bookingId);
    expect(r.samples, hasLength(3));
    // The field the UI loads the image from holds the resolved url (F22).
    expect(r.samples[0].path, 'https://media.test/s0.jpg?sig=1');
    expect(r.samples[0].thumbPath, 'https://media.test/s0_t.jpg?sig=1');
    expect(r.samples[0].fileId, 'f0');
    expect(r.samples[0].width, 1200);
    expect(r.submittedAt.isUtc, isTrue);
    expect(r.note, isNull);
    expect(r.decision, isNull);
  });

  test('DeliveryRound.fromJson: a decision with photo notes', () {
    final json = _round(decision: {
      'kind': 'request_revision',
      'note': 'Thiếu ảnh',
      'photoNotes': [
        {'sampleIndex': 1, 'note': 'Sáng quá'},
      ],
      'at': '2026-11-02T08:00:00.000Z',
      'auto': false,
      'extra': true,
    });
    golden(json, 'DeliveryRound');
    final d = DeliveryRound.fromJson(json).decision!;
    expect(d.kind, 'request_revision');
    expect(d.photoNotes.single.sampleIndex, 1);
    expect(d.extra, isTrue);
    expect(d.at, DateTime.utc(2026, 11, 2, 8));
  });

  test('DeliveryRound.fromJson: a null thumbUrl reads as an empty thumb', () {
    final json = _round();
    ((json['samples'] as List)[0] as Map)['thumbUrl'] = null;
    final r = DeliveryRound.fromJson(json);
    expect(r.samples[0].thumbPath, '');
  });

  test('DeliveryRound.fromJson: a missing required field is malformed', () {
    final json = _round()..remove('submittedAt');
    expect(
      () => DeliveryRound.fromJson(json),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'malformed')),
    );
  });

  test('DeliveryLink.fromJson', () {
    final json = {
      'link': 'https://drive.google.com/x',
      'round': 2,
      'unlockedAt': '2026-11-03T08:00:00.000Z',
    };
    golden({'link': json}, 'DeliveryLinkView');
    final l = DeliveryLink.fromJson(json);
    expect(l.link, 'https://drive.google.com/x');
    expect(l.round, 2);
    expect(l.unlockedAt!.isUtc, isTrue);
    expect(
      DeliveryLink.fromJson({...json, 'unlockedAt': null}).unlockedAt,
      isNull,
    );
  });

  test('StagedSample.fromJson: ready, processing and failed', () {
    final ready = {
      'fileId': 'f1',
      'status': 'ready',
      'failure': null,
      'thumbUrl': 'https://media.test/t.jpg',
      'width': 10,
      'height': 20,
    };
    golden({'items': [ready]}, 'StagedSampleList');
    final s = StagedSample.fromJson(ready);
    expect(s.fileId, 'f1');
    expect(s.status, SampleStatus.ready);
    expect(s.thumbPath, 'https://media.test/t.jpg');
    expect(s.failure, isNull);

    final failed = StagedSample.fromJson({
      ...ready,
      'status': 'failed',
      'failure': 'too_large',
      'thumbUrl': null,
    });
    expect(failed.status, SampleStatus.failed);
    expect(failed.failure, 'too_large');
    expect(failed.thumbPath, isNull);

    final processing = StagedSample.fromJson({
      ...ready,
      'status': 'processing',
      'thumbUrl': null,
      'width': null,
      'height': null,
    });
    expect(processing.status, SampleStatus.processing);
  });
}
