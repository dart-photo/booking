// test/data/contracts/normalisation_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/data/money/normalisation_repository.dart';

/// [uid] is a caller with no staff proposal waiting: the contract world has
/// none, so the cases that answer a proposal use ids that do not exist.
void normalisationRepositoryContract(
  String label,
  Future<NormalisationRepository> Function(String uid) create, {
  required String uid,
}) {
  group('$label NormalisationRepository contract', () {
    test('the status has the free orders and a checklist', () async {
      final repo = await create(uid);
      final s = await repo.watchStatus(uid).first;
      expect(s.freeOrdersTotal, greaterThan(0));
      expect(s.freeOrdersLeft, inInclusiveRange(0, s.freeOrdersTotal));
      expect(s.items, isNotEmpty);
      expect(s.items.map((i) => i.code).toSet().length, s.items.length);
      for (final i in s.items) {
        expect(i.met || i.via == null, isTrue, reason: 'via only once met');
      }
    });

    test('the proposals are a list, newest first', () async {
      final repo = await create(uid);
      final list = await repo.watchProposals(uid).first;
      for (var i = 1; i < list.length; i++) {
        expect(
          list[i - 1].createdAt.isBefore(list[i].createdAt),
          isFalse,
          reason: 'newest first',
        );
      }
    });

    test('confirming an unknown proposal is not_found', () async {
      final repo = await create(uid);
      await expectLater(
        repo.confirm('no_such_proposal', idempotencyKey: 'k-contract-1'),
        throwsA(
          isA<NormalisationException>().having(
            (e) => e.error,
            'error',
            NormalisationError.notFound,
          ),
        ),
      );
    });

    test('rejecting an unknown proposal is not_found', () async {
      final repo = await create(uid);
      await expectLater(
        repo.reject('no_such_proposal'),
        throwsA(
          isA<NormalisationException>().having(
            (e) => e.error,
            'error',
            NormalisationError.notFound,
          ),
        ),
      );
    });
  });
}
