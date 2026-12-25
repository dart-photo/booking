// be#55 Task 15: Dispute reads the wire shape DisputeView (evidence by file id).
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/http/api_client.dart';

import '../http/contract_schema.dart';

Map<String, dynamic> get _disputes =>
    (contractWorld['delivery'] as Map)['disputes'] as Map<String, dynamic>;

Map<String, dynamic> _view({Map<String, dynamic>? over}) {
  final open = _disputes['open'] as Map<String, dynamic>;
  return {
    'id': open['id'],
    'subjectType': 'booking',
    'subjectId': open['bookingId'],
    'eventId': null,
    'customerId': contractWorld['customer'],
    'providerId': 'ctr_photographer',
    'reason': open['reason'],
    'description': open['description'],
    'evidence': [
      {
        'fileId': open['evidenceFileId'],
        'url': 'https://media.test/e.jpg?sig=1',
      },
    ],
    'snapshot': {
      'title': 'Chụp ảnh cưới',
      'subtitle': '01/11',
      'providerName': 'An',
      'thumbUrl': null,
    },
    'amountHeld': 1000000,
    'status': 'open',
    'outcome': null,
    'threadId': 'dispute_${open['id']}',
    'createdAt': '2026-11-01T08:00:00.000Z',
    'resolvedAt': null,
    ...?over,
  };
}

void main() {
  test('Dispute.fromJson of the open world dispute', () {
    final json = _view();
    golden(json, 'DisputeView');
    final d = Dispute.fromJson(json);
    expect(d.id, 'ctr_dispute_open');
    expect(d.subjectId, 'ctr_b_disputed');
    expect(d.reason, DisputeReason.photosMissing);
    // Evidence is held by file id (F22), the url the server resolved beside it.
    expect(d.evidencePaths, ['ctr_file_dispute_evidence']);
    expect(d.evidenceUrls['ctr_file_dispute_evidence'],
        'https://media.test/e.jpg?sig=1');
    expect(d.title, 'Chụp ảnh cưới');
    expect(d.providerName, 'An');
    expect(d.thumbUrl, isNull);
    expect(d.status, DisputeStatus.open);
    expect(d.outcome, isNull);
    expect(d.createdAt.isUtc, isTrue);
    expect(d.resolvedAt, isNull);
  });

  test('Dispute.fromJson of a resolved dispute with an outcome', () {
    final json = _view(over: {
      'status': 'resolved',
      'evidence': <Object?>[],
      'outcome': {
        'kind': 'split',
        'refundPercent': 50,
        'refundAmount': 500000,
        'releaseAmount': 500000,
        'note': 'ok',
        'decidedAt': '2026-11-03T08:00:00.000Z',
      },
      'resolvedAt': '2026-11-03T08:00:00.000Z',
    });
    golden(json, 'DisputeView');
    final d = Dispute.fromJson(json);
    expect(d.status, DisputeStatus.resolved);
    expect(d.outcome!.kind, DisputeOutcomeKind.split);
    expect(d.outcome!.refundAmount, 500000);
    expect(d.outcome!.decidedAt.isUtc, isTrue);
    expect(d.resolvedAt, DateTime.utc(2026, 11, 3, 8));
    expect(d.evidencePaths, isEmpty);
  });

  test('an unreadable evidence url stays null, an unknown reason reads other', () {
    final d = Dispute.fromJson(_view(over: {
      'reason': 'something_new',
      'evidence': [
        {'fileId': 'f1', 'url': null},
      ],
    }));
    expect(d.reason, DisputeReason.other);
    expect(d.evidencePaths, ['f1']);
    expect(d.evidenceUrls['f1'], isNull);
  });

  test('a missing required field is malformed', () {
    final json = _view()..remove('customerId');
    expect(
      () => Dispute.fromJson(json),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'malformed')),
    );
  });
}
