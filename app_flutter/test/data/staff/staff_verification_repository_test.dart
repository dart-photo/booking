import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_verification.dart';
import 'package:photobooking/data/staff/staff_verification_repository.dart';

import '../../support/staff_money_fixtures.dart';
import '../http/mock_api.dart';

void main() {
  test('asks for the two queues only', () async {
    final api = MockApi({
      'GET /v1/staff/verifications': (_) => (
        200,
        pageJson([
          verificationRowJson(
            'v1',
            attempt: 2,
            flags: ['duplicate', 'late'],
            lateHours: 7,
          ),
        ], next: 'c2'),
      ),
    });
    final repo = HttpStaffVerificationRepository(api.api());
    for (final tab in StaffVerificationTab.values) {
      await repo.list(tab);
    }
    final page = await repo.list(StaffVerificationTab.identity, after: 'c1');
    expect(api.requests.map((r) => r.url.queryParameters), [
      {'tab': 'identity'},
      {'tab': 'business'},
      {'tab': 'identity', 'after': 'c1'},
    ]);
    expect(page.next, 'c2');
    final item = page.items.single;
    expect(item.displayName, 'Hoàng Vũ');
    expect(item.providerType, ProviderType.individual);
    expect(item.city, 'Đà Nẵng');
    expect(item.attempt, 2);
    expect((item.duplicate, item.late, item.lateHours), (true, true, 7));
    expect(item.submittedAt, DateTime.utc(2026, 12, 27, 3, 5));
  });

  test('counts', () async {
    final api = MockApi({
      'GET /v1/staff/verifications/counts': (_) => (
        200,
        {
          'identity': 3,
          'business': 1,
          'revoked': 8,
          'identityLate': 1,
          'businessLate': 0,
        },
      ),
    });
    final counts = await HttpStaffVerificationRepository(api.api()).counts();
    expect(StaffVerificationTab.values.map(counts.of), [3, 1]);
  });

  test('no call opens one person', () {
    expect(staffOperations.where((o) => o.$2.contains('verifications')), [
      ('GET', '/v1/staff/verifications'),
      ('GET', '/v1/staff/verifications/counts'),
    ]);
  });
}
