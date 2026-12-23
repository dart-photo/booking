// test/data/http/studio_cluster_wire_test.dart
//
// Task 20 of be#54: the readers of the studio, collab, recruit, organizer and
// spot schedule schemas. Required fields are strict (`malformed`); fields the
// schema leaves optional or nullable may be absent.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/collab/collaboration.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/recruit/recruit_post.dart';
import 'package:photobooking/data/studio/studio_relation.dart';

import 'studio_cluster_samples.dart';

Matcher get _malformed => throwsA(
  isA<ApiException>().having((e) => e.code, 'code', ApiException.malformed),
);

/// Every key in [keys] removed alone must make [read] malformed.
void _requireAll(
  Map<String, Object?> json,
  Iterable<String> keys,
  void Function(Object?) read,
) {
  for (final k in keys) {
    expect(() => read({...json}..remove(k)), _malformed, reason: 'missing $k');
  }
}

void main() {
  group('studio', () {
    test('InviteCandidate reads its optional fields only when sent', () {
      final c = inviteCandidateFromJson(candidateJson());
      expect(c.state, InviteState.invitable);
      expect(c.studioName, isNull);
      expect(c.availableFrom, isNull);
      final cool = inviteCandidateFromJson(
        candidateJson(
          state: 'cooldown',
          extra: {'availableFrom': '2026-12-05T00:00:00.000Z'},
        ),
      );
      expect(cool.availableFrom, DateTime.utc(2026, 12, 5));
      final other = inviteCandidateFromJson(
        candidateJson(state: 'in_studio', extra: {'studioName': 'Lan'}),
      );
      expect(other.studioName, 'Lan');
    });

    test('InviteCandidate: required fields are strict, unknown state malformed', () {
      _requireAll(
        candidateJson(),
        ['uid', 'name', 'avatarUrl', 'verified', 'tomatoPct', 'areaLabel', 'state']
            .where((k) => !const ['avatarUrl', 'tomatoPct', 'areaLabel'].contains(k)),
        inviteCandidateFromJson,
      );
      expect(
        () => inviteCandidateFromJson(candidateJson(state: 'wat')),
        _malformed,
      );
    });

    test('AssignmentOption maps every state, null tomato and busy times', () {
      for (final (code, state) in [
        ('free', AssignState.free),
        ('busy', AssignState.busy),
        ('off', AssignState.off),
        ('unverified', AssignState.unverified),
        ('current', AssignState.current),
      ]) {
        expect(
          assignmentOptionFromJson(assignmentOptionJson(state: code)).state,
          state,
        );
      }
      final o = assignmentOptionFromJson(assignmentOptionJson());
      expect(o.tomatoPct, isNull);
      expect(o.busyStart, isNull);
      expect(o.reviewCount, 3);
      _requireAll(
        assignmentOptionJson(),
        ['uid', 'name', 'reviewCount', 'state'],
        assignmentOptionFromJson,
      );
      expect(
        () => assignmentOptionFromJson(assignmentOptionJson(state: 'x')),
        _malformed,
      );
    });

    test('StudioQuota takes the side asked for', () {
      final json = {
        'dayKey': '2026-12-03',
        'studioActionsLeft': 4,
        'memberActionsLeft': 1,
      };
      expect(
        studioQuotaFromJson(json, studio: true),
        const StudioQuota(left: 4, max: kStudioDailyActions),
      );
      expect(
        studioQuotaFromJson(json, studio: false),
        const StudioQuota(left: 1, max: kMemberDailyActions),
      );
      expect(
        () => studioQuotaFromJson({'dayKey': 'x'}, studio: true),
        _malformed,
      );
    });
  });

  group('collab', () {
    test('Collaboration keeps nullable fields null and builds the model', () {
      final c = collaborationFromJson(
        collaborationJson(
          extra: {'defaultFee': null, 'activeAt': null, 'endedAt': null},
        ),
      );
      expect(c.id, 'cuc_dung');
      expect(c.status, CollabStatus.active);
      expect(c.defaultFee, isNull);
      expect(c.activeAt, isNull);
      expect(c.studioName, 'Cúc Studio');
      expect(c.collaboratorAvatarUrl, 'https://x.test/d.jpg');
      expect(c.expiresAt, DateTime.utc(2026, 11, 27, 3));
    });

    test('Collaboration: required fields strict, unknown status malformed', () {
      _requireAll(
        collaborationJson(),
        ['id', 'studioId', 'collaboratorId', 'studio', 'collaborator', 'status', 'createdAt', 'expiresAt'],
        collaborationFromJson,
      );
      expect(
        () => collaborationFromJson(collaborationJson(status: 'wat')),
        _malformed,
      );
    });

    test('CollabJob builds its id, pay record and a changed-at instant', () {
      final j = collabJobFromJson(
        collabJobJson(
          offerStatus: 'accepted',
          payStatus: 'paid_reported',
          extra: {'acceptedAt': '2026-12-01T04:00:00.000Z'},
          pay: {
            'paidOn': '2026-12-11',
            'method': 'bank',
            'reportedAt': '2026-12-11T05:00:00.000Z',
          },
        ),
      );
      expect(j.id, 'b1_dung');
      expect(j.offerStatus, OfferStatus.accepted);
      expect(j.payStatus, PayStatus.paidReported);
      expect(j.payMethod, CollabPayMethod.bank);
      expect(j.paidOn, '2026-12-11');
      expect(j.day, '2026-12-10');
      expect(j.agreedFee, 600000);
      expect(j.updatedAt, DateTime.utc(2026, 12, 11, 5));
    });

    test('CollabJob: required strict; a pending job changed at its offer time', () {
      final j = collabJobFromJson(collabJobJson());
      expect(j.updatedAt, DateTime.utc(2026, 12, 1, 3));
      expect(j.acceptedAt, isNull);
      expect(j.payDueAt, isNull);
      _requireAll(
        collabJobJson(),
        ['bookingId', 'studioId', 'collaboratorId', 'shoot', 'agreedFee', 'offerStatus', 'offerAt', 'offerExpiresAt', 'payStatus', 'pay'],
        collabJobFromJson,
      );
      expect(
        () => collabJobFromJson(collabJobJson(offerStatus: 'x')),
        _malformed,
      );
    });
  });

  group('recruit', () {
    test('RecruitPost reads the fee hint and builds the match keys', () {
      final p = recruitPostFromJson(recruitPostJson());
      expect(p.fee, const PerShootFee(800000));
      expect(p.matchKeys, [
        'a=hcm|s=wedding',
        'a=hcm|s=family',
      ]);
      expect(p.studioBusinessVerified, isTrue);
      expect(p.kind, RecruitKind.collaborator);
      expect(
        recruitPostFromJson(recruitPostJson(feeHint: {'type': 'negotiable'})).fee,
        const NegotiableFee(),
      );
    });

    test('RecruitPost: required strict; per_shoot without amount malformed', () {
      _requireAll(
        recruitPostJson(),
        ['id', 'studioId', 'studio', 'kind', 'title', 'specialties', 'areas', 'frequency', 'feeHint', 'status', 'renewed', 'applicationCount', 'createdAt', 'expiresAt'],
        recruitPostFromJson,
      );
      expect(
        () => recruitPostFromJson(
          recruitPostJson(feeHint: {'type': 'per_shoot'}),
        ),
        _malformed,
      );
      // `requirements` is optional on the wire request; the post carries it
      // but a missing one reads as empty
      expect(
        recruitPostFromJson(
          {...recruitPostJson()}..remove('requirements'),
        ).requirements,
        '',
      );
    });

    test('RecruitApplication keeps the optional timestamps null', () {
      final a = recruitApplicationFromJson(recruitApplicationJson());
      expect(a.applicantName, 'Hòa');
      expect(a.respondedAt, isNull);
      expect(a.samplePostIds, ['s1']);
      _requireAll(
        recruitApplicationJson(),
        ['id', 'postId', 'studioId', 'applicantId', 'kind', 'applicant', 'status', 'samplePostIds', 'createdAt', 'expiresAt'],
        recruitApplicationFromJson,
      );
    });

    test('RecruitCounters turns "left" into the day count of the clock day', () {
      final now = DateTime.utc(2026, 12, 3, 5);
      final c = recruitCountersFromJson(recruitCountersJson(), now);
      expect(c.openPostCount, 2);
      expect(c.postActionsLeft(now), 3);
      expect(c.collabActionsLeft(now), 10);
      expect(c.applyActionsLeft(now), 1);
      expect(c.isBlocked(now), isFalse);
      final blocked = recruitCountersFromJson(
        recruitCountersJson(
          extra: {'recruitBlockedUntil': '2026-12-10T00:00:00.000Z'},
        ),
        now,
      );
      expect(blocked.isBlocked(now), isTrue);
      _requireAll(
        recruitCountersJson(),
        ['openPostCount', 'activeCollabCount', 'postActionsLeft', 'collabActionsLeft', 'applyActionsLeft'],
        (j) => recruitCountersFromJson(j, now),
      );
    });

    test('ProviderFacts: studioId and role may be null', () {
      final f = providerFactsFromJson(
        providerFactsJson(extra: {'role': null, 'studioId': 'cuc'}),
      );
      expect(f.role, isNull);
      expect(f.studioId, 'cuc');
      expect(f.isStudio, isTrue);
      expect(f.acceptingOrders, isTrue);
      expect(f.recruitMatchKeys, isEmpty);
      _requireAll(
        providerFactsJson(),
        ['providerType', 'acceptsOrders', 'businessVerified'],
        providerFactsFromJson,
      );
    });
  });

  group('organizer', () {
    test('the public organizer has no status or dates: active, epoch', () {
      final o = organizerPublicFromJson(organizerPublicJson());
      expect(o.id, 'org1');
      expect(o.bio, 'Bãi đá sông Hồng');
      expect(o.businessVerified, isTrue);
      expect(o.managedSpotIds, ['s1']);
      expect(o.status, OrganizerStatus.active);
      _requireAll(
        organizerPublicJson(),
        ['id', 'name', 'bio', 'businessVerified', 'managedSpotIds'],
        organizerPublicFromJson,
      );
    });

    test('GateStaff: scansToday and name are optional', () {
      final g = gateStaffFromJson(gateStaffJson(), 'org1', '2026-12-03');
      expect(g.organizerId, 'org1');
      expect(g.staffUid, 'gate1');
      expect(g.status, GateStaffStatus.invited);
      expect(g.scansOn('2026-12-03'), 0);
      final scanned = gateStaffFromJson(
        gateStaffJson(
          status: 'active',
          extra: {'scansToday': 7, 'name': 'Gác'},
        ),
        'org1',
        '2026-12-03',
      );
      expect(scanned.scansOn('2026-12-03'), 7);
      expect(scanned.scansOn('2026-12-04'), 0);
      _requireAll(
        gateStaffJson(),
        ['staffUid', 'status', 'invitedAt'],
        (j) => gateStaffFromJson(j, 'org1', '2026-12-03'),
      );
    });

    test('GateInvite becomes an invited row of the caller', () {
      final g = gateInviteFromJson({
        'organizerId': 'org1',
        'organizerName': 'Bãi đá',
        'organizerAvatarUrl': null,
        'invitedAt': '2026-12-01T03:00:00.000Z',
      }, 'me');
      expect(g.organizerId, 'org1');
      expect(g.staffUid, 'me');
      expect(g.status, GateStaffStatus.invited);
      expect(
        () => gateInviteFromJson({'organizerName': 'x'}, 'me'),
        _malformed,
      );
    });

    test('SpotClaim reads proofFileIds into proofPaths; proposal and reason null', () {
      final c = spotClaimFromJson(spotClaimJson());
      expect(c.proofPaths, ['f1', 'f2']);
      expect(c.spotId, 's1');
      expect(c.proposal, isNull);
      expect(c.status, SpotClaimStatus.pending);
      final p = spotClaimFromJson(
        spotClaimJson(
          extra: {
            'spotId': null,
            'proposal': {'name': 'Bãi mới', 'address': 'Hà Nội'},
            'status': 'rejected',
            'reason': 'Thiếu giấy tờ',
          },
        ),
      );
      expect(p.spotId, isNull);
      expect(p.proposal?.name, 'Bãi mới');
      expect(p.reason, 'Thiếu giấy tờ');
      _requireAll(
        spotClaimJson(),
        ['id', 'organizerId', 'status', 'proofFileIds', 'note', 'createdAt'],
        spotClaimFromJson,
      );
    });

    test('Resident: maxGuests and validUntil null, addedAt required', () {
      final r = residentFromJson(residentJson());
      expect(r.providerId, 'an');
      expect(r.maxGuests, isNull);
      expect(r.validUntil, isNull);
      final v = residentFromJson(
        residentJson(extra: {'maxGuests': 2, 'validUntil': '2026-12-31'}),
      );
      expect(v.maxGuests, 2);
      expect(v.validUntil, '2026-12-31');
      _requireAll(
        residentJson(),
        ['providerId', 'waivesProvider', 'waivesGuests', 'addedAt'],
        residentFromJson,
      );
    });

    test('EntryDay: checkedIn is the manager only', () {
      final d = entryDayFromJson({
        'eventId': 'e1',
        'day': '2026-12-12',
        'sold': 3,
        'held': 1,
        'closed': false,
      });
      expect(d.checkedIn, 0);
      expect(d.sold, 3);
      expect(
        entryDayFromJson({
          'eventId': 'e1',
          'day': '2026-12-12',
          'sold': 3,
          'held': 1,
          'closed': true,
          'checkedIn': 2,
        }).checkedIn,
        2,
      );
      expect(() => entryDayFromJson({'eventId': 'e1'}), _malformed);
    });

    test('SpotEntryEvent becomes the entry event of its spot', () {
      final e = spotEntryEventFromJson(entryEventJson(), 's1');
      expect(e.id, 'e1');
      expect(e.spotId, 's1');
      expect(e.status, EventStatus.open);
      expect(e.startDay, '2026-12-01');
      expect(e.endDay, '2027-01-31');
      expect(e.openHours.start, '06:00');
      expect(e.dailyCapacity, 50);
      expect(e.closedWeekdays, [1]);
      expect(e.ticketTypes.single.price, 70000);
      expect(e.refundCutoffHours, 48);
      final open = spotEntryEventFromJson(
        entryEventJson(extra: {'openHours': null, 'dailyCapacity': null}),
        's1',
      );
      expect(open.dailyCapacity, isNull);
      expect(open.openHours.start, '00:00');
      expect(open.openHours.end, '23:59');
      _requireAll(
        entryEventJson(),
        ['eventId', 'title', 'status', 'closedWeekdays', 'closedDays', 'ticketTypes'],
        (j) => spotEntryEventFromJson(j, 's1'),
      );
    });
  });

  group('spot schedules', () {
    test('SpotSchedule maps status to open and keeps the assignee', () {
      final s = spotScheduleFromJson(scheduleJson());
      expect(s.id, 'sc1');
      expect(s.open, isTrue);
      expect(s.assigneeId, isNull);
      expect(s.priceFrom, 500000);
      expect(s.window.start, '06:00');
      expect(s.holderId, 'an');
      expect(s.fixedSpot, isTrue);
      expect(
        spotScheduleFromJson(scheduleJson(extra: {'fixedSpot': false})).fixedSpot,
        isFalse,
      );
      final c = spotScheduleFromJson(
        scheduleJson(
          status: 'cancelled',
          extra: {'assigneeId': 'mem', 'priceFrom': null, 'lastDay': '2026-12-13'},
        ),
      );
      expect(c.open, isFalse);
      expect(c.holderId, 'mem');
      expect(c.priceFrom, isNull);
      _requireAll(
        scheduleJson(),
        ['id', 'providerId', 'spotId', 'days', 'window', 'serviceIds', 'status', 'fixedSpot'],
        spotScheduleFromJson,
      );
    });

    test('SlotOffer and SpotDay', () {
      final o = slotOfferFromJson(slotOfferJson());
      expect(o.price, 400000);
      expect(o.slotMinutes, 30);
      expect(o.open, isTrue);
      expect(slotOfferFromJson(slotOfferJson(status: 'closed')).open, isFalse);
      _requireAll(
        slotOfferJson(),
        ['id', 'scheduleId', 'spotId', 'name', 'price', 'slotMinutes', 'gapMinutes', 'photoCount', 'editedCount', 'deliveryDays', 'status'],
        slotOfferFromJson,
      );
      final d = spotDayFromJson(spotDayJson());
      expect(d.scheduleId, 'sc1');
      expect(d.taken.length, 2);
      expect(d.taken.first.offerId, 'of1');
      expect(d.taken.last.offerId, isNull);
      _requireAll(spotDayJson(), ['scheduleId', 'day', 'taken'], spotDayFromJson);
    });
  });
}
