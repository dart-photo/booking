// test/data/http/openapi_drift_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/events/event_chat.dart';
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/partner/partner.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';
import 'package:photobooking/data/spot_walks/http_consent_repository.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/spots/spot_repository.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/checkin_wire.dart';
import 'package:photobooking/data/checkins/http_checkin_repository.dart';
import 'package:photobooking/data/contact/contact_link_repository.dart';
import 'package:photobooking/data/map/geo.dart' show MapPoint;
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/content/http_saved_follow_repository.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';
import 'package:photobooking/data/notifications/notification_wire.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/events/http_event_chat_repository.dart';
import 'package:photobooking/data/events/http_event_repository.dart';
import 'package:photobooking/data/events/http_event_timeline_repository.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:yaml/yaml.dart';

import 'mock_api.dart';

/// Hands every upload back as a ready file, so a share reaches the API.
class _FileIdUploader implements MediaUploader {
  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    yield UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/$storagePath',
        storagePath: storagePath,
        fileId: 'f1',
        width: 800,
        height: 600,
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async {}
}

/// Every path [ViewpointPaths] builds, with ids filled in.
final viewpointPaths = {
  ViewpointPaths.spotViewpoints('id1'),
  ViewpointPaths.staffMembers,
  ViewpointPaths.staffSpotSearch,
  ViewpointPaths.staffLayout('id1'),
  ViewpointPaths.staffSpotViewpoints('id1'),
  ViewpointPaths.staffViewpoints,
  ViewpointPaths.staffViewpoint('id1'),
  ViewpointPaths.staffSubmit('id1'),
  ViewpointPaths.staffReview('id1'),
  ViewpointPaths.staffElevation,
};

/// Every path [StaffPaths] builds, with ids filled in.
final staffPaths = {
  StaffPaths.me,
  StaffPaths.queues,
  StaffPaths.supportCounts,
  StaffPaths.supportThreads,
  StaffPaths.supportThread('id1'),
  StaffPaths.supportAssign('id1'),
  StaffPaths.supportReply('id1'),
  StaffPaths.supportNotes('id1'),
  StaffPaths.supportClose('id1'),
  StaffPaths.reports,
  StaffPaths.report('id1'),
  StaffPaths.reportContext('id1'),
  StaffPaths.reportDecide('id1'),
  StaffPaths.disputes,
  StaffPaths.disputeCounts,
  StaffPaths.dispute('id1'),
  StaffPaths.awards,
  StaffPaths.awardCounts,
  StaffPaths.award('id1'),
  StaffPaths.awardReview('id1'),
  StaffPaths.payouts,
  StaffPaths.payoutCounts,
  StaffPaths.payout('id1'),
  StaffPaths.payoutHold('id1'),
  StaffPaths.refunds,
  StaffPaths.refundCounts,
  StaffPaths.refund('id1'),
  StaffPaths.verifications,
  StaffPaths.verificationCounts,
  StaffPaths.fileUrls,
};

