// test/data/contracts/recruit_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';

import 'booking_contract_world.dart';

class RecruitHarness {
  const RecruitHarness({required this.as});

  /// The repository acting as [uid]: call it again for each call.
  final RecruitRepository Function(String uid) as;
}

/// The studio's open collaborator post of the contract world and the
/// application of `ctr_applicant` to it. The apply case opens a post, applies
/// to it and closes it again (each is a daily action: seed again after a few
/// runs).
void recruitRepositoryContract(
  String label,
  Future<RecruitHarness> Function() create,
) {
  group('$label RecruitRepository contract', () {
    final w = BookingContractWorld.load();
    final post = w.recruitPost;

    test('list finds the world post and get reads it', () async {
      final h = await create();
      final page = await h
          .as(w.applicant)
          .list(const RecruitFilter(kind: RecruitKind.collaborator));
      final p = page.items.firstWhere((p) => p.id == post['id']);
      expect(p.title, post['title']);
      expect(p.studioId, w.studio);
      expect(p.fee, PerShootFee(post['feeAmount'] as int));
      expect(p.specialties, post['specialties']);
      expect(p.areas, post['areas']);
      expect(p.status, RecruitPostStatus.open);
      expect((await h.as(w.applicant).get(post['id'] as String))?.id, p.id);
      // the server answers an unknown id as it does an unreadable one
      expect(await h.as(w.applicant).get('no_such_post'), isNull);
      expect(await h.as(w.applicant).openCountOf(w.studio), greaterThanOrEqualTo(1));
    });

    test('the world application shows to its applicant and to the studio', () async {
      final h = await create();
      final mine = await h
          .as(w.applicant)
          .watchMyApplication(post['id'] as String, w.applicant)
          .first;
      expect(mine?.status, ApplicationStatus.applied);
      final applicants = await h
          .as(w.studio)
          .applicantsOf(w.studio, post['id'] as String);
      expect(applicants.map((a) => a.applicantId), contains(w.applicant));
    });

    test('apply then watchMyApplication emits', () async {
      final h = await create();
      final id = await h.as(w.studio).create(
        const RecruitDraft(
          kind: RecruitKind.collaborator,
          title: 'Tuyển CTV chụp sự kiện',
          specialties: ['event'],
          areas: ['hcm-q1'],
          frequency: RecruitFrequency.occasional,
          fee: NegotiableFee(),
          requirements: '',
        ),
      );
      final studioPosts = await h.as(w.studio).watchStudioPosts(w.studio).first;
      expect(studioPosts.map((p) => p.id), contains(id));

      expect(
        await h.as(w.applicant).watchMyApplication(id, w.applicant).first,
        isNull,
      );
      await h.as(w.applicant).apply(
        id,
        message: 'Em muốn ứng tuyển',
        samplePostIds: const [],
        acceptTerms: true,
      );
      final app = await h
          .as(w.applicant)
          .watchMyApplication(id, w.applicant)
          .first;
      expect(app?.status, ApplicationStatus.applied);
      expect(app?.message, 'Em muốn ứng tuyển');
      expect(app?.postId, id);

      await h.as(w.applicant).withdraw(id);
      final after = await h
          .as(w.applicant)
          .watchMyApplication(id, w.applicant)
          .first;
      expect(after?.status, ApplicationStatus.withdrawn);

      await h.as(w.studio).close(id);
      final closed = await h.as(w.studio).watchStudioPosts(w.studio).first;
      expect(
        closed.firstWhere((p) => p.id == id).status,
        RecruitPostStatus.closed,
      );
    });

    test('watchCounters shows the studio counters of the world', () async {
      final h = await create();
      final c = await h.as(w.studio).watchCounters(w.studio).first;
      expect(c.openPostCount, greaterThanOrEqualTo(1));
      expect(c.activeCollabCount, 1);
    });
  });
}
