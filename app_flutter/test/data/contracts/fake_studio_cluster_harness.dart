// test/data/contracts/fake_studio_cluster_harness.dart
//
// The in-memory fakes of studio, collab, recruit, organizer and spot
// schedules, seeded with the contract world. Each `as(uid)` signs the shared
// fake in as that user (the contract suites call `as` again for every call).
import 'package:photobooking/data/collab/collab_repository.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';
import 'package:photobooking/data/studio/studio_repository.dart';

import '../../support/fake_organizer_repository.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/studio_world.dart';
import 'booking_contract_world.dart';
import 'collab_contract.dart';
import 'organizer_contract.dart';
import 'recruit_contract.dart';
import 'spot_schedule_contract.dart';
import 'studio_contract.dart';

final _t0 = DateTime.utc(2026, 11, 20, 3);

StudioHarness fakeStudioHarness() {
  final w = BookingContractWorld.load();
  final fake = FakeStudioRepository(clock: () => _t0)
    ..searchRows = [
      InviteCandidate(
        uid: w.applicant,
        name: 'Hòa',
        verified: true,
        state: InviteState.invitable,
      ),
    ]
    ..seedRelation(
      StudioRelation(
        id: 'rel_world',
        studioId: w.studio,
        memberId: w.member,
        status: RelationStatus.active,
        createdAt: _t0.subtract(const Duration(days: 30)),
        expiresAt: _t0.subtract(const Duration(days: 23)),
        joinedAt: _t0.subtract(const Duration(days: 30)),
      ),
    );
  return StudioHarness(
    as: (uid) {
      fake.uid = uid;
      return fake;
    },
  );
}

CollabHarness fakeCollabHarness() {
  final w = BookingContractWorld.load();
  final fake = FakeCollabRepository(clock: () => _t0)
    ..seedCollaboration(
      Collaboration(
        id: '${w.studio}_${w.collaborator}',
        studioId: w.studio,
        collaboratorId: w.collaborator,
        studioName: 'Cúc Studio',
        studioAvatarUrl: null,
        collaboratorName: 'Dũng',
        collaboratorAvatarUrl: null,
        status: CollabStatus.active,
        defaultFee: w.collaborationFee,
        activeAt: _t0.subtract(const Duration(days: 10)),
        expiresAt: _t0.subtract(const Duration(days: 3)),
        endedAt: null,
      ),
    );
  var n = 0;
  return CollabHarness(
    as: (uid) {
      fake.uid = uid;
      return fake;
    },
    pendingOffer: () async {
      final id = 'offer_booking_${++n}';
      fake.seedJob(
        CollabJob(
          id: '${id}_${w.collaborator}',
          bookingId: id,
          studioId: w.studio,
          collaboratorId: w.collaborator,
          studioName: 'Cúc Studio',
          collaboratorName: 'Dũng',
          day: '2027-01-12',
          start: '09:00',
          end: '11:00',
          serviceName: 'Gói hợp đồng',
          placeName: 'Hồ Gươm',
          agreedFee: w.collaborationFee,
          offerStatus: OfferStatus.pending,
          offerExpiresAt: _t0.add(const Duration(days: 1)),
          acceptedAt: null,
          payStatus: PayStatus.none,
          payDueAt: null,
          paidOn: null,
          payMethod: null,
          reportedAt: null,
          updatedAt: _t0,
        ),
      );
      return id;
    },
  );
}

RecruitHarness fakeRecruitHarness() {
  final w = BookingContractWorld.load();
  final p = w.recruitPost;
  final fake = FakeRecruitRepository(clock: () => _t0)
    ..seedPost(
      RecruitPost(
        id: p['id'] as String,
        studioId: w.studio,
        studioName: 'Cúc Studio',
        studioAvatarUrl: null,
        studioBusinessVerified: true,
        kind: RecruitKind.collaborator,
        title: p['title'] as String,
        specialties: (p['specialties'] as List).cast<String>(),
        areas: (p['areas'] as List).cast<String>(),
        frequency: RecruitFrequency.weekly,
        fee: PerShootFee(p['feeAmount'] as int),
        requirements: '',
        status: RecruitPostStatus.open,
        renewed: false,
        applicationCount: 1,
        matchKeys: const [],
        createdAt: _t0,
        expiresAt: _t0.add(const Duration(days: 28)),
      ),
    )
    ..seedApplication(
      RecruitApplication(
        id: '${p['id']}_${w.applicant}',
        postId: p['id'] as String,
        studioId: w.studio,
        applicantId: w.applicant,
        kind: RecruitKind.collaborator,
        postTitle: p['title'] as String,
        applicantName: 'Hòa',
        applicantAvatarUrl: null,
        status: ApplicationStatus.applied,
        message: 'Em có 3 năm chụp cưới tại TP.HCM.',
        samplePostIds: const [],
        createdAt: _t0,
        expiresAt: _t0.add(const Duration(days: 14)),
        respondedAt: null,
      ),
    )
    ..setCounters(
      w.studio,
      const RecruitCounters(openPostCount: 1, activeCollabCount: 1),
    );
  return RecruitHarness(
    as: (uid) {
      fake.uid = uid;
      return fake;
    },
  );
}

OrganizerHarness fakeOrganizerHarness() {
  final w = BookingContractWorld.load();
  final fake = FakeOrganizerRepository(clock: () => _t0)
    ..putOrganizer(
      Organizer(
        id: w.organizer,
        name: 'Bãi đá sông Hồng',
        status: OrganizerStatus.active,
        phoneVerified: true,
        businessVerified: true,
        payoutAccountOk: true,
        managedSpotIds: [w.spotId],
        createdAt: _t0,
        updatedAt: _t0,
      ),
    );
  return OrganizerHarness(
    as: (uid) {
      fake.uid = uid;
      return fake;
    },
  );
}

SpotScheduleHarness fakeSpotScheduleHarness() {
  final w = BookingContractWorld.load();
  final fake = FakeSpotRepository()
    ..seedEntryEvent(
      w.spotId,
      EntryEvent(
        id: w.entry['eventId'] as String,
        title: w.entry['title'] as String,
        spotId: w.spotId,
        organizerId: w.organizer,
        status: EventStatus.open,
        startDay: '2026-11-01',
        endDay: '2027-01-31',
        openHours: const OpenHours(start: '00:00', end: '23:59'),
        ticketTypes: const [
          EntryTicketType(id: 'adult', name: 'Người lớn', price: 70000),
          EntryTicketType(id: 'child', name: 'Trẻ em', price: 40000),
        ],
      ),
    );
  return SpotScheduleHarness(
    as: (uid) {
      fake.ownerId = uid;
      return fake;
    },
  );
}
