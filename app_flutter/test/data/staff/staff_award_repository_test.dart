import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/award/award.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_award.dart';
import 'package:photobooking/data/staff/staff_award_repository.dart';

import '../../support/staff_award_world.dart';
import '../http/mock_api.dart';

const _root = '/v1/staff/awards';

void main() {
  late MockApi api;
  late HttpStaffAwardRepository repo;

  setUp(() {
    api = MockApi();
    repo = HttpStaffAwardRepository(api.api());
  });

  test('every pending award, oldest first, over all pages', () async {
    api.routes['GET $_root'] = (r) => r.url.queryParameters['after'] == null
        ? (
            200,
            {
              'items': [awardJson('a1'), awardJson('a2')],
              'next': 'c2',
            },
          )
        : (
            200,
            {
              'items': [awardJson('a2'), awardJson('a3')],
              'next': null,
            },
          );
    expect(await repo.pending(), ['a1', 'a2', 'a3']);
    expect(api.requests.first.url.queryParameters['tab'], 'pending');
    expect(api.requests.last.url.queryParameters['tab'], 'pending');
    expect(api.requests.last.url.queryParameters['after'], 'c2');
  });

  test('one award with its proofs', () async {
    api.routes['GET $_root/a1'] = (_) => (
      200,
      awardJson(
        'a1',
        status: 'needs_info',
        reviewedBy: 'u9',
        files: ['x.JPG', 'y.pdf', 'z.webp', 'none'],
        links: [
          ('https://worldphoto.org/2025', 'worldphoto.org'),
          ('http://old.test/a', 'fake.test'),
          ('javascript:alert(1)', 'bad'),
          ('tel:113', 'bad'),
          ('https:///nohost', 'bad'),
        ],
      ),
    );
    final a = await repo.award('a1');
    expect((a.id, a.competition, a.year), ('a1', 'Sony World a1', 2025));
    expect(a.category, 'Kiến trúc');
    expect(a.result, AwardResult.finalist);
    expect(a.status, StaffAwardStatus.needsInfo);
    expect(a.reviewedBy, 'u9');
    expect(a.applicantName, 'Hoàng Vũ');
    expect(a.approvedCount, 1);
    expect(a.workTitle, 'Mái ngói Hội An');
    expect(
      [for (final f in a.files) (f.id, f.isImage)],
      [('a1-f0', true), ('a1-f1', false), ('a1-f2', true), ('a1-f3', false)],
    );
    // Only web links, under the domain that really opens.
    expect(
      [for (final link in a.links) link.host],
      ['worldphoto.org', 'old.test'],
    );
  });

  test('files without their ids are malformed', () async {
    api.routes['GET $_root/a1'] = (_) =>
        (200, {...awardJson('a1'), 'fileIds': <String>[]});
    await expectLater(
      repo.award('a1'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'malformed')),
    );
  });

  test('a review sends the action, the note unless it approves, and no '
      'key', () async {
    api.routes['POST $_root/a1/review'] = (_) => (200, {'status': 'approved'});
    Object? sent() => jsonDecode(api.requests.last.body);
    await repo.review('a1', StaffAwardAction.approve);
    expect(sent(), {'action': 'approve'});
    await repo.review('a1', StaffAwardAction.needsInfo, note: 'Thiếu ảnh');
    expect(sent(), {'action': 'needs_info', 'note': 'Thiếu ảnh'});
    await repo.review('a1', StaffAwardAction.reject, note: 'Không khớp');
    expect(sent(), {'action': 'reject', 'note': 'Không khớp'});
    for (final r in api.requests) {
      expect(r.headers.keys, isNot(contains('idempotency-key')));
    }
  });

  test('the phone has three decisions', () {
    expect(
      [for (final a in StaffAwardAction.values) a.code],
      ['approve', 'needs_info', 'reject'],
    );
  });
}
