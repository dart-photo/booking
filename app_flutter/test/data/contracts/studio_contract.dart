// test/data/contracts/studio_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/studio/studio_repository.dart';

import 'booking_contract_world.dart';

class StudioHarness {
  const StudioHarness({required this.as});

  /// The repository acting as [uid]: call it again for each call, the Fake
  /// shares one signed-in user.
  final StudioRepository Function(String uid) as;
}

/// The studio of the contract world (`ctr_studio`, Cúc) and the applicant
/// (`ctr_applicant`, Hòa), a provider who belongs to no studio. The invite case
/// leaves Hòa out of the studio again; seed the world again before another run
/// (a membership starts a cooldown).
void studioRepositoryContract(
  String label,
  Future<StudioHarness> Function() create,
) {
  group('$label StudioRepository contract', () {
    final w = BookingContractWorld.load();

    test('the world studio lists its active member to both sides', () async {
      final h = await create();
      final studio = await h.as(w.studio).watchStudioRelations(w.studio).first;
      final rel = studio.firstWhere((r) => r.memberId == w.member);
      expect(rel.status, RelationStatus.active);
      expect(rel.studioId, w.studio);
      final member = await h.as(w.member).watchMemberRelations(w.member).first;
      expect(member.map((r) => r.id), contains(rel.id));
    });

    test('invite then respondInvite shows the relation to both sides', () async {
      final h = await create();
      final id = await h.as(w.studio).invite(w.applicant);
      var studio = await h.as(w.studio).watchStudioRelations(w.studio).first;
      var invited = studio.firstWhere((r) => r.id == id);
      expect(invited.status, RelationStatus.invited);
      expect(invited.memberId, w.applicant);
      var member = await h
          .as(w.applicant)
          .watchMemberRelations(w.applicant)
          .first;
      expect(member.firstWhere((r) => r.id == id).studioId, w.studio);

      await h.as(w.applicant).respondInvite(id, accept: true);
      studio = await h.as(w.studio).watchStudioRelations(w.studio).first;
      invited = studio.firstWhere((r) => r.id == id);
      expect(invited.status, RelationStatus.active);
      member = await h.as(w.applicant).watchMemberRelations(w.applicant).first;
      expect(member.firstWhere((r) => r.id == id).status, RelationStatus.active);

      await h.as(w.applicant).leave();
      studio = await h.as(w.studio).watchStudioRelations(w.studio).first;
      expect(studio.where((r) => r.id == id), isEmpty, reason: 'left is history');
    });

    test('watchQuota emits the actions left of the studio side', () async {
      final h = await create();
      final q = await h.as(w.studio).watchQuota(w.studio, studio: true).first;
      expect(q.max, kStudioDailyActions);
      expect(q.left, inInclusiveRange(0, kStudioDailyActions));
      final m = await h
          .as(w.applicant)
          .watchQuota(w.applicant, studio: false)
          .first;
      expect(m.max, kMemberDailyActions);
    });

    test('search finds a provider by name start with its state', () async {
      final h = await create();
      final rows = await h.as(w.studio).search('Hòa');
      expect(rows.map((r) => r.uid), contains(w.applicant));
    });
  });
}