/// The hand-written client against the booking-be contract (snapshot in
/// test/data/contracts/openapi.yaml): if the contract changes, this fails
/// until the app follows.
void main() {
  final doc = loadYaml(
    File('test/data/contracts/openapi.yaml').readAsStringSync(),
  ) as YamlMap;
  final paths = doc['paths'] as YamlMap;
  final schemas = (doc['components'] as YamlMap)['schemas'] as YamlMap;

  YamlMap resolve(Object? node) {
    var n = node! as YamlMap;
    while (n.containsKey(r'$ref')) {
      n = schemas[(n[r'$ref'] as String).split('/').last] as YamlMap;
    }
    return n;
  }

  test('every call the app makes exists in the contract', () {
    for (final (method, path) in apiOperations) {
      final item = paths[path] as YamlMap?;
      expect(item, isNotNull, reason: path);
      expect(item![method.toLowerCase()], isNotNull, reason: '$method $path');
    }
  });

  test('ApiPaths builds exactly those paths', () {
    String fill(String template) =>
        template.replaceAll(RegExp(r'\{\w+\}'), 'id1');
    expect(
      {
        ApiPaths.config,
        ApiPaths.sponsoredAd,
        ApiPaths.sponsoredAdEvents('id1'),
        ApiPaths.areas,
        ApiPaths.areaSuggest,
        ApiPaths.areaResolve,
        ApiPaths.area('id1'),
        ApiPaths.placeSuggest,
        ApiPaths.recentPlace('id1', 'id1'),
        ApiPaths.me,
        ApiPaths.user('id1'),
        ApiPaths.userRole('id1'),
        ApiPaths.userContact('id1'),
        ApiPaths.photographer('id1'),
        ApiPaths.contactChannels('id1'),
        ApiPaths.contactNumbers('id1'),
        ApiPaths.serviceArea('id1'),
        ApiPaths.contactSetup('id1'),
        ApiPaths.contactLinks,
        ApiPaths.device('id1'),
        ApiPaths.events,
        ApiPaths.files,
        ApiPaths.file('id1'),
        ApiPaths.fileComplete('id1'),
        ApiPaths.account,
        ApiPaths.deletionBlockers,
        ApiPaths.accountDeletion,
        ApiPaths.accountRestore,
        ApiPaths.dataExports,
        ApiPaths.latestDataExport,
        ApiPaths.dataExportDownload('id1'),
        ApiPaths.blockIndex,
        ApiPaths.blocks,
        ApiPaths.block('id1'),
        ApiPaths.myViolations,
        ApiPaths.appealViolation('id1'),
        ApiPaths.reports,
        ApiPaths.myIntro,
        ApiPaths.photographerSkills('id1'),
        ApiPaths.mySkills,
        ApiPaths.photographerServices('id1'),
        ApiPaths.myServices,
        ApiPaths.myService('id1'),
        ApiPaths.myServiceOrder,
        ApiPaths.providerType,
        ApiPaths.studioAddress,
        ApiPaths.discoveryVisibility,
        ApiPaths.follow('id1'),
        ApiPaths.following,
        ApiPaths.followingIds,
        ApiPaths.followers('id1'),
        ApiPaths.savedPhotographer('id1'),
        ApiPaths.savedPhotographers,
        ApiPaths.socialCounts,
        ApiPaths.posts,
        ApiPaths.post('id1'),
        ApiPaths.postLike('id1'),
        ApiPaths.postSave('id1'),
        ApiPaths.photographerPosts('id1'),
        ApiPaths.userPosts('id1'),
        ApiPaths.userPostsCount('id1'),
        ApiPaths.albumPosts('id1'),
        ApiPaths.myEngagement,
        ApiPaths.savedPosts,
        ApiPaths.albums,
        ApiPaths.album('id1'),
        ApiPaths.albumsReorder,
        ApiPaths.albumsMovePosts,
        ApiPaths.albumReorderPosts('id1'),
        ApiPaths.photographerAlbums('id1'),
        ApiPaths.awards,
        ApiPaths.award('id1'),
        ApiPaths.myAwards,
        ApiPaths.myNormalisation,
        ApiPaths.myNormalisationProposals,
        ApiPaths.confirmNormalisationProposal('id1'),
        ApiPaths.rejectNormalisationProposal('id1'),
        ApiPaths.photographerAwards('id1'),
        ApiPaths.badges,
        ApiPaths.userBadges('id1'),
        ApiPaths.myBadgeProgress,
        ApiPaths.hotSpots,
        ApiPaths.spotSignals,
        ApiPaths.spotDirectory,
        ApiPaths.spot('id1'),
        ApiPaths.spotPosts('id1'),
        ApiPaths.spotLookup,
        ApiPaths.spotShapeTile('id1', 'id1', 'id1'),
        ApiPaths.spotSave('id1'),
        ApiPaths.savedSpots,
        ApiPaths.savedSpotsCheck,
        ApiPaths.spotWalks,
        ApiPaths.mySpotWalks,
        ApiPaths.mySpotWalk('id1'),
        ApiPaths.spotWalksConsent,
        ApiPaths.myFeeRewards,
        ApiPaths.exploreCatalog,
        ApiPaths.photographerSummaries,
        ApiPaths.freeThisWeek,
        ApiPaths.candidates,
        ApiPaths.chats,
        ApiPaths.chatInquiries,
        ApiPaths.chat('id1'),
        ApiPaths.chatMessages('id1'),
        ApiPaths.chatPins('id1'),
        ApiPaths.chatRead('id1'),
        ApiPaths.chatMembers('id1'),
        ApiPaths.chatLeave('id1'),
        ApiPaths.notifications,
        ApiPaths.unreadNotificationCount,
        ApiPaths.notificationsRead,
        ApiPaths.notificationsReadAll,
        ApiPaths.notificationTargetExists,
        ApiPaths.notificationPrefs,
        // #54 booking cluster
        ApiPaths.bookings,
        ApiPaths.backupCandidates,
        ApiPaths.booking('id1'),
        ApiPaths.bookingContact('id1'),
        ApiPaths.bookingEvents('id1'),
        ApiPaths.bookingMilestones('id1'),
        ApiPaths.bookingTransitions('id1'),
        ApiPaths.bookingShootAnswer('id1'),
        ApiPaths.bookingRescheduleProposals('id1'),
        ApiPaths.chatMessageAnswer('id1', 'id1'),
        ApiPaths.bookingAssign('id1'),
        ApiPaths.bookingChangeRequest('id1'),
        ApiPaths.bookingChangeRequestDecline('id1'),
        ApiPaths.bookingAssignmentReturn('id1'),
        ApiPaths.bookingPayments('id1'),
        ApiPaths.bookingPaymentsCheck('id1'),
        ApiPaths.paymentFakeConfirm('id1'),
        ApiPaths.bookingPass('id1'),
        ApiPaths.registrationPass('id1', 'id1'),
        ApiPaths.passScan,
        ApiPaths.addons,
        ApiPaths.addon('id1'),
        ApiPaths.providerAddons('id1'),
        ApiPaths.priceRules,
        ApiPaths.priceRule('id1'),
        ApiPaths.priceRuleSplit('id1'),
        ApiPaths.priceRuleException('id1', 'id1'),
        ApiPaths.providerPriceRules('id1'),
        ApiPaths.availability('id1'),
        // #54 Task 20: studio, collab, recruit, organizer, spot schedules
        ApiPaths.studioRelations,
        ApiPaths.studioQuota,
        ApiPaths.studioInvites,
        ApiPaths.studioInvite('id1'),
        ApiPaths.studioInviteRespond('id1'),
        ApiPaths.studioJoinRequests('id1'),
        ApiPaths.studioJoinRequest('id1'),
        ApiPaths.studioJoinRequestRespond('id1'),
        ApiPaths.studioMember('id1'),
        ApiPaths.studioLeave,
        ApiPaths.studioCandidates,
        ApiPaths.studioAssignmentOptions('id1'),
        ApiPaths.collaborations,
        ApiPaths.collaborationInvites,
        ApiPaths.collaborationInvite('id1'),
        ApiPaths.collaborationFee('id1'),
        ApiPaths.collaborationRespond('id1'),
        ApiPaths.collaborationEnd('id1', 'id1'),
        ApiPaths.collaborationChat,
        ApiPaths.collabJobs,
        ApiPaths.collabJobOfferResponse('id1'),
        ApiPaths.collabJobPaidReport('id1'),
        ApiPaths.collabJobPayConfirmation('id1'),
        ApiPaths.recruitPosts,
        ApiPaths.recruitPost('id1'),
        ApiPaths.recruitPostClose('id1'),
        ApiPaths.recruitPostRenew('id1'),
        ApiPaths.recruitApplications('id1'),
        ApiPaths.recruitMyApplication('id1'),
        ApiPaths.recruitApplicationRespond('id1', 'id1'),
        ApiPaths.recruitCounters,
        ApiPaths.recruitProviderFacts,
        ApiPaths.myOrganizer,
        ApiPaths.organizer('id1'),
        ApiPaths.gateStaff,
        ApiPaths.gateStaffMember('id1'),
        ApiPaths.gateInvites,
        ApiPaths.gateStaffRespond('id1'),
        ApiPaths.spotClaims,
        ApiPaths.spotManaged('id1'),
        ApiPaths.spotResidents('id1'),
        ApiPaths.spotResident('id1', 'id1'),
        ApiPaths.entryDay('id1', 'id1'),
        ApiPaths.entryDayClose('id1', 'id1'),
        ApiPaths.spotEntryEvent('id1'),
        ApiPaths.spotSchedulesAt('id1'),
        ApiPaths.spotSlotOffersAt('id1'),
        ApiPaths.spotSchedules,
        ApiPaths.spotSchedule('id1'),
        ApiPaths.spotScheduleDay('id1', 'id1'),
        ApiPaths.slotOffers,
        ApiPaths.slotOffer('id1'),
        ApiPaths.slotOfferClose('id1'),
        ApiPaths.deliverySubmit('id1'),
        ApiPaths.deliveryApprove('id1'),
        ApiPaths.deliveryCancelLate('id1'),
        ApiPaths.deliveryRequestRevision('id1'),
        ApiPaths.deliveryAnswerExtraRound('id1'),
        ApiPaths.deliveryRounds('id1'),
        ApiPaths.deliveryLink('id1'),
        ApiPaths.deliverySamples('id1'),
        ApiPaths.deliverySample('id1', 'id1'),
        ApiPaths.bookingReview('id1'),
        ApiPaths.photographerReviews('id1'),
        ApiPaths.disputes,
        ApiPaths.dispute('id1'),
        ApiPaths.supportMessages,
        ApiPaths.supportThread('id1'),
        ApiPaths.supportThreadMessages('id1'),
        ApiPaths.eventsUpcoming,
        ApiPaths.eventsNearby,
        ApiPaths.eventsNearbyCount,
        ApiPaths.eventDrafts,
        ApiPaths.myEvents,
        ApiPaths.myEventInvitations,
        ApiPaths.myTickets,
        ApiPaths.venueRequests,
        ApiPaths.event('id1'),
        ApiPaths.eventPublish('id1'),
        ApiPaths.eventCancel('id1'),
        ApiPaths.eventHostConsent('id1'),
        ApiPaths.eventVenueConsent('id1'),
        ApiPaths.eventRegistrations('id1'),
        ApiPaths.eventMyRegistration('id1'),
        ApiPaths.eventRegistrationCancel('id1', 'id1'),
        ApiPaths.eventRegistrationCheckPayment('id1', 'id1'),
        ApiPaths.eventRegistrationContact('id1', 'id1'),
        ApiPaths.eventCheckIn('id1'),
        ApiPaths.entryEventRegistrations('id1'),
        ApiPaths.eventChat('id1'),
        ApiPaths.eventChatMe('id1'),
        ApiPaths.eventChatMembers('id1'),
        ApiPaths.eventChatMessages('id1'),
        ApiPaths.eventChatModeration('id1'),
        ApiPaths.eventChatAnnouncements('id1'),
        ApiPaths.eventTimeline('id1'),
        ApiPaths.eventTimelinePendingCount('id1'),
        ApiPaths.eventTimelinePosts('id1'),
        ApiPaths.eventTimelineModeration('id1'),
        ApiPaths.myPartner,
        ApiPaths.myPartnerEarnings,
        ApiPaths.partnerLinks,
        ApiPaths.partnerLink('id1'),
        ApiPaths.partnerLinkRespond('id1'),
        ApiPaths.photographerPartners('id1'),
        ApiPaths.bookingPartnerLines('id1'),
        ApiPaths.bookingPartnerLineCancel('id1', 'id1'),
        ApiPaths.instantConfig,
        ApiPaths.instantRequests,
        ApiPaths.instantActiveRequest,
        ApiPaths.instantRequest('id1'),
        ApiPaths.instantCandidates('id1'),
        ApiPaths.instantInvites('id1'),
        ApiPaths.instantPaymentCheck('id1'),
        ApiPaths.instantCancel('id1'),
        ApiPaths.instantComplete('id1'),
        ApiPaths.instantTick('id1'),
        ApiPaths.instantJobActions('id1'),
        ApiPaths.instantTrack('id1'),
        ApiPaths.instantMeetPoint('id1'),
        ApiPaths.instantContact('id1'),
        ApiPaths.instantPresence,
        ApiPaths.instantHeartbeat,
        ApiPaths.instantSettings,
        ApiPaths.instantOffers,
        ApiPaths.instantOfferAnswer('id1'),
        ApiPaths.instantActiveJob,
        ApiPaths.jobs,
        ApiPaths.job('id1'),
        ApiPaths.jobExtend('id1'),
        ApiPaths.jobClose('id1'),
        ApiPaths.jobInvites('id1'),
        ApiPaths.jobQuotes('id1'),
        ApiPaths.jobMyQuote('id1'),
        ApiPaths.jobMyQuoteWithdraw('id1'),
        ApiPaths.jobQuoteDecline('id1', 'id1'),
        ApiPaths.jobQuoteAccept('id1', 'id1'),
        ApiPaths.jobInquiries('id1'),
        ApiPaths.myJobs,
        ApiPaths.myQuotes,
        ApiPaths.unseenJobInviteCount,
        ApiPaths.jobQuotesSeen('id1'),
        ApiPaths.jobInviteSeen('id1'),
        ApiPaths.jobViews('id1'),
        ApiPaths.checkinDensity,
        ApiPaths.myCheckins,
        ApiPaths.userCheckins('id1'),
        ApiPaths.checkinSettings,
        ApiPaths.myStaffRole,
        ApiPaths.qrLoginScan('id1'),
        ApiPaths.qrLoginApprove('id1'),
        ApiPaths.qrLoginReject('id1'),
        ...viewpointPaths,
        ...staffPaths,
      },
      {for (final (_, p) in apiOperations) fill(p)},
    );
  });

  test('every StaffPaths member is compared above', () {
    // A path added to the class but not to [staffPaths] would go unchecked.
    final members = RegExp(r'^  static ', multiLine: true).allMatches(
      File('lib/data/staff/staff_paths.dart').readAsStringSync(),
    );
    expect(staffPaths, hasLength(members.length));
  });

  test('a report target key is one path segment', () {
    expect(
      StaffPaths.reportDecide('message:c/1~m?2'),
      '/v1/staff/reports/message%3Ac%2F1~m%3F2/decide',
    );
  });

  test(
    'request bodies use only contract properties, and all required ones',
    () async {
      void check(String name, Map<String, Object?> body) {
        final s = resolve(schemas[name]);
        final props = s['properties'] as YamlMap;
        final required =
            (s['required'] as YamlList?)?.cast<String>() ?? const <String>[];
        expect(
          props.keys.toSet().containsAll(body.keys),
          isTrue,
          reason: '$name: ${body.keys}',
        );
        for (final r in required) {
          expect(body.containsKey(r), isTrue, reason: '$name needs $r');
        }
        for (final MapEntry(:key, :value) in body.entries) {
          final ref = (props[key] as YamlMap)[r'$ref'] as String?;
          if (value is Map<String, Object?> && ref != null) {
            check(ref.split('/').last, value);
          }
        }
      }

      check(
        'EnsureProfileRequest',
        ensureProfileBody(
          const AuthUser(
            uid: 'u1',
            displayName: 'Lan',
            photoUrl: 'https://x.test/a.jpg',
          ),
        ),
      );
      check('UpdateUserRequest', updateUserBody('Lan'));
      check('SetRoleRequest', setRoleBody(UserRole.photographer));
      final eventDraft = EventDraft(
        eventId: '01HZZZZZZZZZZZZZZZZZZZZZZZ',
        title: 'Mini',
        type: EventType.miniSession,
        description: 'Mô tả',
        coverUrl: 'https://media.test/share/f1',
        coverPath: 'f1',
        startsAt: DateTime.utc(2026, 12, 12, 1),
        endsAt: DateTime.utc(2026, 12, 12, 3),
        place: const EventPlace(
          name: 'Hồ Tây',
          lat: 21,
          lng: 105.8,
          meetingPoint: 'Cổng',
          areaId: 'hn',
        ),
        capacity: 10,
        priceVnd: 0,
        registrationDeadline: DateTime.utc(2026, 12, 11),
        hashtag: 'Mini',
        faq: const [EventFaq(question: 'Q', answer: 'A')],
        hostPhotographerId: 'ctr_photographer',
        spotId: 'sp1',
        spotDecided: true,
        venue: EventVenue(
          kind: VenueKind.paidPlace,
          spotId: 'sp1',
          entryFeeIncluded: false,
          entryFeeVnd: 20000,
          commitmentAt: DateTime.utc(2026, 12, 1),
          termsVersion: organizerTermsVersion,
        ),
      );
      check('SaveEventDraftRequest', eventDraftToWire(eventDraft));
      check('UpdateEventRequest', eventUpdateToWire(eventDraft));
      check(
        'SaveEventDraftRequest',
        eventDraftToWire(
          const EventDraft(eventId: 'e1', cleared: {'cover', 'place', 'venue', 'deadline', 'schedule'}),
        ),
      );
      const entryDraft = EntryEventDraft(
        eventId: '01HZZZZZZZZZZZZZZZZZZZZZZZ',
        spotId: 's1',
        title: 'Vé vào cổng',
        startDay: '2026-12-01',
        endDay: '2026-12-10',
        closedWeekdays: [1],
        closedDays: ['2026-12-05'],
        openHours: OpenHours(start: '08:00', end: '17:00'),
        ticketTypes: [EntryTicketType(id: 't1', name: 'A', price: 1000)],
        dailyCapacity: 100,
      );
      check('SaveEventDraftRequest', entryEventDraftToWire(entryDraft));
      check('UpdateEventRequest', entryEventUpdateToWire(entryDraft));
      // #56 Task 19: the other event bodies, as the real adapters send them
      // (captured at a mock API; every route answers not_found, which the
      // adapters raise after the request left).
      final mock = MockApi();
      final api = mock.api();
      final events = HttpEventRepository(
        api: api,
        uploader: _FileIdUploader(),
        uid: 'u1',
        channel: FakeRealtimeChannel(),
      );
      final chat = HttpEventChatRepository(
        api: api,
        uid: 'u1',
        uploader: _FileIdUploader(),
        channel: FakeRealtimeChannel(),
      );
      final timeline = HttpEventTimelineRepository(
        api: api,
        uploader: _FileIdUploader(),
        uid: 'u1',
        channel: FakeRealtimeChannel(),
      );
      Future<void> sent(
        String schema,
        String pathEnd,
        Future<Object?> Function() call,
      ) async {
        final before = mock.requests.length;
        try {
          await call();
        } on Object {
          // The mock refuses every route.
        }
        final writes = mock.requests
            .skip(before)
            .where(
              (r) =>
                  (r.method == 'POST' || r.method == 'PATCH') &&
                  r.url.path.endsWith(pathEnd),
            )
            .toList();
        expect(writes, hasLength(1), reason: '$schema was not sent to $pathEnd');
        check(schema, jsonDecode(utf8.decode(writes.single.bodyBytes)) as Map<String, Object?>);
      }

      await sent('HostConsentRequest', '/host-consent', () => events.respondToHostConsent('e1', accept: true));
      await sent('RegisterEventRequest', '/registrations', () => events.register('e1', quantity: 2, name: 'Lan', method: PayMethod.bankQr));
      await sent('RegisterEventRequest', '/registrations', () => events.register('e1', quantity: 1, name: 'Lan'));
      await sent(
        'EntryRegistrationRequest',
        '/v1/entry-events/e1/registrations',
        () => events.registerEntry(
          eventId: 'e1',
          visitDay: '2026-12-01',
          items: const [EntryItem(ticketTypeId: 't1', qty: 2)],
          name: 'Lan',
        ),
      );
      await sent('VenueConsentRequest', '/venue-consent', () => events.respondVenueConsent('e1', accept: true, venueFeePerGuest: 1000));
      await sent('VenueConsentRequest', '/venue-consent', () => events.respondVenueConsent('e1', accept: false));
      await sent('CheckInRequest', '/check-in', () => events.checkIn('e1', 'VE-ABCD-0000'));
      for (final action in const <ChatModeration>[
        PinMessage('m1'),
        UnpinMessage('m1'),
        DeleteMessage('m1'),
        MuteMember('u2', minutes: 60),
        UnmuteMember('u2'),
        RemoveMember('u2'),
        RestoreMember('u2'),
        SetModeratorsOnly(on: true),
      ]) {
        await sent('ModerateEventChatRequest', '/chat/moderation', () => chat.moderate('e1', action));
      }
      await sent('EventAnnouncementRequest', '/chat/announcements', () => chat.announce('e1', 'Tập trung 7h', clientId: 'c1'));
      await sent(
        'ShareEventPostRequest',
        '/timeline/posts',
        () => timeline.share('e1', images: const [PickedImage(path: '/tmp/a.jpg', name: 'a.jpg')], caption: 'c'),
      );
      for (final action in TimelineAction.values) {
        await sent('ModerateEventTimelineRequest', '/timeline/moderation', () => timeline.moderate('e1', 'p1', action));
      }
      check(
        'CreatePostRequest',
        createPostBody(
          const PostDraft(
            id: 'd1',
            photographerId: 'p1',
            serviceId: 's1',
            specialtyId: 'portrait',
            styleId: 'film',
            locationName: 'Hồ Gươm',
            images: [PostImage(url: 'https://x', fileId: 'f1')],
            albumId: 'a1',
            spotId: 'sp1',
          ),
        ),
      );
      check(
        'SaveUserContactRequest',
        saveContactBody(
          phone: '+84903123456',
          allowZalo: true,
          allowWhatsApp: false,
        ),
      );
      check(
        'ContactSetupRequest',
        contactSetupBody(
          area: const ServiceArea(city: 'Hà Nội', radiusKm: 20),
          channels: const ContactChannels(call: true),
          numbers: const ContactNumbers(
            phone: '+84903123456',
            zaloPhone: '+84912345678',
            whatsappPhone: '+14155552671',
          ),
        ),
      );
      check(
        'ContactLinkRequest',
        callableData(const ContactSubject.booking('b1'), ContactChannel.zalo),
      );
      check(
        'RegisterDeviceRequest',
        registerDeviceBody(token: 't', platform: 'android'),
      );
      check(
        'CreateBookingRequest',
        createBookingBody(
          photographerId: 'p1',
          serviceId: 's1',
          day: '2026-12-01',
          start: '09:00',
          place: const BookingPlace(name: 'A', lat: 1.5, lng: 2.5),
          note: 'n',
          expectedPrice: 1000000,
          addons: const [AddonPick('a1', 2)],
          pickup: const BookingPlace(name: 'B'),
          expectedTotal: 1100000,
          spotScheduleId: 'sch',
          slotOfferId: 'off',
          entry: const BookingEntryRequest(
            eventId: 'e1',
            visitDay: '2026-12-01',
            items: [],
          ),
        ),
      );
      check(
        'TransitionBookingRequest',
        transitionBookingBody('cancel', reason: 'x', keepTickets: true),
      );
      check(
        'AssignBookingRequest',
        assignBookingBody('u2', collaborator: true, agreedFee: 1),
      );
      check('AnswerShootRequest', {'happened': true});
      check('CreatePaymentRequest', {'method': 'bank_qr'});
      check('ConfirmFakePaymentRequest', {'kind': 'over'});
      check('ProposeRescheduleRequest', {
        'day': '2026-12-01',
        'start': '09:00',
        'clientId': 'k',
      });
      check('AnswerRescheduleRequest', {'accept': true});
      check('PriceRuleExceptionRequest', priceExceptionBody(const PriceException.custom(1)));
      check('SplitPriceRuleRequest', {'day': '2026-12-01', 'price': 1});
      check('SetAvailabilityRequest', {'off': <String>[], 'clear': <String>[]});
      check('ScanPassRequest', {'code': 'K8M2P4R7'});
      // #54 Task 20
      check('InviteMemberRequest', {'memberId': 'u2'});
      check('AcceptRequest', {'accept': true});
      check('InviteCollaboratorRequest', {'collaboratorId': 'u2', 'defaultFee': 1});
      check('RespondCollabInviteRequest', {'accept': true, 'acceptTerms': true});
      check('SetDefaultFeeRequest', {'defaultFee': null});
      check('ReportCollabPaidRequest', {
        'collaboratorId': 'u2',
        'paidOn': '2026-12-11',
        'method': 'bank',
      });
      check('ConfirmCollabPayRequest', {'received': true});
      check('OpenCollabChatRequest', {'studioId': 's1'});
      const draft = RecruitDraft(
        kind: RecruitKind.collaborator,
        title: 't',
        specialties: ['wedding'],
        areas: ['hcm'],
        frequency: RecruitFrequency.weekly,
        fee: PerShootFee(1000),
        requirements: '',
      );
      check('RecruitPostRequest', recruitPostBody(draft));
      check('UpdateRecruitPostRequest', recruitPostBody(draft, update: true));
      check('ApplyRequest', {
        'message': 'm',
        'samplePostIds': ['s1'],
        'acceptTerms': true,
      });
      check('BecomeOrganizerRequest', becomeOrganizerBody('n', 'b', 'f1'));
      check('InviteGateStaffRequest', {'target': '+84903000001'});
      check(
        'ClaimSpotRequest',
        claimSpotBody(
          proposal: const SpotProposal(name: 'n', address: 'a'),
          fileIds: ['f1'],
          note: 'x',
        ),
      );
      check(
        'UpdateManagedSpotRequest',
        managedSpotBody(
          description: 'd',
          tips: ['t'],
          openHours: const OpenHours(start: '06:00', end: '18:00'),
          access: const SpotAccess(type: SpotAccessType.open),
        ),
      );
      check(
        'SaveResidentRequest',
        residentBody(
          const Resident(
            providerId: 'u2',
            waivesProvider: true,
            waivesGuests: false,
            validUntil: '2026-12-31',
          ),
        ),
      );
      check(
        'SaveSpotScheduleRequest',
        const SpotScheduleInput(
          scheduleId: 'sc1',
          spotId: 's1',
          days: ['2026-12-12'],
          window: SpotWindow(start: '06:00', end: '09:00'),
          serviceIds: ['svc1'],
          assigneeId: 'u2',
          fixedSpot: false,
        ).toCallable().cast<String, Object?>(),
      );
      check(
        'SaveSlotOfferRequest',
        const SlotOfferInput(
          offerId: 'of1',
          scheduleId: 'sc1',
          name: 'n',
          price: 1,
          slotMinutes: 30,
          gapMinutes: 0,
          photoCount: 1,
          editedCount: 1,
          deliveryDays: 1,
        ).toCallable().cast<String, Object?>(),
      );
      check('SendMessageRequest', sendMessageBody('text', 'k1', body: 'hi'));
      check('SendMessageRequest', sendMessageBody('image', 'k1', fileId: 'f1'));
      check(
        'SendMessageRequest',
        sendMessageBody('location', 'k1', point: (lat: 10.5, lng: 106.5)),
      );
      check(
        'NotificationPrefs',
        notificationPrefsToJson(NotificationPrefs.defaults),
      );
      check('CreateFileRequest', {
        'purpose': 'avatar',
        'contentType': 'image/jpeg',
        'size': 1000,
      });
      check(
        'SubmitDeliveryRequest',
        submitDeliveryBody(
          sampleIds: ['f1'],
          link: 'https://x.test',
          photoCount: 3,
          note: 'n',
        ),
      );
      check(
        'RequestRevisionRequest',
        requestRevisionBody(
          note: 'n',
          photoNotes: const [DeliveryPhotoNote(sampleIndex: 0, note: 'x')],
          extra: true,
        ),
      );
      check(
        'SubmitReviewRequest',
        submitReviewBody(
          verdict: Verdict.brick,
          hits: 2,
          reasons: const [ReviewReason.late],
          text: 't',
          photos: const [
            ReviewPhoto(
              url: 'u',
              storagePath: 'f1',
              blurHash: 'h',
              width: 1,
              height: 2,
            ),
          ],
          studio: const StudioReviewDraft(
            verdict: Verdict.brick,
            hits: 2,
            reasons: [StudioReviewReason.slowResponse],
            text: 't',
          ),
        ),
      );
      check(
        'OpenDisputeRequest',
        openDisputeBody(
          const DisputeDraft(
            disputeId: 'd1',
            subjectType: DisputeSubjectType.ticket,
            subjectId: 'b1',
            eventId: 'e1',
            reason: DisputeReason.noShow,
            description: 'x',
            evidencePaths: ['f1'],
          ),
        ),
      );
      check(
        'SendSupportMessageRequest',
        sendSupportBody(threadId: 't1', text: 'x', clientId: 'c1'),
      );
      check(
        'BecomePartnerRequest',
        becomePartnerBody(kind: PartnerKind.makeup, headline: 'Makeup artist'),
      );
      check('InvitePartnerRequest', invitePartnerBody('p1'));
      check('RespondPartnerInviteRequest', respondPartnerInviteBody(accept: true));
      check(
        'AddPartnerLineRequest',
        addPartnerLineBody(addonId: 'a1', qty: 1, method: 'bank_qr'),
      );
    },
  );

  test(
    'response mappers accept a contract-shaped sample of every response schema',
    () {
      Object? sample(Object? node) {
        final s = resolve(node);
        final values = s['enum'] as YamlList?;
        if (values != null) return values.firstWhere((v) => v != null);
        return switch (s['type']) {
          'object' => {
            for (final key in (s['required'] as YamlList).cast<String>())
              key: sample((s['properties'] as YamlMap)[key]),
          },
          'boolean' => true,
          'integer' => 20,
          'number' => 20,
          'array' => <Object?>[],
          _ when s['format'] == 'date-time' => '2026-10-01T00:00:00Z',
          _ when (s['pattern'] as String?)?.contains('84') ?? false =>
            '+84903123456',
          _ when (s['pattern'] as String?)?.startsWith(r'^[0-9]{4}-') ?? false =>
            '2026-10-01',
          _ => 'id1',
        };
      }

      expect(
        () => profileFromJson(sample(schemas['UserProfile'])),
        returnsNormally,
      );
      expect(
        () => userContactFromJson(sample(schemas['UserContact'])),
        returnsNormally,
      );
      expect(
        () => channelsFromJson(sample(schemas['ContactChannels'])),
        returnsNormally,
      );
      expect(
        () => numbersFromJson(sample(schemas['ContactNumbers'])),
        returnsNormally,
      );
      expect(
        () => areaFromJson(sample(schemas['ServiceArea'])),
        returnsNormally,
      );
      expect(
        () => parseLinkResponse(sample(schemas['ContactLinkResponse'])),
        returnsNormally,
      );
      expect(
        () => bookingContactFromJson(sample(schemas['BookingContact'])),
        returnsNormally,
      );
      expect(
        () => bookingEventFromJson(sample(schemas['BookingEvent']), 'b1'),
        returnsNormally,
      );
      expect(
        () => priceRuleFromJson({
          ...sample(schemas['PriceRule'])! as Map<String, Object?>,
          'repeat': 'none',
          'from': '2026-12-24',
          'to': '2026-12-26',
        }),
        returnsNormally,
      );
      expect(
        () => availabilityDayFromJson(sample(schemas['AvailabilityDayItem'])),
        returnsNormally,
      );
      expect(
        () => passCodeFromJson(sample(schemas['PassView'])),
        returnsNormally,
      );
      expect(
        () => checkoutFromJson(sample(schemas['BookingCheckout'])),
        returnsNormally,
      );
      // #54 Task 20
      final now = DateTime.utc(2026, 12, 3);
      expect(() => studioRelationFromJson(sample(schemas['StudioRelation'])), returnsNormally);
      expect(() => inviteCandidateFromJson(sample(schemas['InviteCandidate'])), returnsNormally);
      expect(() => assignmentOptionFromJson(sample(schemas['AssignmentOption'])), returnsNormally);
      expect(() => studioQuotaFromJson(sample(schemas['StudioQuota']), studio: true), returnsNormally);
      expect(() => collaborationFromJson(sample(schemas['Collaboration'])), returnsNormally);
      expect(() => collabJobFromJson(sample(schemas['CollabJob'])), returnsNormally);
      expect(() => recruitPostFromJson({...sample(schemas['RecruitPost'])! as Map<String, Object?>, 'feeHint': {'type': 'negotiable'}}), returnsNormally);
      expect(() => recruitApplicationFromJson(sample(schemas['RecruitApplication'])), returnsNormally);
      expect(() => recruitCountersFromJson(sample(schemas['RecruitCounters']), now), returnsNormally);
      expect(() => providerFactsFromJson(sample(schemas['RecruitProviderFacts'])), returnsNormally);
      expect(() => organizerFromJson({...sample(schemas['Organizer'])! as Map<String, Object?>, 'status': 'active'}), returnsNormally);
      expect(() => organizerPublicFromJson(sample(schemas['OrganizerPublic'])), returnsNormally);
      expect(() => gateStaffFromJson(sample(schemas['GateStaff']), 'o1', '2026-12-03'), returnsNormally);
      expect(() => gateInviteFromJson(sample(schemas['GateInvite']), 'u1'), returnsNormally);
      expect(() => spotClaimFromJson(sample(schemas['SpotClaim'])), returnsNormally);
      expect(() => residentFromJson(sample(schemas['SpotResident'])), returnsNormally);
      expect(() => entryDayFromJson(sample(schemas['EntryDayView'])), returnsNormally);
      expect(() => spotEntryEventFromJson(sample(schemas['SpotEntryEvent']), 's1'), returnsNormally);
      expect(() => spotScheduleFromJson(sample(schemas['SpotSchedule'])), returnsNormally);
      expect(() => slotOfferFromJson(sample(schemas['SlotOffer'])), returnsNormally);
      expect(() => spotDayFromJson(sample(schemas['SpotDayView'])), returnsNormally);
      // be#64: check-ins.
      expect(() => checkinDensityFromJson(sample(schemas['CheckinDensity'])), returnsNormally);
      expect(() => checkinPageFromJson(sample(schemas['CheckinPage'])), returnsNormally);
      expect(() => checkinItemFromJson(sample(schemas['CheckinItem'])), returnsNormally);
      expect(() => checkinSettingsFromJson(sample(schemas['CheckinSettings'])), returnsNormally);
      // #56 Task 19: the event mappers accept the contract's required fields.
      expect(() => eventPageFromJson(sample(schemas['EventPage'])), returnsNormally);
      expect(() => eventDetailFromJson(sample(schemas['EventDetail'])), returnsNormally);
      expect(() => eventRegistrationFromJson(sample(schemas['Registration'])), returnsNormally);
      expect(() => groupChatThreadFromJson(sample(schemas['GroupChat'])), returnsNormally);
      expect(() => groupMemberFromJson(sample(schemas['GroupMember'])), returnsNormally);
      expect(() => timelineItemFromJson(sample(schemas['TimelineItem'])), returnsNormally);
      expect(() => timelinePageFromJson(sample(schemas['TimelinePage'])), returnsNormally);
      // #61 partner add-on services
      expect(() => partyShareFromJson(sample(schemas['BookingPartyShare'])), returnsNormally);
      expect(() => partnerProfileFromJson(sample(schemas['PartnerProfileView'])), returnsNormally);
      expect(() => becomePartnerResponseFromJson(sample(schemas['BecomePartnerResponse'])), returnsNormally);
      expect(() => partnerLinkFromJson(sample(schemas['PartnerLinkView'])), returnsNormally);
      expect(() => photographerPartnerSummaryFromJson(sample(schemas['PhotographerPartnerSummary'])), returnsNormally);
      expect(() => partnerEarningsSummaryFromJson(sample(schemas['PartnerEarningsSummary'])), returnsNormally);
      expect(() => cancelPartnerLineResultFromJson(sample(schemas['CancelPartnerLineResponse'])), returnsNormally);
      expect(() => addPartnerLineResultFromJson(sample(schemas['AddPartnerLineResponse'])), returnsNormally);
      // be#63: a saved spot is a ranking entry plus savedAt and archived.
      final savedPart =
          ((schemas['SavedSpotEntry'] as YamlMap)['allOf'] as YamlList)[1]
              as YamlMap;
      final saved = savedSpotFromJson({
        ...sample(schemas['RankingEntry'])! as Map<String, Object?>,
        for (final k in (savedPart['required'] as YamlList).cast<String>())
          k: sample((savedPart['properties'] as YamlMap)[k]),
      });
      expect(saved, isNotNull);
      expect(saved!.archived, isTrue);
      expect(
        () => savedSpotPageFromJson(sample(schemas['SavedSpotPage'])),
        returnsNormally,
      );
    },
  );

  test('snapshot contains the staff operations and error details', () {
    const staffOps = [
      'setStaffRole',
      'resetStaffMfa',
      'findUserForStaff',
      'decideStaffApproval',
      'cancelStaffApproval',
      'getStaffSession',
      'listStaffMembers',
      'listAuditLog',
      'listStaffApprovals',
    ];
    final operationIds = <String>{};
    for (final pathItem in paths.values) {
      if (pathItem is YamlMap) {
        for (final op in pathItem.values) {
          if (op is YamlMap && op.containsKey('operationId')) {
            operationIds.add(op['operationId'] as String);
          }
        }
      }
    }
    for (final op in staffOps) {
      expect(
        operationIds.contains(op),
        isTrue,
        reason: 'missing operation: $op',
      );
    }
    final errorSchema = schemas['Error'] as YamlMap;
    final errorProps = errorSchema['properties'] as YamlMap;
    expect(errorProps.containsKey('details'), isTrue);
  });

  test('snapshot contains the money operations the adapters use (#53)', () {
    const moneyOps = [
      'getPaymentInstructions',
      'confirmFakePayment',
      'listMyPayments',
      'getMyPaymentTotals',
      'pendingRefund',
      'lookupRefundAccount',
      'chooseRefundAccount',
      'getMyEarnings',
      'listMyEarningItems',
      'getMyPayoutAccount',
      'lookupPayoutAccountName',
      'requestPayoutOtp',
      'savePayoutAccount',
      'getMyVerification',
      'confirmPhoneVerified',
      'startVerificationFee',
      'checkVerificationFee',
      'startIdentityVerification',
      'completeIdentityVerification',
      'acceptVerificationRules',
      'submitVerification',
      'resubmitVerification',
      'lookupTaxCode',
      'submitBusinessVerification',
    ];
    final operationIds = <String>{
      for (final pathItem in paths.values)
        if (pathItem is YamlMap)
          for (final op in pathItem.values)
            if (op is YamlMap && op.containsKey('operationId'))
              op['operationId'] as String,
    };
    for (final op in moneyOps) {
      expect(
        operationIds.contains(op),
        isTrue,
        reason: 'missing operation: $op',
      );
    }
    String template(String built) =>
        built.replaceAll(RegExp(r'/(id1|PB1)(?=/|$)'), '/{x}');
    final known = {
      for (final p in paths.keys)
        (p as String).replaceAll(RegExp(r'\{\w+\}'), '{x}'),
    };
    for (final built in [
      ApiPaths.paymentInstructions('id1'),
      ApiPaths.paymentFakeConfirm('id1'),
      ApiPaths.myPayments,
      ApiPaths.myPaymentTotals,
      ApiPaths.pendingRefund,
      ApiPaths.refundAccountLookup('id1'),
      ApiPaths.refundAccount('id1'),
      ApiPaths.myEarnings,
      ApiPaths.myEarningItems,
      ApiPaths.myPayoutAccount,
      ApiPaths.payoutNameLookup,
      ApiPaths.payoutOtp,
      ApiPaths.myVerification,
      ApiPaths.taxCode('id1'),
      for (final step in [
        'phone/confirm',
        'fee',
        'fee/check',
        'identity',
        'identity/complete',
        'rules',
        'submit',
        'resubmit',
        'business',
      ])
        ApiPaths.verification(step),
    ]) {
      expect(known.contains(template(built)), isTrue, reason: built);
    }
  });

  test('snapshot contains the chat and notification operations (#58)', () {
    const ops = [
      'listChats',
      'openInquiry',
      'getChat',
      'listChatMessages',
      'sendMessage',
      'listChatPins',
      'markChatRead',
      'listNotifications',
      'getUnreadNotificationCount',
      'markNotificationsRead',
      'markAllNotificationsRead',
      'notificationTargetExists',
      'getNotificationPrefs',
      'saveNotificationPrefs',
    ];
    final operationIds = <String>{
      for (final pathItem in paths.values)
        if (pathItem is YamlMap)
          for (final op in pathItem.values)
            if (op is YamlMap && op.containsKey('operationId'))
              op['operationId'] as String,
    };
    for (final op in ops) {
      expect(operationIds.contains(op), isTrue, reason: 'missing $op');
    }
  });
  test('snapshot has logSpotSignals and the personalised listHotSpots (#62)', () {
    final post = (paths['/v1/spots/signals'] as YamlMap)['post'] as YamlMap;
    expect(post['operationId'], 'logSpotSignals');
    final hot = (paths['/v1/spots/hot'] as YamlMap)['get'] as YamlMap;
    expect(hot['operationId'], 'listHotSpots');
    final params = {
      for (final p in hot['parameters'] as YamlList) (p as YamlMap)['name']: p,
    };
    expect(params.keys, containsAll(['key', 'geohash6']));
    expect(params.keys, isNot(contains('personal')));
    expect(
      ((params['geohash6'] as YamlMap)['schema'] as YamlMap)['pattern'],
      r'^[0-9b-hjkmnp-z]{6}$',
    );
    expect(apiOperations, contains(('POST', '/v1/spots/signals')));
    expect(
      ((schemas['SpotRankings'] as YamlMap)['properties'] as YamlMap)
          .containsKey('algorithm'),
      isTrue,
    );
  });

  test('snapshot has the saved-spot operations the adapter uses (be#63)', () {
    const ops = <(String, String), String>{
      ('PUT', '/v1/spots/{spotId}/save'): 'saveSpot',
      ('DELETE', '/v1/spots/{spotId}/save'): 'unsaveSpot',
      ('GET', '/v1/me/saved-spots'): 'listSavedSpots',
      ('GET', '/v1/me/saved-spots/check'): 'checkSavedSpots',
    };
    ops.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    final check = (paths['/v1/me/saved-spots/check'] as YamlMap)['get'] as YamlMap;
    expect(
      [for (final p in check['parameters'] as YamlList) (p as YamlMap)['name']],
      ['spotIds'],
    );
    expect(
      ((schemas['SavedSpotPage'] as YamlMap)['required'] as YamlList).toSet(),
      {'items', 'next'},
    );
  });

  test('snapshot has the delivery cluster operations the adapters use (#55)', () {
    // (method, path) -> operationId: the 19 operations of the cluster.
    const cluster = <(String, String), String>{
      ('POST', '/v1/bookings/{bookingId}/delivery/submit'): 'submitDelivery',
      ('POST', '/v1/bookings/{bookingId}/delivery/approve'): 'approveDelivery',
      ('POST', '/v1/bookings/{bookingId}/delivery/cancel-late'):
          'cancelLateDelivery',
      ('POST', '/v1/bookings/{bookingId}/delivery/request-revision'):
          'requestRevision',
      ('POST', '/v1/bookings/{bookingId}/delivery/answer-extra-round'):
          'answerExtraRound',
      ('GET', '/v1/bookings/{bookingId}/delivery/rounds'):
          'listDeliveryRounds',
      ('GET', '/v1/bookings/{bookingId}/delivery/link'): 'getDeliveryLink',
      ('GET', '/v1/bookings/{bookingId}/delivery/samples'):
          'listDeliverySamples',
      ('PUT', '/v1/bookings/{bookingId}/delivery/samples/{fileId}'):
          'attachDeliverySample',
      ('DELETE', '/v1/bookings/{bookingId}/delivery/samples/{fileId}'):
          'discardDeliverySample',
      ('POST', '/v1/bookings/{bookingId}/review'): 'submitReview',
      ('GET', '/v1/bookings/{bookingId}/review'): 'getBookingReview',
      ('GET', '/v1/photographers/{photographerId}/reviews'):
          'listPhotographerReviews',
      ('POST', '/v1/disputes'): 'openDispute',
      ('GET', '/v1/disputes'): 'listDisputes',
      ('GET', '/v1/disputes/{disputeId}'): 'getDispute',
      ('POST', '/v1/support/messages'): 'sendSupportMessage',
      ('GET', '/v1/support/threads/{threadId}'): 'getSupportThread',
      ('GET', '/v1/support/threads/{threadId}/messages'):
          'listSupportMessages',
    };
    expect(cluster, hasLength(19));
    cluster.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    // The app calls nothing else of the delivery paths.
    expect(
      {
        for (final (m, p) in apiOperations)
          if (p.contains('/delivery/') ||
              (p.endsWith('/review') && !p.startsWith('/v1/staff/')) ||
              p.endsWith('/reviews') ||
              p.startsWith('/v1/disputes') ||
              p.startsWith('/v1/support/'))
            (m, p),
      },
      cluster.keys.toSet(),
    );
  });

  test('snapshot: cancel-late answers the booking, submit takes sample ids (#55)', () {
    final result = schemas['CancelLateDeliveryResult'] as YamlMap;
    expect(result['required'], ['booking']);
    expect((result['properties'] as YamlMap).keys, ['booking']);
    final submit = schemas['SubmitDeliveryRequest'] as YamlMap;
    expect(
      submit['required'],
      containsAll(['sampleIds', 'link', 'photoCount']),
    );
    final round = schemas['DeliveryRoundResult'] as YamlMap;
    expect((round['properties'] as YamlMap).keys, ['round']);
    final help = schemas['SendSupportMessageResult'] as YamlMap;
    expect((help['properties'] as YamlMap).keys, containsAll(['threadId']));
  });

  test('snapshot: submit sampleIds carry the domain bounds 3..20 (#55)', () {
    // The app has no constant for these bounds (the controller compares
    // against a literal 3), so the test pins the domain's values.
    final submit = schemas['SubmitDeliveryRequest'] as YamlMap;
    final ids = (submit['properties'] as YamlMap)['sampleIds'] as YamlMap;
    expect(ids['minItems'], 3);
    expect(ids['maxItems'], 20);
  });

  test('the contract world has the delivery block the suites read (#55)', () {
    final world = loadYaml(
      File('test/data/contracts/contract-world.json').readAsStringSync(),
    ) as YamlMap;
    final delivery = world['delivery'] as YamlMap;
    expect(
      (delivery['bookings'] as YamlMap).keys,
      containsAll([
        'delivered',
        'approved',
        'shotLate',
        'disputed',
        'disputeResolved',
        'reviewed',
      ]),
    );
    expect((delivery['disputes'] as YamlMap).keys, containsAll(['open', 'resolved']));
    expect(((delivery['support'] as YamlMap)['helpThread'] as YamlMap).keys, containsAll(['ownerId', 'messages']));
  });
  test('snapshot has the event cluster operations the adapters use (#56)', () {
    const eventOps = [
      'saveEventDraft',
      'listEvents',
      'listNearbyEvents',
      'countNearbyEvents',
      'getEvent',
      'updateEvent',
      'publishEvent',
      'cancelEvent',
      'respondToHostConsent',
      'listMyEvents',
      'listHostInvitations',
      'listVenueRequests',
      'listEventRegistrations',
      'registerEvent',
      'getMyRegistration',
      'cancelRegistration',
      'checkTicketPayment',
      'getRegistrationContact',
      'checkInRegistration',
      'listMyTickets',
      'getEventChat',
      'getEventChatMe',
      'listEventChatMembers',
      'sendEventMessage',
      'moderateEventChat',
      'postEventAnnouncement',
      'listEventTimeline',
      'getEventTimelinePendingCount',
      'shareEventPost',
      'moderateEventTimeline',
    ];
    final operationIds = <String>{
      for (final pathItem in paths.values)
        if (pathItem is YamlMap)
          for (final op in pathItem.values)
            if (op is YamlMap && op.containsKey('operationId'))
              op['operationId'] as String,
    };
    for (final op in eventOps) {
      expect(operationIds.contains(op), isTrue, reason: 'missing operation: $op');
    }
  });

  test('the contract world has the events block the suites read (#56)', () {
    final world = loadYaml(
      File('test/data/contracts/contract-world.json').readAsStringSync(),
    ) as YamlMap;
    final events = world['events'] as YamlMap;
    expect(
      events.keys,
      containsAll(['host', 'open', 'paid', 'draftInvitation', 'completedWithTimeline']),
    );
    final timeline = (events['completedWithTimeline'] as YamlMap)['timeline'] as YamlMap;
    expect(timeline.keys, containsAll(['visible', 'pending']));
  });

  test('snapshot has the instant cluster operations the adapter uses (#57)', () {
    const cluster = <(String, String), String>{
      ('GET', '/v1/instant/config'): 'getInstantConfig',
      ('POST', '/v1/instant/requests'): 'createInstantRequest',
      ('GET', '/v1/instant/requests/active'): 'getMyActiveInstantRequest',
      ('GET', '/v1/instant/requests/{requestId}'): 'getInstantRequest',
      ('POST', '/v1/instant/requests/{requestId}/candidates'):
          'nextInstantCandidates',
      ('POST', '/v1/instant/requests/{requestId}/invites'): 'inviteInstant',
      ('POST', '/v1/instant/requests/{requestId}/payment-check'):
          'checkInstantPayment',
      ('POST', '/v1/instant/requests/{requestId}/cancel'):
          'cancelInstantRequest',
      ('POST', '/v1/instant/requests/{requestId}/complete'):
          'confirmInstantComplete',
      ('POST', '/v1/instant/requests/{requestId}/tick'): 'tickInstantRequest',
      ('PUT', '/v1/instant/presence'): 'setLiveShutter',
      ('GET', '/v1/instant/presence'): 'getInstantPresence',
      ('PUT', '/v1/instant/settings'): 'saveInstantSettings',
      ('PUT', '/v1/instant/presence/heartbeat'): 'heartbeatInstantPresence',
      ('GET', '/v1/instant/offers'): 'listInstantOffers',
      ('POST', '/v1/instant/offers/{offerId}/answer'): 'answerInstantOffer',
      ('GET', '/v1/instant/jobs/active'): 'getMyActiveInstantJob',
      ('POST', '/v1/instant/requests/{requestId}/job-actions'):
          'updateInstantJob',
      ('GET', '/v1/instant/requests/{requestId}/track'): 'getInstantTrack',
      ('PUT', '/v1/instant/requests/{requestId}/track'): 'shareInstantTrack',
      ('GET', '/v1/instant/requests/{requestId}/contact'):
          'getInstantRequestContact',
      ('GET', '/v1/instant/requests/{requestId}/meet-point'):
          'getInstantMeetPoint',
      ('PUT', '/v1/instant/requests/{requestId}/meet-point'):
          'shareInstantMeetPoint',
      ('DELETE', '/v1/instant/requests/{requestId}/meet-point'):
          'stopInstantMeetPoint',
    };
    expect(cluster, hasLength(24));
    cluster.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    // The staff routes are the dashboard's: the app calls none of them.
    expect({
      for (final (m, p) in apiOperations)
        if (p.startsWith('/v1/instant/') || p.startsWith('/v1/staff/instant'))
          (m, p),
    }, cluster.keys.toSet());
  });

  test('snapshot has the job cluster operations the adapter uses (#57)', () {
    const cluster = <(String, String), String>{
      ('POST', '/v1/jobs'): 'createJob',
      ('GET', '/v1/jobs'): 'listOpenJobs',
      ('GET', '/v1/jobs/{jobId}'): 'getJob',
      ('PATCH', '/v1/jobs/{jobId}'): 'updateJob',
      ('POST', '/v1/jobs/{jobId}/extend'): 'extendJob',
      ('POST', '/v1/jobs/{jobId}/close'): 'closeJob',
      ('POST', '/v1/jobs/{jobId}/invites'): 'inviteToJob',
      ('GET', '/v1/jobs/{jobId}/invites'): 'listJobInvites',
      ('GET', '/v1/jobs/{jobId}/quotes'): 'listJobQuotes',
      ('PUT', '/v1/jobs/{jobId}/quotes/me'): 'submitQuote',
      ('GET', '/v1/jobs/{jobId}/quotes/me'): 'getMyQuote',
      ('POST', '/v1/jobs/{jobId}/quotes/me/withdraw'): 'withdrawQuote',
      ('POST', '/v1/jobs/{jobId}/quotes/{photographerId}/decline'):
          'declineQuote',
      ('POST', '/v1/jobs/{jobId}/quotes/{photographerId}/accept'):
          'acceptQuote',
      ('POST', '/v1/jobs/{jobId}/inquiries'): 'openJobInquiry',
      ('GET', '/v1/me/jobs'): 'listMyJobs',
      ('GET', '/v1/me/quotes'): 'listMyQuotes',
      ('GET', '/v1/me/job-invites/unseen-count'): 'getUnseenJobInviteCount',
      ('POST', '/v1/jobs/{jobId}/quotes-seen'): 'markQuotesSeen',
      ('POST', '/v1/jobs/{jobId}/invites/me/seen'): 'markJobInviteSeen',
      ('POST', '/v1/jobs/{jobId}/views'): 'recordJobView',
    };
    expect(cluster, hasLength(21));
    cluster.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    expect({
      for (final (m, p) in apiOperations)
        if (p.startsWith('/v1/jobs') ||
            p == '/v1/me/jobs' ||
            p == '/v1/me/quotes' ||
            p == '/v1/me/job-invites/unseen-count')
          (m, p),
    }, cluster.keys.toSet());
  });

  test('GET /v1/config exists in the snapshot and ApiPaths builds it (be#65)', () {
    expect(ApiPaths.config, '/v1/config');
    expect(apiOperations, contains(('GET', '/v1/config')));
    final op = (paths['/v1/config'] as YamlMap)['get'] as YamlMap;
    expect(op['operationId'], 'getAppConfig');
    // Public: read before sign-in, so no token is required.
    expect(op['security'], isEmpty);
    expect((op['responses'] as YamlMap).keys, containsAll(['200', '304']));
  });

  test(
    'config.json parses with AppConfig.fromJson and carries every required '
    'top-level property of the AppConfig schema (be#65)',
    () {
      final json =
          jsonDecode(File('test/data/contracts/config.json').readAsStringSync())
              as Map<String, Object?>;
      final ok = ((paths['/v1/config'] as YamlMap)['get'] as YamlMap)['responses']
          as YamlMap;
      final content = (ok['200'] as YamlMap)['content'] as YamlMap;
      final schema = resolve((content['application/json'] as YamlMap)['schema']);
      final required = (schema['required'] as YamlList).cast<String>();
      expect(required, containsAll(['version', 'banks', 'money']));
      expect(json.keys, containsAll(required));
      // Every section the app models is declared by the schema.
      final props = (schema['properties'] as YamlMap).keys.cast<String>();
      expect(
        props,
        containsAll(
          ['version', 'banks', 'payoutAccount', 'areas', 'taxonomy', 'money'],
        ),
      );
      final config = AppConfig.fromJson(json);
      expect(config.version, AppConfig.schemaVersion);
      expect(config.banks, isNotEmpty);
    },
  );

  test('snapshot has the check-in operations the adapter uses (be#64)', () async {
    const cluster = <(String, String), String>{
      ('GET', '/v1/checkins/density'): 'getCheckinDensity',
      ('GET', '/v1/me/checkins'): 'listMyCheckins',
      ('GET', '/v1/users/{userId}/checkins'): 'listUserCheckins',
      ('GET', '/v1/me/checkin-settings'): 'getCheckinSettings',
      ('PUT', '/v1/me/checkin-settings'): 'setCheckinSettings',
    };
    cluster.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    expect({
      for (final (m, p) in apiOperations)
        if (p.contains('checkin')) (m, p),
    }, cluster.keys.toSet());

    // The density call sends only contract parameters, each matching its schema.
    final density =
        (paths['/v1/checkins/density'] as YamlMap)['get'] as YamlMap;
    final params = {
      for (final p in density['parameters'] as YamlList)
        (p as YamlMap)['name'] as String: p['schema'] as YamlMap,
    };
    final mock = MockApi({
      'GET /v1/checkins/density': (_) =>
          (200, {'precision': 5, 'items': <Object?>[]}),
    });
    for (final zoom in <double>[0, 9.999, 14.5, 15, 22]) {
      await HttpCheckinRepository(mock.api()).density(
        bounds: const GeoBounds(west: 105.123456789, south: 20, east: 106, north: 21),
        zoom: zoom,
        days: 365,
        inSeason: true,
      );
    }
    for (final r in mock.requests) {
      final q = r.url.queryParameters;
      expect(params.keys.toSet().containsAll(q.keys), isTrue, reason: '$q');
      for (final MapEntry(:key, :value) in q.entries) {
        final schema = params[key]!;
        if (schema['pattern'] case final String pattern) {
          expect(value, matches(RegExp(pattern)), reason: key);
        }
        if (schema['enum'] case final YamlList values) {
          expect(values, contains(value), reason: key);
        }
        if (schema['maxLength'] case final int max) {
          expect(value.length, lessThanOrEqualTo(max), reason: key);
        }
      }
    }

    // The settings body is exactly the contract's.
    final settings = resolve(schemas['CheckinSettings']);
    expect(
      checkinSettingsBody(true).keys.toSet(),
      (settings['properties'] as YamlMap).keys.toSet(),
    );
  });

  test('snapshot has the walk consent operation (be#224)', () {
    const call = ('PUT', '/v1/me/consents/spot-walks');
    expect(apiOperations, contains(call));
    final op = (paths[call.$2] as YamlMap)['put'] as YamlMap;
    expect(op['operationId'], 'putSpotWalksConsent');
    final schema = resolve(schemas['SpotWalksConsent']);
    final props = schema['properties'] as YamlMap;
    // The body is exactly the contract's.
    expect(
      spotWalksConsentBody(
        granted: true,
        version: walkConsentVersion,
        decidedAt: DateTime.utc(2026, 12, 27),
      ).keys.toSet(),
      props.keys.toSet(),
    );
    final version = props['version'] as YamlMap;
    expect(
      walkConsentVersion,
      matches(RegExp(version['pattern'] as String)),
    );
    expect(
      walkConsentVersion.length,
      lessThanOrEqualTo(version['maxLength'] as int),
    );
  });

  test('snapshot has the sponsored-ad operations and the ads policy (#431)', () {
    const cluster = <(String, String), String>{
      ('GET', '/v1/ads/sponsored'): 'getSponsoredAd',
      ('POST', '/v1/ads/sponsored/{adId}/events'): 'recordSponsoredAdEvent',
    };
    cluster.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    expect({
      for (final (m, p) in apiOperations)
        if (p.startsWith('/v1/ads/')) (m, p),
    }, cluster.keys.toSet());
    expect(ApiPaths.sponsoredAd, '/v1/ads/sponsored');
    expect(ApiPaths.sponsoredAdEvents('a b'), '/v1/ads/sponsored/a%20b/events');

    // The enums the app sends and reads are the contract's.
    expect(
      (resolve(schemas['SponsoredSlot'])['enum'] as YamlList).toSet(),
      {for (final s in SponsoredSlot.values) s.name},
    );
    final event = resolve(schemas['SponsoredAdEventRequest']);
    expect(
      ((event['properties'] as YamlMap)['kind'] as YamlMap)['enum'],
      [for (final e in SponsoredEvent.values) e.name],
    );
    // Every field AdsPolicy.parse reads is declared by the schema.
    final ads = resolve(schemas['AdsPolicy']);
    final props = ads['properties'] as YamlMap;
    expect(props.keys.toSet(), {'enabled', 'waiting', 'unlock', 'admob'});
    expect(
      ((props['unlock'] as YamlMap)['properties'] as YamlMap).keys.toSet(),
      {'enabled', 'freeCount', 'batchSize', 'admobFallback'},
    );
    expect(
      ((props['admob'] as YamlMap)['properties'] as YamlMap).keys.toSet(),
      {
        'androidBannerUnitId',
        'iosBannerUnitId',
        'androidRewardedUnitId',
        'iosRewardedUnitId',
      },
    );
    // The app config schema carries `ads` (optional: off when missing).
    final config = resolve(schemas['AppConfig']);
    expect((config['properties'] as YamlMap).keys, contains('ads'));
    expect(config['required'] as YamlList, isNot(contains('ads')));
  });

  test('snapshot has the phone-side QR login operations (#436)', () {
    const cluster = <(String, String), String>{
      ('POST', '/v1/auth/qr-sessions/{sessionId}/scan'): 'previewQrLoginSession',
      ('POST', '/v1/auth/qr-sessions/{sessionId}/approve'): 'approveQrLoginSession',
      ('POST', '/v1/auth/qr-sessions/{sessionId}/reject'): 'rejectQrLoginSession',
    };
    cluster.forEach((call, operationId) {
      final (method, path) = call;
      expect(apiOperations, contains(call), reason: '$method $path');
      final op = (paths[path] as YamlMap)[method.toLowerCase()] as YamlMap;
      expect(op['operationId'], operationId, reason: '$method $path');
    });
    // The app never calls the desktop-side operations (create, status, claim).
    expect({
      for (final (m, p) in apiOperations)
        if (p.startsWith('/v1/auth/qr-sessions')) (m, p),
    }, cluster.keys.toSet());
    expect(ApiPaths.qrLoginScan('a b'), '/v1/auth/qr-sessions/a%20b/scan');
    expect(ApiPaths.qrLoginApprove('s1'), '/v1/auth/qr-sessions/s1/approve');
    expect(ApiPaths.qrLoginReject('s1'), '/v1/auth/qr-sessions/s1/reject');

    Set<String> props(String schema) =>
        ((resolve(schemas[schema])['properties']) as YamlMap).keys
            .cast<String>()
            .toSet();
    expect(props('QrLoginScanRequest'), {'scanToken'});
    expect(props('ApproveQrLoginSessionRequest'), {'scanToken', 'matchCode'});
    final preview = resolve(schemas['QrLoginPreview']);
    expect((preview['required'] as YamlList).toSet(), {
      'sessionId',
      'deviceLabel',
      'ipHint',
      'createdAt',
      'expiresAt',
      'matchChoices',
      'accountKind',
    });
    expect(
      ((preview['properties'] as YamlMap)['accountKind'] as YamlMap)['enum'],
      [for (final k in QrLoginAccountKind.values) k.wire],
    );
    // The secret pattern the parser checks is the contract's.
    expect(resolve(schemas['QrSecret'])['pattern'], r'^[A-Za-z0-9_-]{43}$');
  });

  group('viewpoints (be#77, be#81, be#82, be#83)', () {
    Set<String> props(String schema) =>
        (resolve(schemas[schema])['properties'] as YamlMap).keys
            .cast<String>()
            .toSet();
    Set<String> required(String schema) =>
        ((resolve(schemas[schema])['required'] ?? YamlList()) as YamlList)
            .cast<String>()
            .toSet();
    Set<String> keysOf(Object? node) => {
      if (node is Map)
        for (final e in node.entries) ...{e.key as String, ...keysOf(e.value)},
      if (node is List) for (final v in node) ...keysOf(v),
    };

    test('every viewpoint operation is in apiOperations, each method on its path', () {
      for (final call in viewpointOperations) {
        expect(apiOperations, contains(call));
      }
      expect(viewpointOperations, hasLength(11));
    });

    test('ViewpointPaths builds exactly the viewpoint paths', () {
      String fill(String template) =>
          template.replaceAll(RegExp(r'\{\w+\}'), 'id1');
      expect(viewpointPaths, {
        for (final (_, p) in viewpointOperations) fill(p),
      });
    });

    test('CreateViewpointRequest has no elevationM and takes a clientId', () {
      expect(props('CreateViewpointRequest'), isNot(contains('elevationM')));
      expect(props('CreateViewpointRequest'), contains('clientId'));
      final pattern = (resolve(schemas['CreateViewpointRequest'])['properties']
          as YamlMap)['clientId']['pattern'] as String;
      expect(newUlid(), matches(RegExp(pattern)));
    });

    final fields = ViewpointFields(
      name: 'n',
      description: 'd',
      point: const MapPoint(lat: 1, lng: 2),
      capturedAt: DateTime.utc(2026),
      accuracyM: 3,
      floorCode: 'L1',
      zoneId: 'z',
      headingDeg: 4,
      bestTimes: const [BestTime.sunset],
      bestMonths: const [5],
      needsTicket: true,
      accessNote: 'a',
    );
    final photos = [PhotoRef(fileId: 'f', headingDeg: 1, capturedAt: DateTime.utc(2026))];

    test('every key createViewpointBody writes is a CreateViewpointRequest property', () {
      final body = createViewpointBody(fields, photos, clientId: 'c');
      expect(body.keys.toSet().difference(props('CreateViewpointRequest')), isEmpty);
      expect(required('CreateViewpointRequest').difference(body.keys.toSet()), isEmpty);
      final photo = (body['photos']! as List).single as Map;
      expect(photo.keys.toSet().difference(props('ViewpointPhotoInput')), isEmpty);
      expect(required('ViewpointPhotoInput').difference(photo.keys.toSet()), isEmpty);
      expect(keysOf(body), isNot(contains('elevationM')));
    });

    test('every key updateViewpointBody writes is an UpdateViewpointRequest property', () {
      final body = updateViewpointBody(fields, photos, version: 2);
      expect(body.keys.toSet().difference(props('UpdateViewpointRequest')), isEmpty);
      expect(required('UpdateViewpointRequest').difference(body.keys.toSet()), isEmpty);
      expect(body.keys, isNot(contains('pinnedRank')));
      expect(body.keys, isNot(contains('shortName')));
    });

    test('every key reviewBody writes is a ReviewViewpointRequest property', () {
      for (final body in [reviewBody(true, null), reviewBody(false, 'Ảnh mờ')]) {
        expect(body.keys.toSet().difference(props('ReviewViewpointRequest')), isEmpty);
        expect(required('ReviewViewpointRequest').difference(body.keys.toSet()), isEmpty);
      }
    });

    test('listStaffViewpoints has a sort query parameter with oldest and newest', () {
      final op = (paths['/v1/staff/viewpoints'] as YamlMap)['get'] as YamlMap;
      final sort = (op['parameters'] as YamlList).cast<YamlMap>().firstWhere(
        (p) => p['name'] == 'sort',
      );
      expect((sort['schema'] as YamlMap)['enum'], ['newest', 'oldest']);
      expect(ListSort.values.map((s) => s.code), ['newest', 'oldest']);
    });

    test('StaffViewpoint requires reviewableByMe, shortName and pinnedRank; public and path fields', () {
      expect(
        required('StaffViewpoint'),
        containsAll(['reviewableByMe', 'shortName', 'pinnedRank']),
      );
      expect(props('PublicViewpoint'), containsAll(['shortName', 'pinnedRank']));
      expect(props('SpotPath'), contains('viewpointId'));
    });

    test('getMyStaffRole exists at GET /v1/me/staff-role; MyStaffRole has exactly its three fields', () {
      final op = (paths['/v1/me/staff-role'] as YamlMap)['get'] as YamlMap;
      expect(op['operationId'], 'getMyStaffRole');
      expect(props('MyStaffRole'), {'role', 'mfaEnrolled', 'stepUpRequired'});
      expect(
        (resolve(schemas['MyStaffRole'])['properties'] as YamlMap)['role']['enum'],
        containsAll(['creator', 'admin']),
      );
    });

    test('the parsers read every required field the schemas list', () {
      expect(required('SpotViewpoints'), containsAll(['zones', 'floors', 'paths', 'viewpoints']));
      expect(required('PathProfile'), {'samples', 'stats'});
      expect(
        props('PublicViewpointPhoto'),
        containsAll(['url', 'thumbUrl', 'width', 'height', 'headingDeg']),
      );
    });

    test('ImagePurpose enum of the contract has viewpoint_photo', () {
      final purposes = (resolve(schemas['ImagePurpose'])['enum'] as YamlList);
      expect(purposes, contains('viewpoint_photo'));
    });
  });
}
