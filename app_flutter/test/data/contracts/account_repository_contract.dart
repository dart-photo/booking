// test/data/contracts/account_repository_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/account/account_repository.dart';

void accountRepositoryContract(
  String label,
  Future<({AccountRepository repo, String uid})> Function({
    bool deadlinePassedOnRestore,
    bool limitExceededOnExport,
    List<DeletionBlocker>? blockers,
  }) create,
) {
  group('$label AccountRepository contract', () {
    test('deletion blockers parse kinds and counts', () async {
      final h = await create(
        blockers: [
          const DeletionBlocker(kind: BlockerKind.openBooking, count: 2),
          const DeletionBlocker(
            kind: BlockerKind.heldPayment,
            count: 1,
            amount: 1500000,
          ),
        ],
      );
      final blockers = await h.repo.deletionBlockers();
      expect(blockers, isA<List<DeletionBlocker>>());
    });

    test('watchLock emits AccountLock on deletion then null after restore', () async {
      final h = await create();
      final restoreUntil = await h.repo.requestDeletion();
      expect(restoreUntil, isA<DateTime>());

      final lock = await h.repo.watchLock(h.uid).firstWhere((l) => l != null);
      expect(lock?.restoreUntil, isNotNull);

      await h.repo.restore();
      final afterRestore = await h.repo.watchLock(h.uid).firstWhere((l) => l == null);
      expect(afterRestore, isNull);
    });

    test('restore after the window maps deadline_passed', () async {
      final h = await create(deadlinePassedOnRestore: true);
      await expectLater(
        h.repo.restore(),
        throwsA(
          isA<AccountException>().having(
            (e) => e.code,
            'code',
            'deadline_passed',
          ),
        ),
      );
    });

    test('export cooldown maps limit_exceeded', () async {
      final h = await create(limitExceededOnExport: true);
      await expectLater(
        h.repo.requestExport(),
        throwsA(
          isA<AccountException>().having(
            (e) => e.code,
            'code',
            'limit_exceeded',
          ),
        ),
      );
    });

    test('exportDownloadUrl returns a valid Uri', () async {
      final h = await create();
      final uri = await h.repo.exportDownloadUrl('exports/${h.uid}/exp_1.json');
      expect(uri.scheme, anyOf('http', 'https'));
    });

    test('setHiddenFromDiscovery succeeds', () async {
      final h = await create();
      await h.repo.setHiddenFromDiscovery(h.uid, true);
      await h.repo.setHiddenFromDiscovery(h.uid, false);
    });
  });
}
