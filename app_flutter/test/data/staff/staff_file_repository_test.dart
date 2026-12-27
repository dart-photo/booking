import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';

import '../http/mock_api.dart';

const _route = 'POST /v1/staff/platform/file-urls';

void main() {
  const signed = 'https://files.test/a.jpg?sig=s3cret';

  test('only dispute evidence and award proofs can be opened', () {
    expect(
      {for (final kind in StaffFileKind.values) kind.code},
      {'dispute_evidence', 'award_proof'},
    );
  });

  test('sends the kind, the entity and the file; asks once', () async {
    final api = MockApi({
      _route: (_) =>
          (200, {'url': signed, 'expiresAt': '2026-12-27T08:05:00.000Z'}),
    });
    final link = await HttpStaffFileRepository(api.api())
        .open(StaffFileKind.disputeEvidence, entityId: 'd1', fileId: 'f1');
    expect(link.url, Uri.parse(signed));
    expect(link.expiresAt, DateTime.utc(2026, 12, 27, 8, 5));
    expect(link.toString(), isNot(contains('s3cret')));
    expect(api.calls, [_route]);
    expect(jsonDecode(api.requests.single.body), {
      'kind': 'dispute_evidence',
      'entityId': 'd1',
      'fileId': 'f1',
    });
  });

  test('refuses an answer that is not a web link', () async {
    for (final url in ['file:///etc/hosts', 'a.jpg', '', null]) {
      final api = MockApi({
        _route: (_) =>
            (200, {'url': url, 'expiresAt': '2026-12-27T08:05:00.000Z'}),
      });
      await expectLater(
        HttpStaffFileRepository(api.api())
            .open(StaffFileKind.awardProof, entityId: 'a1', fileId: 'f1'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            ApiException.malformed,
          ),
        ),
        reason: '$url',
      );
    }
  });
}
