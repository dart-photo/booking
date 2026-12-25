// test/data/contracts/safety_repository_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/safety/safety_repository.dart';

void safetyRepositoryContract(
  String label,
  Future<({SafetyRepository repo, String uid})> Function({
    SafetyError? nextError,
  }) create,
) {
  group('$label SafetyRepository contract', () {
    test('block adds user to watchIndex', () async {
      final h = await create();
      final target = 'target_${DateTime.now().microsecondsSinceEpoch}';
      await h.repo.block(target);

      final index = await h.repo
          .watchIndex()
          .firstWhere((i) => i.blockedIds.contains(target));
      expect(index.blockedIds, contains(target));
    });

    test('unblock removes user from watchIndex', () async {
      final h = await create();
      final target = 'target_${DateTime.now().microsecondsSinceEpoch}';
      await h.repo.block(target);
      await h.repo.unblock(target);

      final index = await h.repo
          .watchIndex()
          .firstWhere((i) => !i.blockedIds.contains(target));
      expect(index.blockedIds, isNot(contains(target)));
    });

    test('report returns ReportResult', () async {
      final h = await create();
      final res = await h.repo.report(
        ReportDraft(
          target: ReportTarget.user(uid: 'target_u', name: 'Target User'),
          reason: ReportReason.spam,
          text: 'Spam report test',
        ),
      );
      expect(res.reportId, isNotEmpty);
    });

    test('report with block returns blocked true', () async {
      final h = await create();
      final res = await h.repo.report(
        ReportDraft(
          target: ReportTarget.user(uid: 'target_u_block', name: 'Target Block'),
          reason: ReportReason.harassment,
          block: true,
        ),
      );
      expect(res.blocked, isTrue);
    });

    test('error maps to SafetyError', () async {
      final h = await create(nextError: const SafetyError('limit_exceeded'));
      await expectLater(
        h.repo.block('target_limit'),
        throwsA(
          isA<SafetyError>().having((e) => e.code, 'code', 'limit_exceeded'),
        ),
      );
    });
  });
}
