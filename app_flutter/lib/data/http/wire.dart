// lib/data/http/wire.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_milestones.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/collab/collaboration.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/partner/partner.dart';
import 'package:photobooking/data/passes/pass_repository.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/staff/staff_paths.dart' show staffOperations;
import 'package:photobooking/data/studio/studio_relation.dart';
import 'package:photobooking/data/support/support_thread.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart'
    show viewpointOperations;

/// Paths of the booking-be contract. Ids are opaque [A-Za-z0-9_-].
abstract final class ApiPaths {
  /// Public app configuration (be#65); read before sign-in.
  static const config = '/v1/config';
  static const me = '/v1/me';
  static const myStaffRole = '/v1/me/staff-role';

  /// #436 phone side of the dashboard QR sign-in (scan, approve, reject).
  static String qrLoginSession(String id) =>
      '/v1/auth/qr-sessions/${Uri.encodeComponent(id)}';
  static String qrLoginScan(String id) => '${qrLoginSession(id)}/scan';
  static String qrLoginApprove(String id) => '${qrLoginSession(id)}/approve';
  static String qrLoginReject(String id) => '${qrLoginSession(id)}/reject';
  static String user(String id) => '/v1/users/${Uri.encodeComponent(id)}';
  static String userRole(String id) => '${user(id)}/role';
  static String userContact(String id) => '${user(id)}/contact';
  static String photographer(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}';
  static String contactChannels(String id) =>
      '${photographer(id)}/contact-channels';
  static String contactNumbers(String id) =>
      '${photographer(id)}/contact-numbers';
  static String serviceArea(String id) => '${photographer(id)}/service-area';
  static String contactSetup(String id) => '${photographer(id)}/contact-setup';
  static const contactLinks = '/v1/contact-links';
  static String device(String installationId) =>
      '/v1/me/devices/${Uri.encodeComponent(installationId)}';
  static const events = '/v1/events';
  static const files = '/v1/files';
  static String file(String id) => '/v1/files/${Uri.encodeComponent(id)}';
  static String fileComplete(String id) => '${file(id)}/complete';
  static const account = '/v1/me/account';
  static const deletionBlockers = '/v1/me/account/blockers';
  static const accountDeletion = '/v1/me/account/deletion';
  static const accountRestore = '/v1/me/account/restore';
  static const dataExports = '/v1/me/data-exports';
  static const latestDataExport = '/v1/me/data-exports/latest';
  static String dataExportDownload(String id) =>
      '/v1/me/data-exports/${Uri.encodeComponent(id)}/download';
  static const blockIndex = '/v1/me/blocks/index';
  static const blocks = '/v1/me/blocks';
  static String block(String userId) =>
      '/v1/me/blocks/${Uri.encodeComponent(userId)}';
  static const myViolations = '/v1/me/violations';
  static String appealViolation(String id) =>
      '/v1/me/violations/${Uri.encodeComponent(id)}/appeal';
  static const reports = '/v1/reports';
  static const providerType = '/v1/me/provider-type';
  static const studioAddress = '/v1/me/studio-address';
  static const discoveryVisibility = '/v1/me/discovery-visibility';
  static const myIntro = '/v1/me/photographer/intro';
  static const mySkills = '/v1/me/photographer/skills';
  static String photographerSkills(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/skills';
  static String photographerServices(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/services';
  static const myServices = '/v1/me/photographer/services';
  static String myService(String serviceId) =>
      '/v1/me/photographer/services/${Uri.encodeComponent(serviceId)}';
  static const myServiceOrder = '/v1/me/photographer/services/order';
  static String follow(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/follow';
  static const following = '/v1/me/following';
  static const followingIds = '/v1/me/following/ids';
  static String followers(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/followers';
  static const savedPhotographers = '/v1/me/saved-photographers';
  static String savedPhotographer(String id) =>
      '/v1/me/saved-photographers/${Uri.encodeComponent(id)}';
  static const socialCounts = '/v1/me/social-counts';
  // #52 content: posts, likes and saves.
  static const posts = '/v1/posts';
  static String post(String id) => '/v1/posts/${Uri.encodeComponent(id)}';
  static String postLike(String id) => '${post(id)}/like';
  static String postSave(String id) => '${post(id)}/save';
  static String photographerPosts(String id) => '${photographer(id)}/posts';
  static String userPosts(String id) => '${user(id)}/posts';
  static String userPostsCount(String id) => '${user(id)}/posts/count';
  static String albumPosts(String id) =>
      '/v1/albums/${Uri.encodeComponent(id)}/posts';
  static const myEngagement = '/v1/me/engagement';
  static const savedPosts = '/v1/me/saved-posts';
  static const albums = '/v1/albums';
  static String album(String id) => '/v1/albums/${Uri.encodeComponent(id)}';
  static const albumsReorder = '/v1/albums/reorder';
  static const albumsMovePosts = '/v1/albums/move-posts';
  static String albumReorderPosts(String id) => '${album(id)}/reorder-posts';
  static String photographerAlbums(String id) => '${photographer(id)}/albums';
  static const awards = '/v1/awards';
  static String award(String id) => '/v1/awards/${Uri.encodeComponent(id)}';
  static const myAwards = '/v1/me/awards';
  static const myNormalisation = '/v1/me/normalisation';
  static const myNormalisationProposals = '/v1/me/normalisation/proposals';
  static String confirmNormalisationProposal(String id) =>
      '$myNormalisationProposals/${Uri.encodeComponent(id)}/confirm';
  static String rejectNormalisationProposal(String id) =>
      '$myNormalisationProposals/${Uri.encodeComponent(id)}/reject';
  static String photographerAwards(String id) => '${photographer(id)}/awards';
  static const badges = '/v1/badges';
  static String userBadges(String id) => '${user(id)}/badges';
  static const myBadgeProgress = '/v1/me/badge-progress';
  static const hotSpots = '/v1/spots/hot';
  static const spotSignals = '/v1/spots/signals';
  static const spotDirectory = '/v1/spots/directory';
  static String spot(String id) => '/v1/spots/${Uri.encodeComponent(id)}';
  /// Borders and walking paths in one map tile (be#175); public.
  static const spotLookup = '/v1/spots/lookup';
  static String spotShapeTile(String z, String x, String y) =>
      '/v1/public/spots/shapes/$z/$x/$y';
  static String spotPosts(String id) => '${spot(id)}/posts';
  // be#63: saved photo spots.
  static String spotSave(String id) => '${spot(id)}/save';
  static const savedSpots = '/v1/me/saved-spots';
  static const savedSpotsCheck = '/v1/me/saved-spots/check';
  // be#161, be#162: my recorded walks and the fee rewards they earn.
  static const spotWalks = '/v1/spot-walks';
  static const mySpotWalks = '/v1/me/spot-walks';
  static String mySpotWalk(String id) =>
      '$mySpotWalks/${Uri.encodeComponent(id)}';
  // be#224: the answer to collecting walks.
  static const spotWalksConsent = '/v1/me/consents/spot-walks';
  static const myFeeRewards = '/v1/me/fee-rewards';
  static const exploreCatalog = '/v1/discovery/explore';
  static const photographerSummaries = '/v1/discovery/photographers';
  static const freeThisWeek = '/v1/discovery/free-this-week';
  static const candidates = '/v1/discovery/candidates';

  // ── money (#53) ──
  static String payment(String id) => '/v1/payments/${Uri.encodeComponent(id)}';
  static String paymentInstructions(String id) => '${payment(id)}/instructions';
  static String paymentFakeConfirm(String id) => '${payment(id)}/fake-confirm';
  static const myPayments = '/v1/me/payments';
  static const myPaymentTotals = '/v1/me/payments/totals';
  static const pendingRefund = '/v1/refunds/pending';
  static String refund(String id) => '/v1/refunds/${Uri.encodeComponent(id)}';
  static String refundAccountLookup(String id) => '${refund(id)}/account-lookup';
  static String refundAccount(String id) => '${refund(id)}/account';
  static const myEarnings = '/v1/me/earnings';
  static const myEarningItems = '/v1/me/earnings/items';
  static const myPayoutAccount = '/v1/me/payout-account';
  static const payoutNameLookup = '/v1/me/payout-account/name-lookup';
  static const payoutOtp = '/v1/me/payout-account/otp';
  static const myVerification = '/v1/me/verification';
  static String verification(String step) => '/v1/me/verification/$step';
  static String taxCode(String code) => '/v1/tax-codes/${Uri.encodeComponent(code)}';

  // ── chat and notifications (#58) ──
  static const chats = '/v1/chats';
  static const chatInquiries = '/v1/chats/inquiries';
  static String chat(String id) => '/v1/chats/${Uri.encodeComponent(id)}';
  static String chatMessages(String id) => '${chat(id)}/messages';
  static String chatPins(String id) => '${chat(id)}/pins';
  static String chatRead(String id) => '${chat(id)}/read';
  static String chatMembers(String id) => '${chat(id)}/members';
  static String chatLeave(String id) => '${chat(id)}/leave';
  static const notifications = '/v1/notifications';
  static const unreadNotificationCount = '/v1/notifications/unread-count';
  static const notificationsRead = '/v1/notifications/read';
  static const notificationsReadAll = '/v1/notifications/read-all';
  static const notificationTargetExists = '/v1/notifications/target-exists';
  static const notificationPrefs = '/v1/me/notification-prefs';
  static String chatMessageAnswer(String chatId, String messageId) =>
      '${chatMessages(chatId)}/${Uri.encodeComponent(messageId)}/answer';

  // ── booking cluster (#54) ──
  static const bookings = '/v1/bookings';
  static const backupCandidates = '/v1/bookings/backup-candidates';
  static String booking(String id) =>
      '/v1/bookings/${Uri.encodeComponent(id)}';
  static String bookingContact(String id) => '${booking(id)}/contact';
  static String bookingEvents(String id) => '${booking(id)}/events';
  static String bookingMilestones(String id) => '${booking(id)}/milestones';
  static String bookingTransitions(String id) => '${booking(id)}/transitions';
  static String bookingShootAnswer(String id) => '${booking(id)}/shoot-answer';
  static String bookingRescheduleProposals(String id) =>
      '${booking(id)}/reschedule-proposals';
  static String bookingAssign(String id) => '${booking(id)}/assign';
  static String bookingChangeRequest(String id) =>
      '${booking(id)}/change-request';
  static String bookingChangeRequestDecline(String id) =>
      '${bookingChangeRequest(id)}/decline';
  static String bookingAssignmentReturn(String id) =>
      '${booking(id)}/assignment/return';
  static String bookingPayments(String id) => '${booking(id)}/payments';
  static String bookingPaymentsCheck(String id) =>
      '${bookingPayments(id)}/check';
  static String bookingPass(String id) => '${booking(id)}/pass';
  static String registrationPass(String eventId, String regId) =>
      '/v1/events/${Uri.encodeComponent(eventId)}/registrations/'
      '${Uri.encodeComponent(regId)}/pass';
  static const passScan = '/v1/passes/scan';
  static const addons = '/v1/addons';
  static String addon(String id) => '/v1/addons/${Uri.encodeComponent(id)}';
  static String providerAddons(String id) => '${photographer(id)}/addons';
  static const priceRules = '/v1/price-rules';
  static String priceRule(String id) =>
      '/v1/price-rules/${Uri.encodeComponent(id)}';
  static String priceRuleSplit(String id) => '${priceRule(id)}/split';
  static String priceRuleException(String id, String day) =>
      '${priceRule(id)}/exceptions/${Uri.encodeComponent(day)}';
  static String providerPriceRules(String id) =>
      '${photographer(id)}/price-rules';
  static String availability(String id) => '${photographer(id)}/availability';

  // ── studio, collab, recruit, organizer, spot schedules (#54 Task 20) ──
  static const studioRelations = '/v1/studio/relations';
  static const studioQuota = '/v1/studio/quota';
  static const studioInvites = '/v1/studio/invites';
  static String studioInvite(String relationId) =>
      '$studioInvites/${Uri.encodeComponent(relationId)}';
  static String studioInviteRespond(String relationId) =>
      '${studioInvite(relationId)}/respond';
  static String studioJoinRequests(String studioId) =>
      '/v1/studios/${Uri.encodeComponent(studioId)}/join-requests';
  static String studioJoinRequest(String relationId) =>
      '/v1/studio/join-requests/${Uri.encodeComponent(relationId)}';
  static String studioJoinRequestRespond(String relationId) =>
      '${studioJoinRequest(relationId)}/respond';
  static String studioMember(String memberId) =>
      '/v1/studio/members/${Uri.encodeComponent(memberId)}';
  static const studioLeave = '/v1/studio/membership/leave';
  static const studioCandidates = '/v1/studio/invite-candidates';
  static String studioAssignmentOptions(String bookingId) =>
      '/v1/studio/bookings/${Uri.encodeComponent(bookingId)}/assignment-options';
  static const collaborations = '/v1/collaborations';
  static const collaborationInvites = '/v1/collaborations/invites';
  static String collaborationInvite(String collaboratorId) =>
      '$collaborationInvites/${Uri.encodeComponent(collaboratorId)}';
  static String collaborationFee(String collaboratorId) =>
      '$collaborations/${Uri.encodeComponent(collaboratorId)}/default-fee';
  static String collaborationRespond(String studioId) =>
      '$collaborations/${Uri.encodeComponent(studioId)}/respond';
  static String collaborationEnd(String studioId, String collaboratorId) =>
      '$collaborations/${Uri.encodeComponent(studioId)}/'
      '${Uri.encodeComponent(collaboratorId)}/end';
  static const collaborationChat = '/v1/collaborations/chat';
  static const collabJobs = '/v1/collab-jobs';
  static String collabJobOfferResponse(String bookingId) =>
      '$collabJobs/${Uri.encodeComponent(bookingId)}/offer-response';
  static String collabJobPaidReport(String bookingId) =>
      '$collabJobs/${Uri.encodeComponent(bookingId)}/paid-report';
  static String collabJobPayConfirmation(String bookingId) =>
      '$collabJobs/${Uri.encodeComponent(bookingId)}/pay-confirmation';
  static const recruitPosts = '/v1/recruit-posts';
  static String recruitPost(String postId) =>
      '$recruitPosts/${Uri.encodeComponent(postId)}';
  static String recruitPostClose(String postId) => '${recruitPost(postId)}/close';
  static String recruitPostRenew(String postId) => '${recruitPost(postId)}/renew';
  static String recruitApplications(String postId) =>
      '${recruitPost(postId)}/applications';
  static String recruitMyApplication(String postId) =>
      '${recruitApplications(postId)}/me';
  static String recruitApplicationRespond(String postId, String applicantId) =>
      '${recruitApplications(postId)}/${Uri.encodeComponent(applicantId)}/respond';
  static const recruitCounters = '/v1/recruit/counters';
  static const recruitProviderFacts = '/v1/recruit/provider-facts';
  static const myOrganizer = '/v1/organizers/me';
  static String organizer(String id) =>
      '/v1/organizers/${Uri.encodeComponent(id)}';
  static const gateStaff = '/v1/organizers/me/gate-staff';
  static String gateStaffMember(String staffUid) =>
      '$gateStaff/${Uri.encodeComponent(staffUid)}';
  static const gateInvites = '/v1/gate-staff/invites';
  static String gateStaffRespond(String organizerId) =>
      '${organizer(organizerId)}/gate-staff/me/respond';
  static const spotClaims = '/v1/spot-claims';
  static String spotManaged(String spotId) => '${spot(spotId)}/managed';
  static String spotResidents(String spotId) => '${spot(spotId)}/residents';
  static String spotResident(String spotId, String providerId) =>
      '${spotResidents(spotId)}/${Uri.encodeComponent(providerId)}';
  static String entryDay(String eventId, String day) =>
      '/v1/entry-events/${Uri.encodeComponent(eventId)}/days/'
      '${Uri.encodeComponent(day)}';
  static String entryDayClose(String eventId, String day) =>
      '${entryDay(eventId, day)}/close';
  static String spotEntryEvent(String spotId) => '${spot(spotId)}/entry-event';
  static String spotSchedulesAt(String spotId) => '${spot(spotId)}/schedules';
  static String spotSlotOffersAt(String spotId) => '${spot(spotId)}/slot-offers';
  static const spotSchedules = '/v1/spot-schedules';
  static String spotSchedule(String id) =>
      '$spotSchedules/${Uri.encodeComponent(id)}';
  static String spotScheduleDay(String id, String day) =>
      '${spotSchedule(id)}/days/${Uri.encodeComponent(day)}';
  static const slotOffers = '/v1/slot-offers';
  static String slotOffer(String id) =>
      '$slotOffers/${Uri.encodeComponent(id)}';
  static String slotOfferClose(String id) => '${slotOffer(id)}/close';

  // ── delivery, reviews, disputes, support (#55) ──
  static String _booking(String id) => '/v1/bookings/${Uri.encodeComponent(id)}';
  static String deliverySubmit(String bookingId) =>
      '${_booking(bookingId)}/delivery/submit';
  static String deliveryApprove(String bookingId) =>
      '${_booking(bookingId)}/delivery/approve';
  static String deliveryCancelLate(String bookingId) =>
      '${_booking(bookingId)}/delivery/cancel-late';
  static String deliveryRequestRevision(String bookingId) =>
      '${_booking(bookingId)}/delivery/request-revision';
  static String deliveryAnswerExtraRound(String bookingId) =>
      '${_booking(bookingId)}/delivery/answer-extra-round';
  static String deliveryRounds(String bookingId) =>
      '${_booking(bookingId)}/delivery/rounds';
  static String deliveryLink(String bookingId) =>
      '${_booking(bookingId)}/delivery/link';
  static String deliverySamples(String bookingId) =>
      '${_booking(bookingId)}/delivery/samples';
  static String deliverySample(String bookingId, String fileId) =>
      '${deliverySamples(bookingId)}/${Uri.encodeComponent(fileId)}';
  static String bookingReview(String bookingId) =>
      '${_booking(bookingId)}/review';
  static String photographerReviews(String photographerId) =>
      '/v1/photographers/${Uri.encodeComponent(photographerId)}/reviews';
  static const disputes = '/v1/disputes';
  static String dispute(String id) => '$disputes/${Uri.encodeComponent(id)}';
  static const supportMessages = '/v1/support/messages';
  static String supportThread(String id) =>
      '/v1/support/threads/${Uri.encodeComponent(id)}';
  static String supportThreadMessages(String id) =>
      '${supportThread(id)}/messages';

  // #56 events (S11, S12, S30).
  static const eventsUpcoming = '/v1/events/upcoming';
  static const eventsNearby = '/v1/events/nearby';
  static const eventsNearbyCount = '/v1/events/nearby/count';
  static const eventDrafts = '/v1/events/drafts';
  static String event(String id) => '/v1/events/${Uri.encodeComponent(id)}';
  static String eventPublish(String id) => '${event(id)}/publish';
  static String eventCancel(String id) => '${event(id)}/cancel';
  static String eventHostConsent(String id) => '${event(id)}/host-consent';
  static String eventVenueConsent(String id) => '${event(id)}/venue-consent';
  static const myEvents = '/v1/me/events';
  static const myEventInvitations = '/v1/me/event-invitations';
  static const myTickets = '/v1/me/tickets';
  static const venueRequests = '/v1/venue-requests';
  static String eventRegistrations(String id) => '${event(id)}/registrations';
  static String eventMyRegistration(String id) =>
      '${eventRegistrations(id)}/me';
  static String _eventRegistration(String id, String regId) =>
      '${eventRegistrations(id)}/${Uri.encodeComponent(regId)}';
  static String eventRegistrationCancel(String id, String regId) =>
      '${_eventRegistration(id, regId)}/cancel';
  static String eventRegistrationCheckPayment(String id, String regId) =>
      '${_eventRegistration(id, regId)}/check-payment';
  static String eventRegistrationContact(String id, String regId) =>
      '${_eventRegistration(id, regId)}/contact';
  static String eventCheckIn(String id) => '${event(id)}/check-in';
  static String entryEventRegistrations(String id) =>
      '/v1/entry-events/${Uri.encodeComponent(id)}/registrations';
  static String eventChat(String id) => '${event(id)}/chat';
  static String eventChatMe(String id) => '${eventChat(id)}/me';
  static String eventChatMembers(String id) => '${eventChat(id)}/members';
  static String eventChatMessages(String id) => '${eventChat(id)}/messages';
  static String eventChatModeration(String id) =>
      '${eventChat(id)}/moderation';
  static String eventChatAnnouncements(String id) =>
      '${eventChat(id)}/announcements';
  static String eventTimeline(String id) => '${event(id)}/timeline';
  static String eventTimelinePendingCount(String id) =>
      '${eventTimeline(id)}/pending-count';
  static String eventTimelinePosts(String id) => '${eventTimeline(id)}/posts';
  static String eventTimelineModeration(String id) =>
      '${eventTimeline(id)}/moderation';

  // #61 partner add-on services.
  static const myPartner = '/v1/partners/me';
  static const myPartnerEarnings = '/v1/partners/me/earnings';
  static const partnerLinks = '/v1/partner-links';
  static String partnerLink(String linkId) =>
      '/v1/partner-links/${Uri.encodeComponent(linkId)}';
  static String partnerLinkRespond(String linkId) =>
      '${partnerLink(linkId)}/respond';
  static String photographerPartners(String photographerId) =>
      '${photographer(photographerId)}/partners';
  static String bookingPartnerLines(String bookingId) =>
      '${_booking(bookingId)}/partner-lines';
  static String bookingPartnerLineCancel(String bookingId, String partnerId) =>
      '${bookingPartnerLines(bookingId)}/${Uri.encodeComponent(partnerId)}/cancel';

  // #57 instant booking "Chụp ngay" (S13, S14).
  static const instantConfig = '/v1/instant/config';
  static const instantRequests = '/v1/instant/requests';
  static const instantActiveRequest = '/v1/instant/requests/active';
  static String instantRequest(String id) =>
      '$instantRequests/${Uri.encodeComponent(id)}';
  static String instantCandidates(String id) =>
      '${instantRequest(id)}/candidates';
  static String instantInvites(String id) => '${instantRequest(id)}/invites';
  static String instantPaymentCheck(String id) =>
      '${instantRequest(id)}/payment-check';
  static String instantCancel(String id) => '${instantRequest(id)}/cancel';
  static String instantComplete(String id) => '${instantRequest(id)}/complete';
  static String instantTick(String id) => '${instantRequest(id)}/tick';
  static String instantJobActions(String id) =>
      '${instantRequest(id)}/job-actions';
  static String instantTrack(String id) => '${instantRequest(id)}/track';
  static String instantMeetPoint(String id) =>
      '${instantRequest(id)}/meet-point';
  static String instantContact(String id) => '${instantRequest(id)}/contact';
  static const instantPresence = '/v1/instant/presence';
  static const instantHeartbeat = '/v1/instant/presence/heartbeat';
  static const instantSettings = '/v1/instant/settings';
  static const instantOffers = '/v1/instant/offers';
  static String instantOfferAnswer(String id) =>
      '$instantOffers/${Uri.encodeComponent(id)}/answer';
  static const instantActiveJob = '/v1/instant/jobs/active';

  // #57 job posts and quotes (S15, S16).
  static const jobs = '/v1/jobs';
  static String job(String id) => '$jobs/${Uri.encodeComponent(id)}';
  static String jobExtend(String id) => '${job(id)}/extend';
  static String jobClose(String id) => '${job(id)}/close';
  static String jobInvites(String id) => '${job(id)}/invites';
  static String jobQuotes(String id) => '${job(id)}/quotes';
  static String jobMyQuote(String id) => '${jobQuotes(id)}/me';
  static String jobMyQuoteWithdraw(String id) => '${jobMyQuote(id)}/withdraw';
  static String jobQuoteDecline(String id, String photographerId) =>
      '${jobQuotes(id)}/${Uri.encodeComponent(photographerId)}/decline';
  static String jobQuoteAccept(String id, String photographerId) =>
      '${jobQuotes(id)}/${Uri.encodeComponent(photographerId)}/accept';
  static String jobInquiries(String id) => '${job(id)}/inquiries';
  static const myJobs = '/v1/me/jobs';
  static const myQuotes = '/v1/me/quotes';
  static const unseenJobInviteCount = '/v1/me/job-invites/unseen-count';
  static String jobQuotesSeen(String id) => '${job(id)}/quotes-seen';
  static String jobInviteSeen(String id) => '${jobInvites(id)}/me/seen';
  static String jobViews(String id) => '${job(id)}/views';

  // be#64 check-ins at photo spots (S29.12, S29.13).
  static const checkinDensity = '/v1/checkins/density';
  static const myCheckins = '/v1/me/checkins';
  static String userCheckins(String id) => '${user(id)}/checkins';
  static const checkinSettings = '/v1/me/checkin-settings';

  // be#66 area catalogue and place suggestions.
  static const areas = '/v1/areas';
  static const areaSuggest = '/v1/areas/suggest';
  static const areaResolve = '/v1/areas/resolve';
  static String area(String code) => '$areas/${Uri.encodeComponent(code)}';
  static const placeSuggest = '/v1/places/suggest';
  static String recentPlace(String kind, String id) =>
      '/v1/me/recent-places/${Uri.encodeComponent(kind)}/${Uri.encodeComponent(id)}';

  // #431 internal sponsored placements.
  static const sponsoredAd = '/v1/ads/sponsored';
  static String sponsoredAdEvents(String id) =>
      '$sponsoredAd/${Uri.encodeComponent(id)}/events';
}

/// Every (method, contract path) the app calls; test/data/http/openapi_drift_test.dart
/// checks each against openapi.yaml.
const apiOperations = <(String, String)>[
  ('GET', '/v1/config'),
  ('GET', '/v1/ads/sponsored'),
  ('POST', '/v1/ads/sponsored/{adId}/events'),
  ('GET', '/v1/areas'),
  ('GET', '/v1/areas/suggest'),
  ('GET', '/v1/areas/resolve'),
  ('GET', '/v1/areas/{code}'),
  ('GET', '/v1/places/suggest'),
  ('PUT', '/v1/me/recent-places/{kind}/{placeId}'),
  ('PUT', '/v1/me'),
  ('GET', '/v1/me/staff-role'),
  ('POST', '/v1/auth/qr-sessions/{sessionId}/scan'),
  ('POST', '/v1/auth/qr-sessions/{sessionId}/approve'),
  ('POST', '/v1/auth/qr-sessions/{sessionId}/reject'),
  ('GET', '/v1/users/{userId}'),
  ('PATCH', '/v1/users/{userId}'),
  ('PUT', '/v1/users/{userId}/role'),
  ('GET', '/v1/users/{userId}/contact'),
  ('PUT', '/v1/users/{userId}/contact'),
  ('GET', '/v1/photographers/{photographerId}/contact-channels'),
  ('GET', '/v1/photographers/{photographerId}/contact-numbers'),
  ('GET', '/v1/photographers/{photographerId}/service-area'),
  ('PUT', '/v1/photographers/{photographerId}/contact-setup'),
  ('POST', '/v1/contact-links'),
  ('PUT', '/v1/me/devices/{installationId}'),
  ('DELETE', '/v1/me/devices/{installationId}'),
  ('GET', '/v1/events'),
  ('POST', '/v1/files'),
  ('POST', '/v1/files/{fileId}/complete'),
  ('GET', '/v1/files/{fileId}'),
  ('DELETE', '/v1/files/{fileId}'),
  ('GET', '/v1/me/account'),
  ('GET', '/v1/me/account/blockers'),
  ('POST', '/v1/me/account/deletion'),
  ('POST', '/v1/me/account/restore'),
  ('POST', '/v1/me/data-exports'),
  ('GET', '/v1/me/data-exports/latest'),
  ('GET', '/v1/me/data-exports/{exportId}/download'),
  ('GET', '/v1/me/blocks/index'),
  ('GET', '/v1/me/blocks'),
  ('PUT', '/v1/me/blocks/{userId}'),
  ('DELETE', '/v1/me/blocks/{userId}'),
  ('GET', '/v1/me/violations'),
  ('POST', '/v1/me/violations/{id}/appeal'),
  ('POST', '/v1/reports'),
  ('GET', '/v1/photographers/{photographerId}'),
  ('PUT', '/v1/me/photographer/intro'),
  ('GET', '/v1/photographers/{photographerId}/skills'),
  ('PUT', '/v1/me/photographer/skills'),
  ('GET', '/v1/photographers/{photographerId}/services'),
  ('POST', '/v1/me/photographer/services'),
  ('PATCH', '/v1/me/photographer/services/{serviceId}'),
  ('PUT', '/v1/me/photographer/services/order'),
  ('PUT', '/v1/me/provider-type'),
  ('PUT', '/v1/me/studio-address'),
  ('GET', '/v1/me/studio-address'),
  ('PUT', '/v1/me/discovery-visibility'),
  ('PUT', '/v1/photographers/{photographerId}/follow'),
  ('DELETE', '/v1/photographers/{photographerId}/follow'),
  ('GET', '/v1/photographers/{photographerId}/follow'),
  ('GET', '/v1/me/following'),
  ('GET', '/v1/me/following/ids'),
  ('GET', '/v1/photographers/{photographerId}/followers'),
  ('PUT', '/v1/me/saved-photographers/{photographerId}'),
  ('DELETE', '/v1/me/saved-photographers/{photographerId}'),
  ('GET', '/v1/me/saved-photographers/{photographerId}'),
  ('GET', '/v1/me/saved-photographers'),
  ('GET', '/v1/me/social-counts'),
  ('GET', '/v1/posts'),
  ('POST', '/v1/posts'),
  ('GET', '/v1/posts/{postId}'),
  ('PUT', '/v1/posts/{postId}/like'),
  ('DELETE', '/v1/posts/{postId}/like'),
  ('PUT', '/v1/posts/{postId}/save'),
  ('DELETE', '/v1/posts/{postId}/save'),
  ('GET', '/v1/photographers/{photographerId}/posts'),
  ('GET', '/v1/users/{userId}/posts'),
  ('GET', '/v1/users/{userId}/posts/count'),
  ('GET', '/v1/albums/{albumId}/posts'),
  ('GET', '/v1/me/engagement'),
  ('GET', '/v1/me/saved-posts'),
  ('POST', '/v1/albums'),
  ('GET', '/v1/albums/{albumId}'),
  ('PATCH', '/v1/albums/{albumId}'),
  ('DELETE', '/v1/albums/{albumId}'),
  ('POST', '/v1/albums/reorder'),
  ('POST', '/v1/albums/move-posts'),
  ('POST', '/v1/albums/{albumId}/reorder-posts'),
  ('GET', '/v1/photographers/{photographerId}/albums'),
  ('POST', '/v1/awards'),
  ('GET', '/v1/awards/{awardId}'),
  ('PATCH', '/v1/awards/{awardId}'),
  ('DELETE', '/v1/awards/{awardId}'),
  ('GET', '/v1/me/awards'),
  ('GET', '/v1/me/normalisation'),
  ('GET', '/v1/me/normalisation/proposals'),
  ('POST', '/v1/me/normalisation/proposals/{proposalId}/confirm'),
  ('POST', '/v1/me/normalisation/proposals/{proposalId}/reject'),
  ('GET', '/v1/photographers/{photographerId}/awards'),
  ('GET', '/v1/badges'),
  ('GET', '/v1/users/{userId}/badges'),
  ('GET', '/v1/me/badge-progress'),
  ('GET', '/v1/spots/hot'),
  ('POST', '/v1/spots/signals'),
  ('GET', '/v1/spots/directory'),
  ('GET', '/v1/spots/{spotId}'),
  ('GET', '/v1/spots/{spotId}/posts'),
  ('POST', '/v1/spots/lookup'),
  ('GET', '/v1/public/spots/shapes/{z}/{x}/{y}'),
  // be#64 check-ins.
  ('GET', '/v1/checkins/density'),
  ('GET', '/v1/me/checkins'),
  ('GET', '/v1/users/{userId}/checkins'),
  ('GET', '/v1/me/checkin-settings'),
  ('PUT', '/v1/me/checkin-settings'),
  ('PUT', '/v1/spots/{spotId}/save'),
  ('DELETE', '/v1/spots/{spotId}/save'),
  ('GET', '/v1/me/saved-spots'),
  ('GET', '/v1/me/saved-spots/check'),
  ('POST', '/v1/spot-walks'),
  ('GET', '/v1/me/spot-walks'),
  ('GET', '/v1/me/spot-walks/{walkId}'),
  ('DELETE', '/v1/me/spot-walks/{walkId}'),
  ('PUT', '/v1/me/consents/spot-walks'),
  ('GET', '/v1/me/fee-rewards'),
  ('GET', '/v1/discovery/explore'),
  ('GET', '/v1/discovery/photographers'),
  ('GET', '/v1/discovery/free-this-week'),
  ('GET', '/v1/discovery/candidates'),
  // #58 chat and notifications.
  ('GET', '/v1/chats'),
  ('POST', '/v1/chats/inquiries'),
  ('GET', '/v1/chats/{chatId}'),
  ('GET', '/v1/chats/{chatId}/messages'),
  ('POST', '/v1/chats/{chatId}/messages'),
  ('GET', '/v1/chats/{chatId}/pins'),
  ('PUT', '/v1/chats/{chatId}/read'),
  ('GET', '/v1/chats/{chatId}/members'),
  ('POST', '/v1/chats/{chatId}/leave'),
  ('POST', '/v1/bookings/{bookingId}/reschedule-proposals'),
  ('POST', '/v1/chats/{chatId}/messages/{messageId}/answer'),
  ('GET', '/v1/notifications'),
  ('GET', '/v1/notifications/unread-count'),
  ('POST', '/v1/notifications/read'),
  ('POST', '/v1/notifications/read-all'),
  ('GET', '/v1/notifications/target-exists'),
  ('GET', '/v1/me/notification-prefs'),
  ('PUT', '/v1/me/notification-prefs'),
  // #54 booking cluster: bookings, payments, add-ons, price rules,
  // availability and passes.
  ('GET', '/v1/bookings'),
  ('POST', '/v1/bookings'),
  ('GET', ApiPaths.backupCandidates),
  ('GET', '/v1/bookings/{bookingId}'),
  ('GET', '/v1/bookings/{bookingId}/contact'),
  ('GET', '/v1/bookings/{bookingId}/events'),
  ('GET', '/v1/bookings/{bookingId}/milestones'),
  ('POST', '/v1/bookings/{bookingId}/transitions'),
  ('POST', '/v1/bookings/{bookingId}/shoot-answer'),
  ('POST', '/v1/bookings/{bookingId}/assign'),
  ('POST', '/v1/bookings/{bookingId}/change-request'),
  ('POST', '/v1/bookings/{bookingId}/change-request/decline'),
  ('POST', '/v1/bookings/{bookingId}/assignment/return'),
  ('POST', '/v1/bookings/{bookingId}/payments'),
  ('POST', '/v1/bookings/{bookingId}/payments/check'),
  ('POST', '/v1/payments/{paymentId}/fake-confirm'),
  ('GET', '/v1/bookings/{bookingId}/pass'),
  ('GET', '/v1/events/{eventId}/registrations/{registrationId}/pass'),
  ('POST', '/v1/passes/scan'),
  ('GET', '/v1/addons'),
  ('POST', '/v1/addons'),
  ('DELETE', '/v1/addons/{addonId}'),
  ('GET', '/v1/photographers/{photographerId}/addons'),
  ('GET', '/v1/photographers/{photographerId}/price-rules'),
  ('POST', '/v1/price-rules'),
  ('DELETE', '/v1/price-rules/{ruleId}'),
  ('PUT', '/v1/price-rules/{ruleId}/exceptions/{day}'),
  ('POST', '/v1/price-rules/{ruleId}/split'),
  ('GET', '/v1/photographers/{photographerId}/availability'),
  ('PUT', '/v1/photographers/{photographerId}/availability'),
  // #54 Task 20: studio, collab, recruit, organizer, spot schedules.
  ('GET', '/v1/studio/relations'),
  ('GET', '/v1/studio/quota'),
  ('POST', '/v1/studio/invites'),
  ('DELETE', '/v1/studio/invites/{relationId}'),
  ('POST', '/v1/studio/invites/{relationId}/respond'),
  ('POST', '/v1/studios/{studioId}/join-requests'),
  ('DELETE', '/v1/studio/join-requests/{relationId}'),
  ('POST', '/v1/studio/join-requests/{relationId}/respond'),
  ('DELETE', '/v1/studio/members/{memberId}'),
  ('POST', '/v1/studio/membership/leave'),
  ('GET', '/v1/studio/invite-candidates'),
  ('GET', '/v1/studio/bookings/{bookingId}/assignment-options'),
  ('GET', '/v1/collaborations'),
  ('POST', '/v1/collaborations/invites'),
  ('DELETE', '/v1/collaborations/invites/{collaboratorId}'),
  ('PUT', '/v1/collaborations/{collaboratorId}/default-fee'),
  ('POST', '/v1/collaborations/{studioId}/respond'),
  ('POST', '/v1/collaborations/{studioId}/{collaboratorId}/end'),
  ('POST', '/v1/collaborations/chat'),
  ('GET', '/v1/collab-jobs'),
  ('POST', '/v1/collab-jobs/{bookingId}/offer-response'),
  ('POST', '/v1/collab-jobs/{bookingId}/paid-report'),
  ('POST', '/v1/collab-jobs/{bookingId}/pay-confirmation'),
  ('GET', '/v1/recruit-posts'),
  ('POST', '/v1/recruit-posts'),
  ('GET', '/v1/recruit-posts/{postId}'),
  ('PATCH', '/v1/recruit-posts/{postId}'),
  ('POST', '/v1/recruit-posts/{postId}/close'),
  ('POST', '/v1/recruit-posts/{postId}/renew'),
  ('GET', '/v1/recruit-posts/{postId}/applications'),
  ('POST', '/v1/recruit-posts/{postId}/applications'),
  ('GET', '/v1/recruit-posts/{postId}/applications/me'),
  ('DELETE', '/v1/recruit-posts/{postId}/applications/me'),
  ('POST', '/v1/recruit-posts/{postId}/applications/{applicantId}/respond'),
  ('GET', '/v1/recruit/counters'),
  ('GET', '/v1/recruit/provider-facts'),
  ('GET', '/v1/organizers/me'),
  ('PUT', '/v1/organizers/me'),
  ('GET', '/v1/organizers/{organizerId}'),
  ('GET', '/v1/organizers/me/gate-staff'),
  ('POST', '/v1/organizers/me/gate-staff'),
  ('DELETE', '/v1/organizers/me/gate-staff/{staffUid}'),
  ('GET', '/v1/gate-staff/invites'),
  ('POST', '/v1/organizers/{organizerId}/gate-staff/me/respond'),
  ('GET', '/v1/spot-claims'),
  ('POST', '/v1/spot-claims'),
  ('PATCH', '/v1/spots/{spotId}/managed'),
  ('GET', '/v1/spots/{spotId}/residents'),
  ('PUT', '/v1/spots/{spotId}/residents/{providerId}'),
  ('DELETE', '/v1/spots/{spotId}/residents/{providerId}'),
  ('GET', '/v1/entry-events/{eventId}/days/{day}'),
  ('POST', '/v1/entry-events/{eventId}/days/{day}/close'),
  ('GET', '/v1/spots/{spotId}/entry-event'),
  ('GET', '/v1/spots/{spotId}/schedules'),
  ('GET', '/v1/spots/{spotId}/slot-offers'),
  ('GET', '/v1/spot-schedules'),
  ('POST', '/v1/spot-schedules'),
  ('GET', '/v1/spot-schedules/{scheduleId}'),
  ('DELETE', '/v1/spot-schedules/{scheduleId}'),
  ('GET', '/v1/spot-schedules/{scheduleId}/days/{day}'),
  ('GET', '/v1/slot-offers'),
  ('POST', '/v1/slot-offers'),
  ('GET', '/v1/slot-offers/{offerId}'),
  ('POST', '/v1/slot-offers/{offerId}/close'),
  // #55 delivery, reviews, disputes, support.
  ('POST', '/v1/bookings/{bookingId}/delivery/submit'),
  ('POST', '/v1/bookings/{bookingId}/delivery/approve'),
  ('POST', '/v1/bookings/{bookingId}/delivery/cancel-late'),
  ('POST', '/v1/bookings/{bookingId}/delivery/request-revision'),
  ('POST', '/v1/bookings/{bookingId}/delivery/answer-extra-round'),
  ('GET', '/v1/bookings/{bookingId}/delivery/rounds'),
  ('GET', '/v1/bookings/{bookingId}/delivery/link'),
  ('GET', '/v1/bookings/{bookingId}/delivery/samples'),
  ('PUT', '/v1/bookings/{bookingId}/delivery/samples/{fileId}'),
  ('DELETE', '/v1/bookings/{bookingId}/delivery/samples/{fileId}'),
  ('POST', '/v1/bookings/{bookingId}/review'),
  ('GET', '/v1/bookings/{bookingId}/review'),
  ('GET', '/v1/photographers/{photographerId}/reviews'),
  ('POST', '/v1/disputes'),
  ('GET', '/v1/disputes'),
  ('GET', '/v1/disputes/{disputeId}'),
  ('POST', '/v1/support/messages'),
  ('GET', '/v1/support/threads/{threadId}'),
  ('GET', '/v1/support/threads/{threadId}/messages'),
  // #56 events.
  ('GET', '/v1/events/upcoming'),
  ('GET', '/v1/events/nearby'),
  ('GET', '/v1/events/nearby/count'),
  ('POST', '/v1/events/drafts'),
  ('GET', '/v1/events/{eventId}'),
  ('PATCH', '/v1/events/{eventId}'),
  ('POST', '/v1/events/{eventId}/publish'),
  ('POST', '/v1/events/{eventId}/cancel'),
  ('POST', '/v1/events/{eventId}/host-consent'),
  ('POST', '/v1/events/{eventId}/venue-consent'),
  ('GET', '/v1/me/events'),
  ('GET', '/v1/me/event-invitations'),
  ('GET', '/v1/me/tickets'),
  ('GET', '/v1/venue-requests'),
  ('GET', '/v1/events/{eventId}/registrations'),
  ('POST', '/v1/events/{eventId}/registrations'),
  ('GET', '/v1/events/{eventId}/registrations/me'),
  ('POST', '/v1/events/{eventId}/registrations/{registrationId}/cancel'),
  ('POST', '/v1/events/{eventId}/registrations/{registrationId}/check-payment'),
  ('GET', '/v1/events/{eventId}/registrations/{registrationId}/contact'),
  ('POST', '/v1/events/{eventId}/check-in'),
  ('POST', '/v1/entry-events/{eventId}/registrations'),
  ('GET', '/v1/events/{eventId}/chat'),
  ('GET', '/v1/events/{eventId}/chat/me'),
  ('GET', '/v1/events/{eventId}/chat/members'),
  ('POST', '/v1/events/{eventId}/chat/messages'),
  ('POST', '/v1/events/{eventId}/chat/moderation'),
  ('POST', '/v1/events/{eventId}/chat/announcements'),
  ('GET', '/v1/events/{eventId}/timeline'),
  ('GET', '/v1/events/{eventId}/timeline/pending-count'),
  ('POST', '/v1/events/{eventId}/timeline/posts'),
  ('POST', '/v1/events/{eventId}/timeline/moderation'),
  // #61 partner add-on services.
  ('GET', '/v1/partners/me'),
  ('PUT', '/v1/partners/me'),
  ('GET', '/v1/partners/me/earnings'),
  ('GET', '/v1/partner-links'),
  ('POST', '/v1/partner-links'),
  ('POST', '/v1/partner-links/{linkId}/respond'),
  ('DELETE', '/v1/partner-links/{linkId}'),
  ('GET', '/v1/photographers/{photographerId}/partners'),
  ('POST', '/v1/bookings/{bookingId}/partner-lines/{partnerId}/cancel'),
  ('POST', '/v1/bookings/{bookingId}/partner-lines'),
  // #57 instant booking.
  ('GET', '/v1/instant/config'),
  ('POST', '/v1/instant/requests'),
  ('GET', '/v1/instant/requests/active'),
  ('GET', '/v1/instant/requests/{requestId}'),
  ('POST', '/v1/instant/requests/{requestId}/candidates'),
  ('POST', '/v1/instant/requests/{requestId}/invites'),
  ('POST', '/v1/instant/requests/{requestId}/payment-check'),
  ('POST', '/v1/instant/requests/{requestId}/cancel'),
  ('POST', '/v1/instant/requests/{requestId}/complete'),
  ('POST', '/v1/instant/requests/{requestId}/tick'),
  ('PUT', '/v1/instant/presence'),
  ('GET', '/v1/instant/presence'),
  ('PUT', '/v1/instant/settings'),
  ('PUT', '/v1/instant/presence/heartbeat'),
  ('GET', '/v1/instant/offers'),
  ('POST', '/v1/instant/offers/{offerId}/answer'),
  ('GET', '/v1/instant/jobs/active'),
  ('POST', '/v1/instant/requests/{requestId}/job-actions'),
  ('GET', '/v1/instant/requests/{requestId}/track'),
  ('PUT', '/v1/instant/requests/{requestId}/track'),
  ('GET', '/v1/instant/requests/{requestId}/meet-point'),
  ('PUT', '/v1/instant/requests/{requestId}/meet-point'),
  ('DELETE', '/v1/instant/requests/{requestId}/meet-point'),
  ('GET', '/v1/instant/requests/{requestId}/contact'),
  // #57 job posts and quotes.
  ('POST', '/v1/jobs'),
  ('GET', '/v1/jobs'),
  ('GET', '/v1/jobs/{jobId}'),
  ('PATCH', '/v1/jobs/{jobId}'),
  ('POST', '/v1/jobs/{jobId}/extend'),
  ('POST', '/v1/jobs/{jobId}/close'),
  ('POST', '/v1/jobs/{jobId}/invites'),
  ('GET', '/v1/jobs/{jobId}/invites'),
  ('GET', '/v1/jobs/{jobId}/quotes'),
  ('PUT', '/v1/jobs/{jobId}/quotes/me'),
  ('GET', '/v1/jobs/{jobId}/quotes/me'),
  ('POST', '/v1/jobs/{jobId}/quotes/me/withdraw'),
  ('POST', '/v1/jobs/{jobId}/quotes/{photographerId}/decline'),
  ('POST', '/v1/jobs/{jobId}/quotes/{photographerId}/accept'),
  ('POST', '/v1/jobs/{jobId}/inquiries'),
  ('GET', '/v1/me/jobs'),
  ('GET', '/v1/me/quotes'),
  ('GET', '/v1/me/job-invites/unseen-count'),
  ('POST', '/v1/jobs/{jobId}/quotes-seen'),
  ('POST', '/v1/jobs/{jobId}/invites/me/seen'),
  ('POST', '/v1/jobs/{jobId}/views'),
  ...viewpointOperations,
  ...staffOperations,
];

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String _name(String raw) => raw.length > 80 ? raw.substring(0, 80) : raw;

/// Same fallback name as FirestoreUserRepository.ensureProfile.
Map<String, Object?> ensureProfileBody(AuthUser user) {
  final given = user.displayName?.trim() ?? '';
  final name = given.isNotEmpty
      ? given
      : (user.email?.split('@').first ?? 'Người dùng');
  return {
    'displayName': _name(name.isEmpty ? 'Người dùng' : name),
    if (user.photoUrl != null) 'avatarUrl': user.photoUrl,
  };
}

Map<String, Object?> updateUserBody(String displayName) => {
  'displayName': _name(displayName),
};

Map<String, Object?> setRoleBody(UserRole role) => {'role': role.name};

UserProfile profileFromJson(Object? json) {
  final m = _map(json);
  if (m['id'] is! String || m['displayName'] is! String) _malformed();
  try {
    return UserProfile.fromJson({
      'uid': m['id'],
      'displayName': m['displayName'],
      'role': m['role'],
      'avatarUrl': m['avatarUrl'],
    });
  } on Object {
    _malformed();
  }
}

UserContact userContactFromJson(Object? json) {
  final m = _map(json);
  final phone = m['phone'];
  if (phone is! String) _malformed();
  return UserContact(
    phone: phone,
    phoneVerified: m['phoneVerified'] == true,
    allowZalo: m['allowZalo'] != false,
    allowWhatsApp: m['allowWhatsApp'] == true,
  );
}

Map<String, Object?> saveContactBody({
  required String phone,
  required bool allowZalo,
  required bool allowWhatsApp,
}) => {'phone': phone, 'allowZalo': allowZalo, 'allowWhatsApp': allowWhatsApp};

ContactChannels channelsFromJson(Object? json) =>
    ContactChannels.fromMap(_map(json)) ?? _malformed();

ContactNumbers numbersFromJson(Object? json) =>
    ContactNumbers.fromMap(_map(json)) ?? _malformed();

ServiceArea areaFromJson(Object? json) =>
    ServiceArea.fromMap(_map(json)) ?? _malformed();

Map<String, Object?> contactSetupBody({
  required ServiceArea area,
  required ContactChannels channels,
  required ContactNumbers numbers,
}) => {
  'area': area.toMap(),
  'channels': channels.toMap(),
  'numbers': numbers.toMap(),
};

Map<String, Object?> registerDeviceBody({
  required String token,
  required String platform,
  String provider = 'fcm',
}) => {'token': token, 'provider': provider, 'platform': platform};

// ── booking cluster (#54): schemas Booking, Addon, StudioRelation and
// Organizer of booking-be api/schemas/booking.yaml. Instants are ISO-8601 UTC,
// money integer VND, enums string codes. Required fields are strict (a
// missing or mistyped one is `malformed`); optional ones may be absent or null.

/// Typed reader over one JSON object; every failure is [ApiException.malformed].
class _Json {
  _Json(Object? json) : m = _map(json);

  final Map<String, dynamic> m;

  String str(String k) => m[k] is String ? m[k] as String : _malformed();
  String? optStr(String k) => m[k] == null ? null : str(k);

  int integer(String k) => _int(m[k]) ?? _malformed();
  int? optInt(String k) => m[k] == null ? null : integer(k);

  bool boolean(String k) => m[k] is bool ? m[k] as bool : _malformed();
  bool? optBool(String k) => m[k] == null ? null : boolean(k);

  DateTime time(String k) => _instant(m[k]);
  DateTime? optTime(String k) => m[k] == null ? null : time(k);

  _Json obj(String k) => _Json(m[k]);
  _Json? optObj(String k) => m[k] == null ? null : obj(k);

  List<Object?> list(String k) => m[k] is List ? m[k] as List : _malformed();
  List<Object?>? optList(String k) => m[k] == null ? null : list(k);

  List<String> strings(String k) => [
    for (final v in list(k)) v is String ? v : _malformed(),
  ];
}

/// A whole JSON number; `5.0` counts, `5.5` and strings do not.
int? _int(Object? v) {
  if (v is int) return v;
  if (v is double && v.isFinite && v == v.roundToDouble()) return v.toInt();
  return null;
}

/// An ISO-8601 UTC instant (`…Z`); a date that does not exist is malformed.
DateTime _instant(Object? v) {
  if (v is! String || !v.endsWith('Z') || v.length < 11) _malformed();
  final t = DateTime.tryParse(v);
  if (t == null || t.toIso8601String().substring(0, 10) != v.substring(0, 10)) {
    _malformed();
  }
  return t.toUtc();
}

String _iso(DateTime t) => t.toUtc().toIso8601String();

String? _isoN(DateTime? t) => t == null ? null : _iso(t);

R? _opt<R>(_Json? j, R Function(_Json) f) => j == null ? null : f(j);

T _enumOf<T>(String code, T? Function(String) parse) =>
    parse(code) ?? _malformed();

BookingStatus _statusOf(String code) =>
    _enumOf(code, bookingStatusFromCode);

String _statusCode(BookingStatus s) =>
    s == BookingStatus.revisionRequested ? 'revision_requested' : s.name;

EscrowStatus? _escrowOf(String code) => switch (code) {
  'held' => EscrowStatus.held,
  'released' => EscrowStatus.released,
  'disputed' => EscrowStatus.disputed,
  'refunded' => EscrowStatus.refunded,
  'partially_refunded' => EscrowStatus.partiallyRefunded,
  _ => null,
};

String _escrowCode(EscrowStatus s) =>
    s == EscrowStatus.partiallyRefunded ? 'partially_refunded' : s.name;

BookingPlace _placeFromJson(_Json j) {
  final point = j.optObj('point');
  if (point == null) return BookingPlace(name: j.str('name'));
  final lat = point.m['lat'];
  final lng = point.m['lng'];
  if (lat is! num || lng is! num) _malformed();
  return BookingPlace(
    name: j.str('name'),
    lat: lat.toDouble(),
    lng: lng.toDouble(),
  );
}

Map<String, Object?> _placeToJson(BookingPlace p) => {
  'name': p.name,
  if (p.lat != null && p.lng != null) 'point': {'lat': p.lat, 'lng': p.lng},
};

BookingAddonLine _addonLineFromJson(Object? json) {
  final j = _Json(json);
  return BookingAddonLine(
    addonId: j.str('addonId'),
    kind: _enumOf(j.str('kind'), AddonKind.fromCode),
    name: j.str('name'),
    unit: _enumOf(j.str('unit'), AddonUnit.fromCode),
    unitPrice: j.integer('unitPrice'),
    qty: j.integer('qty'),
    amount: j.integer('amount'),
    partnerId: j.optStr('partnerId'),
    partnerName: j.optStr('partnerName'),
  );
}

Map<String, Object?> _addonLineToJson(BookingAddonLine l) => {
  'addonId': l.addonId,
  'kind': l.kind.name,
  'name': l.name,
  'unit': l.unit.code,
  'unitPrice': l.unitPrice,
  'qty': l.qty,
  'amount': l.amount,
  'partnerId': ?l.partnerId,
  'partnerName': ?l.partnerName,
};

BookingPartyShare partyShareFromJson(Object? json) {
  final j = _Json(json);
  final role = j.str('role');
  if (role != 'photographer' && role != 'partner') _malformed();
  final status = j.optStr('status') ?? 'active';
  if (status != 'active' && status != 'cancelled') _malformed();
  return BookingPartyShare(
    partyId: j.str('partyId'),
    role: role,
    amountVnd: j.integer('amountVnd'),
    status: status,
  );
}

Map<String, Object?> partyShareToJson(BookingPartyShare s) => {
  'partyId': s.partyId,
  'role': s.role,
  'amountVnd': s.amountVnd,
  'status': s.status,
};

BookingCancel _cancelFromJson(_Json j) {
  final percent = j.m['refundPercent'];
  if (percent is! num) _malformed();
  return BookingCancel(
    by: j.str('by'),
    reason: j.optStr('reason'),
    at: j.time('at'),
    refundPercent: percent.round(),
  );
}

DeliveryCancel _deliveryCancelFromJson(_Json j) => DeliveryCancel(
  at: j.time('at'),
  dueAt: j.time('dueAt'),
  refundedAmount: j.integer('refundedAmount'),
);

EntryLine _entryLineFromJson(Object? json) {
  final j = _Json(json);
  return EntryLine(
    ticketTypeId: j.str('ticketTypeId'),
    name: j.optStr('name') ?? '',
    price: j.integer('price'),
    qty: j.integer('qty'),
  );
}

BookingEntry _entryFromJson(_Json j) {
  final waived = j.obj('waived');
  return BookingEntry(
    eventId: j.str('eventId'),
    visitDay: j.str('visitDay'),
    registrationId: j.optStr('registrationId'),
    items: [for (final i in j.list('items')) _entryLineFromJson(i)],
    providerTicket: j.boolean('providerTicket'),
    waivedProvider: waived.boolean('provider'),
    waivedGuests: waived.boolean('guests'),
    waivedGuestCount: j.optInt('waivedGuests') ?? 0,
    amount: j.integer('amount'),
  );
}

Map<String, Object?> _entryToJson(BookingEntry e) => {
  'eventId': e.eventId,
  'visitDay': e.visitDay,
  'items': [
    for (final i in e.items)
      {
        'ticketTypeId': i.ticketTypeId,
        'name': i.name,
        'price': i.price,
        'qty': i.qty,
      },
  ],
  'providerTicket': e.providerTicket,
  'waived': {'provider': e.waivedProvider, 'guests': e.waivedGuests},
  'waivedGuests': e.waivedGuestCount,
  'amount': e.amount,
  'registrationId': ?e.registrationId,
};

BookingCheckout _checkoutFromJson(_Json j) => BookingCheckout(
  paymentId: j.str('paymentId'),
  method: _enumOf(j.str('method'), PayMethod.fromCode),
  amount: j.integer('amount'),
  expiresAt: j.time('expiresAt'),
  transferCode: j.str('transferCode'),
  attempt: j.integer('attempt'),
  discountVnd: j.optInt('discountVnd'),
  qrPayload: j.optStr('qrPayload'),
  bankName: j.optStr('bankName'),
  accountMasked: j.optStr('accountMasked'),
  payUrl: j.optStr('payUrl'),
  bankAppsUrl: j.optStr('bankAppsUrl'),
);

/// The checkout of a payment (`createPayment`'s `checkout`).
BookingCheckout checkoutFromJson(Object? json) =>
    _checkoutFromJson(_Json(json));

Map<String, Object?> _checkoutToJson(BookingCheckout c) => {
  'paymentId': c.paymentId,
  'method': c.method.code,
  'amount': c.amount,
  'expiresAt': _iso(c.expiresAt),
  'transferCode': c.transferCode,
  'attempt': c.attempt,
  'discountVnd': ?c.discountVnd,
  'qrPayload': ?c.qrPayload,
  'bankName': ?c.bankName,
  'accountMasked': ?c.accountMasked,
  'payUrl': ?c.payUrl,
  'bankAppsUrl': ?c.bankAppsUrl,
};

StudioAssignment _assignmentFromJson(Object? json) {
  final j = _Json(json);
  final kind = j.str('assigneeKind');
  if (kind != 'member' && kind != 'collaborator') _malformed();
  return StudioAssignment(
    assigneeId: j.str('assigneeId'),
    assigneeKind: kind,
    at: j.time('at'),
    by: j.str('by'),
    reason: j.optStr('reason'),
    late: j.boolean('late'),
    offerExpiresAt: j.optTime('offerExpiresAt'),
    acceptedAt: j.optTime('acceptedAt'),
    declinedAt: j.optTime('declinedAt'),
  );
}

Map<String, Object?> _assignmentToJson(StudioAssignment a) => {
  'assigneeId': a.assigneeId,
  'assigneeKind': a.assigneeKind,
  'at': _iso(a.at),
  'by': a.by,
  'reason': ?a.reason,
  'late': a.late,
  'offerExpiresAt': ?_isoN(a.offerExpiresAt),
  'acceptedAt': ?_isoN(a.acceptedAt),
  'declinedAt': ?_isoN(a.declinedAt),
};

StudioChangeRequest _changeRequestFromJson(_Json j) => StudioChangeRequest(
  at: j.time('at'),
  note: j.optStr('note'),
  respondBy: j.time('respondBy'),
  status: _enumOf(
    j.str('status'),
    (c) => ChangeRequestStatus.values.where((s) => s.name == c).firstOrNull,
  ),
  declineReason: j.optStr('declineReason'),
  answeredAt: j.optTime('answeredAt'),
);

Map<String, Object?> _changeRequestToJson(StudioChangeRequest c) => {
  'at': _iso(c.at),
  'note': ?c.note,
  'respondBy': _iso(c.respondBy),
  'status': c.status.name,
  'declineReason': ?c.declineReason,
  'answeredAt': ?_isoN(c.answeredAt),
};

/// The start of a booking as an instant (`day` and `start` are Vietnam wall
/// clock); a day or time that does not exist is malformed.
DateTime _startInstant(String day, String start) {
  final d = parseDayKey(day);
  final t = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(start);
  if (d == null || t == null) _malformed();
  return fromVnWallClock(
    DateTime.utc(d.year, d.month, d.day, int.parse(t[1]!), int.parse(t[2]!)),
  );
}

/// The studio part of a booking: null unless `isStudio` is true. `day` and
/// `start` of the same object give the deadline when it is not sent.
StudioBookingInfo? studioBookingFromJson(Object? json) {
  final j = _Json(json);
  if (j.optBool('isStudio') != true) return null;
  final kind = j.optStr('assigneeKind');
  if (kind != null && kind != 'member' && kind != 'collaborator') _malformed();
  final status = switch (j.optStr('assignStatus')) {
    null || 'unassigned' => StudioAssignStatus.unassigned,
    'assigned' => StudioAssignStatus.assigned,
    _ => _malformed(),
  };
  final fault = j.optObj('studioFault');
  final returned = j.optObj('assignmentReturned');
  return StudioBookingInfo(
    assigneeId: j.optStr('assigneeId'),
    assigneeKind: kind,
    assigneeAccepted: j.optBool('assigneeAccepted') ?? false,
    assignStatus: status,
    // Optional in the contract (not every studio booking carries it): without
    // one the deadline is the booking's start, the latest it can be, as in
    // the Firestore mapper.
    assignDeadline:
        j.optTime('assignDeadline') ?? _startInstant(j.str('day'), j.str('start')),
    assignOverdue: j.optBool('assignOverdue') ?? false,
    assignedAt: j.optTime('assignedAt'),
    assignments: [
      for (final a in j.optList('assignments') ?? const <Object?>[])
        _assignmentFromJson(a),
    ],
    changeRequest: _opt(j.optObj('changeRequest'), _changeRequestFromJson),
    studioFault: fault == null
        ? null
        : StudioFault(
            kind: _enumOf(fault.str('kind'), StudioFaultKind.fromCode),
            at: fault.time('at'),
          ),
    returnedAt: returned?.time('at'),
    returnReason: returned?.optStr('reason'),
  );
}

/// A booking as the API returns it for one viewer. `deposit` and `remaining`
/// may be absent (the money fields follow the viewer): `deposit` reads 0 and
/// `remaining` the total minus the deposit, as the Firestore mapper does.
Booking bookingFromJson(Object? json) {
  final j = _Json(json);
  final s = j.obj('serviceSnapshot');
  final snapshot = BookingServiceSnapshot(
    name: s.str('name'),
    price: s.integer('price'),
    durationMinutes: s.integer('durationMinutes'),
    priceKind: switch (s.optStr('priceKind')) {
      null || 'base' => PriceKind.base,
      'rule' => PriceKind.rule,
      _ => _malformed(),
    },
    ruleName: s.optStr('ruleName'),
  );
  final addons = [
    for (final l in j.optList('addons') ?? const <Object?>[])
      _addonLineFromJson(l),
  ];
  final shares = [
    for (final sh in j.optList('shares') ?? const <Object?>[])
      partyShareFromJson(sh),
  ];
  final deposit = j.optInt('deposit') ?? 0;
  final total = addons.fold(snapshot.price, (t, l) => t + l.amount);
  final escrow = j.optStr('escrowStatus');
  return Booking(
    id: j.str('id'),
    customerId: j.str('customerId'),
    photographerId: j.str('photographerId'),
    serviceId: j.str('serviceId'),
    serviceSnapshot: snapshot,
    day: j.str('day'),
    start: j.str('start'),
    end: j.str('end'),
    place: _placeFromJson(j.obj('place')),
    note: j.optStr('note'),
    addons: addons,
    shares: shares,
    pickup: _opt(j.optObj('pickup'), _placeFromJson),
    status: _statusOf(j.str('status')),
    deposit: deposit,
    remaining: j.optInt('remaining') ?? total - deposit,
    discountVnd: j.optInt('discountVnd'),
    // An open string in the contract: an unknown state reads as null.
    escrowStatus: escrow == null ? null : _escrowOf(escrow),
    depositRefunded: j.optInt('depositRefunded'),
    depositPaidAt: j.optTime('depositPaidAt'),
    depositRefundedAt: j.optTime('depositRefundedAt'),
    refundAccountNeeded: j.optBool('refundAccountNeeded') ?? false,
    acceptDeadline: j.optTime('acceptDeadline'),
    cancel: _opt(j.optObj('cancel'), _cancelFromJson),
    completedAt: j.optTime('completedAt'),
    reviewedAt: j.optTime('reviewedAt'),
    disputeId: j.optStr('disputeId'),
    chatId: j.optStr('chatId'),
    source: j.optStr('source'),
    spotId: j.optStr('spotId'),
    spotScheduleId: j.optStr('spotScheduleId'),
    slotOfferId: j.optStr('slotOfferId'),
    entry: _opt(j.optObj('entry'), _entryFromJson),
    groupId: j.optStr('groupId'),
    passCode4: j.optStr('passCode4'),
    checkedInAt: j.optTime('checkedInAt'),
    shootQuestionAt: j.optTime('shootQuestionAt'),
    shootQuestionUntil: j.optTime('shootQuestionUntil'),
    shootDeniedAt: j.optTime('shootDeniedAt'),
    checkout: _opt(j.optObj('checkout'), _checkoutFromJson),
    payableUntil: j.optTime('payableUntil'),
    revisionsIncluded: j.optInt('revisionsIncluded') ?? 1,
    deliveryDays: j.optInt('deliveryDays') ?? 7,
    deliveryCancel: _opt(j.optObj('deliveryCancel'), _deliveryCancelFromJson),
    revisionsUsed: j.optInt('revisionsUsed') ?? 0,
    revisionsGranted: j.optInt('revisionsGranted') ?? 0,
    deliveryRound: j.optInt('deliveryRound') ?? 0,
    shotAt: j.optTime('shotAt'),
    deliveredAt: j.optTime('deliveredAt'),
    approvedAt: j.optTime('approvedAt'),
    checkUntil: j.optTime('checkUntil'),
    autoApproveAt: j.optTime('autoApproveAt'),
    autoApproveNoticeAt: j.optTime('autoApproveNoticeAt'),
    samplesPurged: j.optBool('samplesPurged') ?? false,
    jobId: j.optStr('jobId'),
    quoteId: j.optStr('quoteId'),
    studio: studioBookingFromJson(json),
    backups: [
      for (final b in j.optList('backups') ?? const <Object?>[])
        _backupFromJson(b),
    ],
    forwardCount: j.optInt('forwardCount') ?? 0,
    version: j.integer('version'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

BookingBackup _backupFromJson(Object? json) {
  final j = _Json(json);
  return BookingBackup(
    photographerId: j.str('photographerId'),
    serviceId: j.str('serviceId'),
    price: j.integer('price'),
  );
}

/// The wire form of [b]: the schema's fields only (the model's
/// `depositProvider` and `samplesPurgeAfter` are Firestore-only), nulls left out.
Map<String, Object?> bookingToJson(Booking b) {
  final s = b.studio;
  return {
    'id': b.id,
    'customerId': b.customerId,
    'photographerId': b.photographerId,
    'serviceId': b.serviceId,
    'serviceSnapshot': {
      'name': b.serviceSnapshot.name,
      'price': b.serviceSnapshot.price,
      'priceKind': b.serviceSnapshot.priceKind.name,
      'ruleName': ?b.serviceSnapshot.ruleName,
      'durationMinutes': b.serviceSnapshot.durationMinutes,
    },
    'day': b.day,
    'start': b.start,
    'end': b.end,
    'place': _placeToJson(b.place),
    'note': ?b.note,
    'addons': [for (final l in b.addons) _addonLineToJson(l)],
    if (b.shares.isNotEmpty)
      'shares': [for (final sh in b.shares) partyShareToJson(sh)],
    if (b.pickup case final v?) 'pickup': _placeToJson(v),
    'status': _statusCode(b.status),
    'deposit': b.deposit,
    'remaining': b.remaining,
    'discountVnd': ?b.discountVnd,
    if (b.escrowStatus case final v?) 'escrowStatus': _escrowCode(v),
    'depositRefunded': ?b.depositRefunded,
    'depositPaidAt': ?_isoN(b.depositPaidAt),
    'depositRefundedAt': ?_isoN(b.depositRefundedAt),
    'refundAccountNeeded': b.refundAccountNeeded,
    'acceptDeadline': ?_isoN(b.acceptDeadline),
    if (b.cancel case final c?)
      'cancel': {
        'by': c.by,
        'reason': ?c.reason,
        'at': _iso(c.at),
        'refundPercent': c.refundPercent,
      },
    'completedAt': ?_isoN(b.completedAt),
    'reviewedAt': ?_isoN(b.reviewedAt),
    'disputeId': ?b.disputeId,
    'chatId': ?b.chatId,
    'source': ?b.source,
    'spotId': ?b.spotId,
    'spotScheduleId': ?b.spotScheduleId,
    'slotOfferId': ?b.slotOfferId,
    if (b.entry case final v?) 'entry': _entryToJson(v),
    'groupId': ?b.groupId,
    'passCode4': ?b.passCode4,
    'checkedInAt': ?_isoN(b.checkedInAt),
    'shootQuestionAt': ?_isoN(b.shootQuestionAt),
    'shootQuestionUntil': ?_isoN(b.shootQuestionUntil),
    'shootDeniedAt': ?_isoN(b.shootDeniedAt),
    if (b.checkout case final v?) 'checkout': _checkoutToJson(v),
    'payableUntil': ?_isoN(b.payableUntil),
    'revisionsIncluded': b.revisionsIncluded,
    'deliveryDays': b.deliveryDays,
    if (b.deliveryCancel case final d?)
      'deliveryCancel': {
        'at': _iso(d.at),
        'dueAt': _iso(d.dueAt),
        'refundedAmount': d.refundedAmount,
      },
    'revisionsUsed': b.revisionsUsed,
    'revisionsGranted': b.revisionsGranted,
    'deliveryRound': b.deliveryRound,
    'shotAt': ?_isoN(b.shotAt),
    'deliveredAt': ?_isoN(b.deliveredAt),
    'approvedAt': ?_isoN(b.approvedAt),
    'checkUntil': ?_isoN(b.checkUntil),
    'autoApproveAt': ?_isoN(b.autoApproveAt),
    'autoApproveNoticeAt': ?_isoN(b.autoApproveNoticeAt),
    'samplesPurged': b.samplesPurged,
    'jobId': ?b.jobId,
    'quoteId': ?b.quoteId,
    if (s != null) ...{
      'isStudio': true,
      'assigneeId': ?s.assigneeId,
      'assigneeKind': ?s.assigneeKind,
      'assigneeAccepted': s.assigneeAccepted,
      'assignStatus': s.assignStatus.name,
      'assignDeadline': _iso(s.assignDeadline),
      'assignOverdue': s.assignOverdue,
      'assignedAt': ?_isoN(s.assignedAt),
      'assignments': [for (final a in s.assignments) _assignmentToJson(a)],
      if (s.changeRequest case final v?) 'changeRequest': _changeRequestToJson(v),
      if (s.studioFault case final f?)
        'studioFault': {'kind': f.kind.code, 'at': _iso(f.at)},
      if (s.returnedAt case final at?)
        'assignmentReturned': {'at': _iso(at), 'reason': ?s.returnReason},
    },
    if (b.backups.isNotEmpty)
      'backups': [
        for (final k in b.backups)
          {
            'photographerId': k.photographerId,
            'serviceId': k.serviceId,
            'price': k.price,
          },
      ],
    if (b.forwardCount > 0) 'forwardCount': b.forwardCount,
    'version': b.version,
    'createdAt': _iso(b.createdAt),
    'updatedAt': _iso(b.updatedAt),
  };
}

ServiceAddon addonFromJson(Object? json) {
  final j = _Json(json);
  return ServiceAddon(
    id: j.str('id'),
    providerId: j.str('providerId'),
    kind: _enumOf(j.str('kind'), AddonKind.fromCode),
    name: j.str('name'),
    description: j.optStr('description'),
    price: j.integer('price'),
    unit: _enumOf(j.str('unit'), AddonUnit.fromCode),
    maxQty: j.integer('maxQty'),
    serviceIds: j.strings('serviceIds'),
    active: j.boolean('active'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
    partnerId: j.optStr('partnerId'),
    partnerName: j.optStr('partnerName'),
    partnerTomatoPct: j.optInt('partnerTomatoPct'),
    partnerReviewCount: j.optInt('partnerReviewCount'),
  );
}

StudioRelation studioRelationFromJson(Object? json) {
  final j = _Json(json);
  return StudioRelation(
    id: j.str('id'),
    studioId: j.str('studioId'),
    memberId: j.str('memberId'),
    status: _enumOf(j.str('status'), RelationStatus.fromCode),
    initiatedBy: switch (j.str('initiatedBy')) {
      'studio' => RelationInitiator.studio,
      'member' => RelationInitiator.member,
      _ => _malformed(),
    },
    createdAt: j.time('createdAt'),
    expiresAt: j.time('expiresAt'),
    joinedAt: j.optTime('joinedAt'),
    studioName: j.str('studioName'),
    studioAvatarUrl: j.optStr('studioAvatarUrl'),
    memberName: j.str('memberName'),
    memberAvatarUrl: j.optStr('memberAvatarUrl'),
  );
}

/// The private Organizer (the owner's own record, with `phoneVerified`);
/// `canSell` is derived by the model, not read.
Organizer organizerFromJson(Object? json) {
  final j = _Json(json);
  return Organizer(
    id: j.str('id'),
    name: j.str('name'),
    bio: j.str('bio'),
    avatarUrl: j.optStr('avatarUrl'),
    status: switch (j.str('status')) {
      'active' => OrganizerStatus.active,
      'suspended' => OrganizerStatus.suspended,
      _ => _malformed(),
    },
    phoneVerified: j.boolean('phoneVerified'),
    businessVerified: j.boolean('businessVerified'),
    payoutAccountOk: j.boolean('payoutAccountOk'),
    managedSpotIds: j.strings('managedSpotIds'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

// ── booking cluster, part 2 (#54 Task 19): the private contact, the timeline,
// milestones, price rules, availability, passes and scans, and the request
// bodies of the HTTP repositories.

/// The customer's contact of a booking (`getBookingContact`). The API never
/// sends a redacted one (it answers `not_found`/`contact_locked`).
BookingContactSnapshot bookingContactFromJson(Object? json) {
  final j = _Json(json);
  return BookingContactSnapshot(
    name: j.str('name'),
    phone: j.str('phone'),
    allowZalo: j.boolean('allowZalo'),
    allowWhatsApp: j.boolean('allowWhatsApp'),
  );
}

/// One entry of a booking's timeline; the booking id is the one asked for.
BookingEventRecord bookingEventFromJson(Object? json, String bookingId) {
  final j = _Json(json);
  return BookingEventRecord(
    id: j.str('id'),
    bookingId: bookingId,
    status: _statusOf(j.str('status')),
    at: j.time('at'),
    actorId: j.optStr('actorId'),
  );
}

/// The `{items}` of `listBookingMilestones` as the read model: null before the
/// payment (no rows), otherwise both the shoot and the delivery milestone. A
/// milestone `status` is an open string.
BookingMilestones? bookingMilestonesFromJson(Object? json) {
  final items = _Json(json).list('items');
  if (items.isEmpty) return null;
  ({int amount, String status})? shoot;
  ({int amount, String status})? delivery;
  for (final item in items) {
    final m = _Json(item);
    final line = (amount: m.integer('amount'), status: m.str('status'));
    switch (m.str('kind')) {
      case 'shoot':
        shoot = line;
      case 'delivery':
        delivery = line;
      default:
        _malformed();
    }
  }
  if (shoot == null || delivery == null) _malformed();
  return BookingMilestones(
    shootAmount: shoot.amount,
    deliveryAmount: delivery.amount,
    shootStatus: shoot.status,
    deliveryStatus: delivery.status,
  );
}

/// A price rule (`PriceRule` schema); a rule the model cannot hold (unknown
/// repeat, a weekly rule without weekdays, a bad range) is malformed.
PriceRule priceRuleFromJson(Object? json) {
  final m = _map(json);
  final id = m['id'];
  if (id is! String) _malformed();
  return PriceRule.tryParse(id, m) ?? _malformed();
}

/// One non-free day (`AvailabilityDayItem`). Like the Firestore reader, a
/// state the app does not know blocks the day (counted as booked, the server
/// state kept in `rawState`): never shown free.
AvailabilityDay availabilityDayFromJson(Object? json) {
  final j = _Json(json);
  return availabilityDayFromFirestore(j.str('day'), {
        'state': j.str('state'),
        'bookingId': j.optStr('bookingId'),
        'scheduleId': j.optStr('scheduleId'),
        if (j.m['scheduleIds'] != null) 'scheduleIds': j.strings('scheduleIds'),
      }) ??
      _malformed();
}

/// The code of a `PassView`, as the app keeps it: the API shows it as
/// `VE-XXXX-XXXX`, the repositories hand out the 8 characters (`passDisplay`
/// formats them again under the QR). A code of another shape stays as sent.
String passCodeFromJson(Object? json) {
  final code = _Json(json).str('code');
  if (code.isEmpty) _malformed();
  return normalizePassCode(code) ?? code;
}

/// The `scanPass` answer, strictly (the lenient `scanResultFrom` stays for the
/// Firestore callable).
ScanResult scanResultFromJson(Object? json) {
  final j = _Json(json);
  for (final k in const ['booking', 'waived', 'todayCount']) {
    if (!j.m.containsKey(k)) _malformed();
  }
  final booking = j.optObj('booking');
  final waived = j.optObj('waived');
  return ScanResult(
    booking: booking == null
        ? null
        : ScanBooking(
            id: booking.str('id'),
            customerName: booking.str('customerName'),
          ),
    registrations: [
      for (final r in j.list('registrations'))
        () {
          final x = _Json(r);
          return ScanRegistration(
            id: x.str('id'),
            eventTitle: x.str('eventTitle'),
            quantity: x.integer('quantity'),
            kind: switch (x.str('kind')) {
              'entry' => ScanKind.entry,
              'event' => ScanKind.event,
              'venue_gate' => ScanKind.venueGate,
              _ => _malformed(),
            },
          );
        }(),
    ],
    waivedCount: waived?.integer('count') ?? 0,
    todayCount: j.optInt('todayCount'),
  );
}

/// The `CreateBookingRequest` of `createBooking`.
Map<String, Object?> createBookingBody({
  required String photographerId,
  required String serviceId,
  required String day,
  required String start,
  required BookingPlace place,
  String? note,
  int? expectedPrice,
  List<AddonPick> addons = const [],
  BookingPlace? pickup,
  int? expectedTotal,
  String? spotScheduleId,
  String? slotOfferId,
  BookingEntryRequest? entry,
  List<({String photographerId, String serviceId})> backups = const [],
}) => {
  'photographerId': photographerId,
  'serviceId': serviceId,
  'day': day,
  'start': start,
  'place': _placeToJson(place),
  'note': ?note,
  'expectedPrice': ?expectedPrice,
  if (addons.isNotEmpty) 'addons': [for (final a in addons) a.toPayload()],
  if (pickup != null) 'pickup': _placeToJson(pickup),
  'expectedTotal': ?expectedTotal,
  'spotScheduleId': ?spotScheduleId,
  'slotOfferId': ?slotOfferId,
  'entry': ?entry?.toCallable(),
  if (backups.isNotEmpty)
    'backups': [
      for (final b in backups)
        {'photographerId': b.photographerId, 'serviceId': b.serviceId},
    ],
};

/// The `TransitionBookingRequest`; `keepTickets` only when set.
Map<String, Object?> transitionBookingBody(
  String action, {
  String? reason,
  bool keepTickets = false,
}) => {
  'action': action,
  'reason': ?reason,
  if (keepTickets) 'keepTickets': true,
};

/// The `AssignBookingRequest` (the booking id is in the path).
Map<String, Object?> assignBookingBody(
  String assigneeId, {
  bool collaborator = false,
  int? agreedFee,
}) => {
  'assigneeId': assigneeId,
  if (collaborator) ...{'assigneeKind': 'collaborator', 'agreedFee': ?agreedFee},
};

/// The `PriceRuleExceptionRequest` (Task 12 ruling: `{mode, price?}`).
Map<String, Object?> priceExceptionBody(PriceException value) => switch (value) {
  CustomDayPrice(:final price) => {'mode': 'price', 'price': price},
  SkipDay() => {'mode': 'skip'},
  ClearDayException() => {'mode': 'clear'},
};

// ── studio, collab, recruit, organizer and spot schedules (#54 Task 20).
// Required fields are strict; fields the schema marks optional or nullable
// may be absent. Lists go through `listReported` in the repositories.

int? _pct(Object? v) {
  if (v == null) return null;
  if (v is num && v.isFinite) return v.round();
  return _malformed();
}

T _oneOf<T extends Enum>(String code, List<T> values) {
  for (final v in values) {
    if (v.name == code) return v;
  }
  return _malformed();
}

InviteCandidate inviteCandidateFromJson(Object? json) {
  final j = _Json(json);
  return InviteCandidate(
    uid: j.str('uid'),
    name: j.str('name'),
    avatarUrl: j.optStr('avatarUrl'),
    verified: j.boolean('verified'),
    tomatoPct: _pct(j.m['tomatoPct']),
    areaLabel: j.optStr('areaLabel'),
    state: _enumOf(j.str('state'), InviteState.fromCode),
    studioName: j.optStr('studioName'),
    availableFrom: j.optTime('availableFrom'),
  );
}

AssignmentOption assignmentOptionFromJson(Object? json) {
  final j = _Json(json);
  return AssignmentOption(
    uid: j.str('uid'),
    name: j.str('name'),
    avatarUrl: j.optStr('avatarUrl'),
    tomatoPct: _pct(j.m['tomatoPct']),
    reviewCount: j.integer('reviewCount'),
    state: _oneOf(j.str('state'), AssignState.values),
    busyStart: j.optStr('busyStart'),
    busyEnd: j.optStr('busyEnd'),
  );
}

/// The quota of one side: the answer carries both.
StudioQuota studioQuotaFromJson(Object? json, {required bool studio}) {
  final j = _Json(json);
  j.str('dayKey');
  return StudioQuota(
    left: j.integer(studio ? 'studioActionsLeft' : 'memberActionsLeft'),
    max: studio ? kStudioDailyActions : kMemberDailyActions,
  );
}

Collaboration collaborationFromJson(Object? json) {
  final j = _Json(json);
  final studio = j.obj('studio');
  final collaborator = j.obj('collaborator');
  j.time('createdAt'); // required by the schema, not kept by the model
  return Collaboration(
    id: j.str('id'),
    studioId: j.str('studioId'),
    collaboratorId: j.str('collaboratorId'),
    studioName: studio.str('name'),
    studioAvatarUrl: studio.optStr('avatarUrl'),
    collaboratorName: collaborator.str('name'),
    collaboratorAvatarUrl: collaborator.optStr('avatarUrl'),
    status: _enumOf(j.str('status'), CollabStatus.fromCode),
    defaultFee: j.optInt('defaultFee'),
    activeAt: j.optTime('activeAt'),
    expiresAt: j.time('expiresAt'),
    endedAt: j.optTime('endedAt'),
  );
}

/// The job as one side sees it. The API sends no `updatedAt`: the instant of
/// the latest step (offer, answer, close, pay report, receipt, dispute) stands
/// in for it, which orders "last changed first" the same way.
CollabJob collabJobFromJson(Object? json) {
  final j = _Json(json);
  final shoot = j.obj('shoot');
  final pay = j.obj('pay');
  final bookingId = j.str('bookingId');
  final collaboratorId = j.str('collaboratorId');
  final offerAt = j.time('offerAt');
  final acceptedAt = j.optTime('acceptedAt');
  final declinedAt = j.optTime('declinedAt');
  final closedAt = j.optTime('closedAt');
  final reportedAt = pay.optTime('reportedAt');
  final receivedAt = pay.optTime('receivedAt');
  final disputedAt = pay.optTime('disputedAt');
  final method = pay.optStr('method');
  var updatedAt = offerAt;
  for (final t in [acceptedAt, declinedAt, closedAt, reportedAt, receivedAt, disputedAt]) {
    if (t != null && t.isAfter(updatedAt)) updatedAt = t;
  }
  final payCode = j.str('payStatus');
  return CollabJob(
    id: '${bookingId}_$collaboratorId',
    bookingId: bookingId,
    studioId: j.str('studioId'),
    collaboratorId: collaboratorId,
    studioName: j.str('studioName'),
    collaboratorName: j.str('collaboratorName'),
    day: shoot.str('day'),
    start: shoot.str('start'),
    end: shoot.str('end'),
    serviceName: shoot.str('serviceName'),
    placeName: shoot.str('placeName'),
    agreedFee: j.integer('agreedFee'),
    offerStatus: _enumOf(j.str('offerStatus'), OfferStatus.fromCode),
    offerExpiresAt: j.time('offerExpiresAt'),
    acceptedAt: acceptedAt,
    payStatus: PayStatus.values.firstWhere(
      (s) => s.code == payCode,
      orElse: () => _malformed(),
    ),
    payDueAt: pay.optTime('dueAt'),
    paidOn: pay.optStr('paidOn'),
    payMethod: method == null
        ? null
        : _enumOf(method, CollabPayMethod.fromCode),
    reportedAt: reportedAt,
    updatedAt: updatedAt,
  );
}

FeeHint _feeHintFromJson(_Json j) => switch (j.str('type')) {
  'per_shoot' => PerShootFee(j.integer('amount')),
  'negotiable' => const NegotiableFee(),
  _ => _malformed(),
};

RecruitPost recruitPostFromJson(Object? json) {
  final j = _Json(json);
  final studio = j.obj('studio');
  final specialties = j.strings('specialties');
  final areas = j.strings('areas');
  final frequency = j.str('frequency');
  return RecruitPost(
    id: j.str('id'),
    studioId: j.str('studioId'),
    studioName: studio.str('name'),
    studioAvatarUrl: studio.optStr('avatarUrl'),
    studioBusinessVerified: studio.boolean('businessVerified'),
    kind: _enumOf(j.str('kind'), RecruitKind.fromCode),
    title: j.str('title'),
    specialties: specialties,
    areas: areas,
    frequency: RecruitFrequency.values.firstWhere(
      (f) => f.code == frequency,
      orElse: () => _malformed(),
    ),
    fee: _feeHintFromJson(j.obj('feeHint')),
    requirements: j.optStr('requirements') ?? '',
    status: _enumOf(j.str('status'), RecruitPostStatus.fromCode),
    renewed: j.boolean('renewed'),
    applicationCount: j.integer('applicationCount'),
    matchKeys: [
      for (final a in areas)
        for (final s in specialties) 'a=$a|s=$s',
    ],
    createdAt: j.time('createdAt'),
    expiresAt: j.time('expiresAt'),
  );
}

RecruitApplication recruitApplicationFromJson(Object? json) {
  final j = _Json(json);
  final applicant = j.obj('applicant');
  return RecruitApplication(
    id: j.str('id'),
    postId: j.str('postId'),
    studioId: j.str('studioId'),
    applicantId: j.str('applicantId'),
    kind: _enumOf(j.str('kind'), RecruitKind.fromCode),
    postTitle: j.str('postTitle'),
    applicantName: applicant.str('name'),
    applicantAvatarUrl: applicant.optStr('avatarUrl'),
    status: _enumOf(j.str('status'), ApplicationStatus.fromCode),
    message: j.str('message'),
    samplePostIds: j.strings('samplePostIds'),
    createdAt: j.time('createdAt'),
    expiresAt: j.time('expiresAt'),
    respondedAt: j.optTime('respondedAt'),
  );
}

/// The API sends the actions left today; the model counts the actions done on
/// a Vietnam day, so the day of [now] and `max - left` stand for them (a later
/// day then reads as a full allowance again).
RecruitCounters recruitCountersFromJson(Object? json, DateTime now) {
  final j = _Json(json);
  final day = vnDateKey(now);
  RecruitDaily done(String key, int max) {
    final left = j.integer(key);
    return RecruitDaily(day: day, count: (max - left).clamp(0, max));
  }

  return RecruitCounters(
    openPostCount: j.integer('openPostCount'),
    postActions: done('postActionsLeft', kRecruitPostDailyActions),
    activeCollabCount: j.integer('activeCollabCount'),
    pendingInviteCount: j.integer('pendingInviteCount'),
    collabActions: done('collabActionsLeft', kRecruitCollabDailyActions),
    openApplicationCount: j.integer('openApplicationCount'),
    applyActions: done('applyActionsLeft', kRecruitApplyDaily),
    recruitBlockedUntil: j.optTime('recruitBlockedUntil'),
  );
}

/// `recruitMatchKeys` has no counterpart on the API (the server ranks with its
/// own copy): it stays empty, so the viewer's posts are not re-ranked by match.
ProviderFacts providerFactsFromJson(Object? json) {
  final j = _Json(json);
  final type = j.str('providerType');
  return ProviderFacts(
    role: j.optStr('role'),
    providerType: ProviderType.values.firstWhere(
      (t) => t.code == type,
      orElse: () => _malformed(),
    ),
    acceptingOrders: j.boolean('acceptsOrders'),
    businessVerified: j.boolean('businessVerified'),
    recruitMatchKeys: const [],
    studioId: j.optStr('studioId'),
  );
}

final _noInstant = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

/// The public organizer (`getOrganizer`): no status, phone or payout flags
/// and no dates, so it reads as an active one created at the epoch.
Organizer organizerPublicFromJson(Object? json) {
  final j = _Json(json);
  return Organizer(
    id: j.str('id'),
    name: j.str('name'),
    bio: j.str('bio'),
    avatarUrl: j.optStr('avatarUrl'),
    status: OrganizerStatus.active,
    businessVerified: j.boolean('businessVerified'),
    managedSpotIds: j.strings('managedSpotIds'),
    createdAt: _noInstant,
    updatedAt: _noInstant,
  );
}

/// [today] is the Vietnam day the answer was read: `scansToday` counts on it.
GateStaff gateStaffFromJson(Object? json, String organizerId, String today) {
  final j = _Json(json);
  final scans = j.optInt('scansToday');
  return GateStaff(
    organizerId: organizerId,
    staffUid: j.str('staffUid'),
    status: _oneOf(j.str('status'), GateStaffStatus.values),
    invitedAt: j.time('invitedAt'),
    respondedAt: j.optTime('respondedAt'),
    scansDay: scans == null ? null : today,
    scansCount: scans ?? 0,
  );
}

/// One open invite of the caller (`listMyGateInvites`).
GateStaff gateInviteFromJson(Object? json, String staffUid) {
  final j = _Json(json);
  j.str('organizerName');
  return GateStaff(
    organizerId: j.str('organizerId'),
    staffUid: staffUid,
    status: GateStaffStatus.invited,
    invitedAt: j.time('invitedAt'),
  );
}

/// `proofFileIds` stand in the model's `proofPaths` (ids, not storage paths).
SpotClaim spotClaimFromJson(Object? json) {
  final j = _Json(json);
  final proposal = j.optObj('proposal');
  return SpotClaim(
    id: j.str('id'),
    spotId: j.optStr('spotId'),
    proposal: proposal == null
        ? null
        : SpotProposal(name: proposal.str('name'), address: proposal.str('address')),
    organizerId: j.str('organizerId'),
    status: _oneOf(j.str('status'), SpotClaimStatus.values),
    proofPaths: j.strings('proofFileIds'),
    note: j.str('note'),
    reason: j.optStr('reason'),
    createdAt: j.time('createdAt'),
    reviewedAt: j.optTime('reviewedAt'),
  );
}

Resident residentFromJson(Object? json) {
  final j = _Json(json);
  return Resident(
    providerId: j.str('providerId'),
    waivesProvider: j.boolean('waivesProvider'),
    waivesGuests: j.boolean('waivesGuests'),
    maxGuests: j.optInt('maxGuests'),
    validUntil: j.optStr('validUntil'),
    addedAt: j.time('addedAt'),
  );
}

EntryDay entryDayFromJson(Object? json) {
  final j = _Json(json);
  return EntryDay(
    eventId: j.str('eventId'),
    day: j.str('day'),
    sold: j.integer('sold'),
    held: j.integer('held'),
    checkedIn: j.optInt('checkedIn') ?? 0,
    closed: j.boolean('closed'),
  );
}

/// The entry event on sale at [spotId] (`getSpotEntryEvent`). The API sends no
/// host, `hidden` flag or refund cutoff: the host stays empty and the cutoff is
/// the 48 hours of the domain default. Its sale range must be present.
EntryEvent spotEntryEventFromJson(Object? json, String spotId) {
  final j = _Json(json);
  final startAt = j.optTime('startAt') ?? _malformed();
  final endAt = j.optTime('endAt') ?? _malformed();
  final hours = j.optObj('openHours');
  return EntryEvent(
    id: j.str('eventId'),
    title: j.str('title'),
    spotId: spotId,
    organizerId: '',
    status: EventStatus.fromCode(j.str('status')),
    // `entryRangeDays`: start 00:00 VN of the first day, end 00:00 VN of the
    // day after the last one.
    startDay: vnDateKey(startAt),
    endDay: vnDateKey(endAt.subtract(const Duration(milliseconds: 1))),
    closedWeekdays: [
      for (final d in j.list('closedWeekdays')) _int(d) ?? _malformed(),
    ],
    closedDays: j.strings('closedDays'),
    openHours: hours == null
        ? const OpenHours(start: '00:00', end: '23:59')
        : OpenHours(start: hours.str('start'), end: hours.str('end')),
    ticketTypes: [
      for (final t in j.list('ticketTypes'))
        (() {
          final tj = _Json(t);
          return EntryTicketType(
            id: tj.str('id'),
            name: tj.str('name'),
            price: tj.integer('price'),
          );
        })(),
    ],
    dailyCapacity: j.optInt('dailyCapacity'),
  );
}

SpotSchedule spotScheduleFromJson(Object? json) {
  final j = _Json(json);
  final w = j.obj('window');
  return SpotSchedule(
    id: j.str('id'),
    providerId: j.str('providerId'),
    spotId: j.str('spotId'),
    assigneeId: j.optStr('assigneeId'),
    days: j.strings('days'),
    window: SpotWindow(start: w.str('start'), end: w.str('end')),
    serviceIds: j.strings('serviceIds'),
    priceFrom: j.optInt('priceFrom'),
    open: switch (j.str('status')) {
      'open' => true,
      'cancelled' => false,
      _ => _malformed(),
    },
    fixedSpot: j.boolean('fixedSpot'),
  );
}

SlotOffer slotOfferFromJson(Object? json) {
  final j = _Json(json);
  return SlotOffer(
    id: j.str('id'),
    providerId: j.str('providerId'),
    scheduleId: j.str('scheduleId'),
    spotId: j.str('spotId'),
    name: j.str('name'),
    price: j.integer('price'),
    slotMinutes: j.integer('slotMinutes'),
    gapMinutes: j.integer('gapMinutes'),
    photoCount: j.integer('photoCount'),
    editedCount: j.integer('editedCount'),
    deliveryDays: j.integer('deliveryDays'),
    open: switch (j.str('status')) {
      'open' => true,
      'closed' => false,
      _ => _malformed(),
    },
  );
}

SpotDay spotDayFromJson(Object? json) {
  final j = _Json(json);
  return SpotDay(
    scheduleId: j.str('scheduleId'),
    day: j.str('day'),
    taken: [
      for (final t in j.list('taken'))
        (() {
          final tj = _Json(t);
          return SpotInterval(
            start: tj.str('start'),
            end: tj.str('end'),
            offerId: tj.optStr('offerId'),
          );
        })(),
    ],
  );
}

// Request bodies of Task 20.

/// `RecruitPostRequest`, or with [update] the `UpdateRecruitPostRequest`
/// (`kind` is fixed after creation and not sent).
Map<String, Object?> recruitPostBody(RecruitDraft d, {bool update = false}) => {
  if (!update) 'kind': d.kind.code,
  'title': d.title,
  'specialties': d.specialties,
  'areas': d.areas,
  'frequency': d.frequency.code,
  'feeHint': switch (d.fee) {
    PerShootFee(:final amount) => {'type': 'per_shoot', 'amount': amount},
    NegotiableFee() => {'type': 'negotiable'},
  },
  'requirements': d.requirements,
};

/// `ClaimSpotRequest`: a spot id, or a proposal for a place that is not one.
Map<String, Object?> claimSpotBody({
  String? spotId,
  SpotProposal? proposal,
  required List<String> fileIds,
  String? note,
}) => {
  'spotId': ?spotId,
  if (spotId == null && proposal != null) 'proposal': proposal.toCallable(),
  'proofFileIds': fileIds,
  'note': ?note,
};

Map<String, Object?> becomeOrganizerBody(
  String name,
  String bio,
  String? avatarFileId,
) => {'name': name, 'bio': bio, 'avatarFileId': ?avatarFileId};

/// `UpdateManagedSpotRequest`: only the given fields. The API has no cover.
Map<String, Object?> managedSpotBody({
  String? description,
  List<String>? tips,
  OpenHours? openHours,
  SpotAccess? access,
  bool clearAccess = false,
}) => {
  'description': ?description,
  'tips': ?tips,
  'openHours': ?openHours?.toCallable(),
  if (access != null)
    'access': access.toCallable()
  else if (clearAccess)
    'access': null,
};

/// `SaveResidentRequest` (the spot and provider ids are in the path).
Map<String, Object?> residentBody(Resident r) => {
  'waivesProvider': r.waivesProvider,
  'waivesGuests': r.waivesGuests,
  'maxGuests': r.maxGuests,
  'validUntil': ?r.validUntil,
};

// ── delivery cluster (#55): schemas DeliveryRound, DeliveryLink, StagedSample,
// ReviewView, DisputeView, SupportThreadView and SupportMessageView of
// booking-be api/schemas/delivery.yaml. Required fields are strict (a missing or
// mistyped one is `malformed`); open strings read leniently (unknown → fallback).

Map<String, Object?> submitDeliveryBody({
  required List<String> sampleIds,
  required String link,
  required int photoCount,
  String? note,
}) => {
  'sampleIds': sampleIds,
  'link': link,
  'photoCount': photoCount,
  'note': ?note,
};

Map<String, Object?> requestRevisionBody({
  String? note,
  List<DeliveryPhotoNote> photoNotes = const [],
  bool extra = false,
}) => {
  'note': ?note,
  'photoNotes': [
    for (final p in photoNotes) {'sampleIndex': p.sampleIndex, 'note': p.note},
  ],
  'extra': extra,
};

/// Omits `studio` when absent (the server takes no `null` there).
Map<String, Object?> submitReviewBody({
  required Verdict verdict,
  required int hits,
  required List<ReviewReason> reasons,
  required String text,
  List<ReviewPhoto> photos = const [],
  StudioReviewDraft? studio,
}) => {
  'verdict': verdict.code,
  'hits': hits,
  'reasons': [for (final r in reasons) r.code],
  'text': text,
  'photos': [
    for (final p in photos)
      {
        'fileId': p.storagePath,
        'w': ?p.width,
        'h': ?p.height,
        'blurHash': ?p.blurHash,
      },
  ],
  'studio': ?studio?.toMap(),
};

Map<String, Object?> openDisputeBody(DisputeDraft d) => {
  'disputeId': d.disputeId,
  'subjectType': d.subjectType.code,
  'subjectId': d.subjectId,
  'eventId': ?d.eventId,
  'reason': d.reason.code,
  'description': d.description,
  'evidenceFileIds': d.evidencePaths,
};

Map<String, Object?> sendSupportBody({
  String? threadId,
  required String text,
  required String clientId,
}) => {'threadId': ?threadId, 'clientId': clientId, 'text': text};

DeliverySampleRef deliverySampleFromJson(Object? json) {
  final j = _Json(json);
  // The image is read from the server-resolved url (F22): `path` and `thumbPath`
  // hold urls in API mode, storage paths in Firestore mode.
  return DeliverySampleRef(
    fileId: j.str('fileId'),
    path: j.str('url'),
    thumbPath: j.optStr('thumbUrl') ?? '',
    width: j.integer('width'),
    height: j.integer('height'),
  );
}

DeliveryPhotoNote deliveryPhotoNoteFromJson(Object? json) {
  final j = _Json(json);
  return DeliveryPhotoNote(
    sampleIndex: j.integer('sampleIndex'),
    note: j.str('note'),
  );
}

DeliveryDecision deliveryDecisionFromJson(Object? json) {
  final j = _Json(json);
  return DeliveryDecision(
    kind: j.str('kind'),
    note: j.optStr('note'),
    photoNotes: [
      for (final n in j.list('photoNotes')) deliveryPhotoNoteFromJson(n),
    ],
    at: j.time('at'),
    auto: j.boolean('auto'),
    extra: j.boolean('extra'),
  );
}

DeliveryRound deliveryRoundFromJson(Object? json) {
  final j = _Json(json);
  return DeliveryRound(
    bookingId: j.str('bookingId'),
    round: j.integer('round'),
    samples: [for (final s in j.list('samples')) deliverySampleFromJson(s)],
    photoCount: j.integer('photoCount'),
    linkHost: j.str('linkHost'),
    note: j.optStr('note'),
    submittedAt: j.time('submittedAt'),
    submittedBy: j.str('submittedBy'),
    decision: j.m['decision'] == null
        ? null
        : deliveryDecisionFromJson(j.m['decision']),
  );
}

DeliveryLink deliveryLinkFromJson(Object? json) {
  final j = _Json(json);
  return DeliveryLink(
    link: j.str('link'),
    round: j.integer('round'),
    unlockedAt: j.optTime('unlockedAt'),
  );
}

StagedSample stagedSampleFromJson(Object? json) {
  final j = _Json(json);
  return StagedSample(
    fileId: j.str('fileId'),
    status: switch (j.str('status')) {
      'processing' => SampleStatus.processing,
      'ready' => SampleStatus.ready,
      'failed' => SampleStatus.failed,
      _ => _malformed(),
    },
    thumbPath: j.optStr('thumbUrl'),
    failure: j.optStr('failure'),
  );
}

Review reviewFromJson(Object? json) {
  final j = _Json(json);
  final verdict = _enumOf(j.str('verdict'), Verdict.fromCode);
  final studio = switch (j.str('subjectType')) {
    'studio' => true,
    'photographer' => false,
    _ => _malformed(),
  };
  final subjectId = j.str('subjectId');
  final hits = j.integer('hits');
  // Reasons only on a brick, known codes once each; open strings.
  final reasons = <ReviewReason>[];
  final studioReasons = <StudioReviewReason>[];
  if (verdict == Verdict.brick) {
    for (final c in j.strings('reasons')) {
      if (studio) {
        final r = StudioReviewReason.fromCode(c);
        if (r != null && !studioReasons.contains(r)) studioReasons.add(r);
      } else {
        final r = ReviewReason.fromCode(c);
        if (r != null && !reasons.contains(r)) reasons.add(r);
      }
    }
  } else {
    j.strings('reasons');
  }
  String? name(String k) {
    final v = j.optStr(k);
    return v == null || v.isEmpty ? null : v;
  }

  return Review(
    bookingId: j.str('bookingId'),
    subjectType: studio ? 'studio' : 'photographer',
    subjectId: subjectId,
    customerId: j.str('customerId'),
    // The view names the subject only; a studio review has no photographer.
    photographerId: studio ? '' : subjectId,
    serviceId: '',
    serviceName: j.optStr('serviceName'),
    bookingDay: j.str('bookingDay'),
    verdict: verdict,
    hits: hits >= 1 && hits <= kReviewHitsMax ? hits : 1,
    reasons: reasons,
    studioReasons: studioReasons,
    text: j.str('text'),
    // The post that shares the review photos (profile tiles, "Xem bài chia sẻ").
    photoPostId: name('photoPostId'),
    createdAt: j.time('createdAt'),
    viaStudioId: name('viaStudioId'),
    viaStudioName: name('viaStudioName'),
    assigneeId: name('assigneeId'),
    assigneeName: name('assigneeName'),
  );
}

/// A page of reviews; a row that cannot be read is left out and reported.
ReviewPage reviewPageFromJson(Object? json) {
  final j = _Json(json);
  final next = j.optStr('next');
  return ReviewPage(
    items: listReported(j.list('items'), reviewFromJson, list: 'reviews'),
    next: next,
    hasMore: next != null,
  );
}

Dispute disputeFromJson(Object? json) {
  final j = _Json(json);
  final snap = j.obj('snapshot');
  final evidenceIds = <String>[];
  final evidenceUrls = <String, String?>{};
  for (final e in j.list('evidence')) {
    final f = _Json(e);
    final id = f.str('fileId');
    evidenceIds.add(id);
    evidenceUrls[id] = f.optStr('url');
  }
  final outcome = j.optObj('outcome');
  return Dispute(
    id: j.str('id'),
    subjectType: DisputeSubjectType.fromCode(j.str('subjectType')),
    subjectId: j.str('subjectId'),
    eventId: j.optStr('eventId'),
    customerId: j.str('customerId'),
    providerId: j.str('providerId'),
    reason: DisputeReason.fromCode(j.str('reason')),
    description: j.str('description'),
    evidencePaths: evidenceIds,
    evidenceUrls: evidenceUrls,
    title: snap.str('title'),
    subtitle: snap.str('subtitle'),
    providerName: snap.optStr('providerName'),
    thumbUrl: snap.optStr('thumbUrl'),
    amountHeld: j.integer('amountHeld'),
    status: DisputeStatus.fromCode(j.str('status')),
    outcome: outcome == null
        ? null
        : DisputeOutcome(
            kind: DisputeOutcomeKind.fromCode(outcome.str('kind')),
            refundPercent: outcome.integer('refundPercent'),
            refundAmount: outcome.integer('refundAmount'),
            releaseAmount: outcome.integer('releaseAmount'),
            note: outcome.str('note'),
            decidedAt: outcome.time('decidedAt'),
          ),
    threadId: j.str('threadId'),
    createdAt: j.time('createdAt'),
    resolvedAt: j.optTime('resolvedAt'),
  );
}

SupportSenderRole? _supportRoleOf(String? code) => switch (code) {
  null => null,
  'customer' => SupportSenderRole.customer,
  'provider' => SupportSenderRole.provider,
  'staff' => SupportSenderRole.staff,
  'system' => SupportSenderRole.system,
  _ => SupportSenderRole.user,
};

SupportThread supportThreadFromJson(Object? json) {
  final j = _Json(json);
  return SupportThread(
    id: j.str('id'),
    kind: j.str('kind') == 'dispute'
        ? SupportThreadKind.dispute
        : SupportThreadKind.help,
    disputeId: j.optStr('disputeId'),
    participants: const [],
    status: j.str('status'),
    awaitingStaff: false,
    lastMessageAt: j.optTime('lastMessageAt'),
    lastMessagePreview: j.optStr('lastMessagePreview'),
    lastSenderRole: _supportRoleOf(j.optStr('lastSenderRole')),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

SupportMessage supportMessageFromJson(Object? json) {
  final j = _Json(json);
  return SupportMessage(
    id: j.str('id'),
    threadId: j.str('threadId'),
    senderId: j.optStr('senderId'),
    senderRole: _supportRoleOf(j.str('senderRole'))!,
    senderName: j.str('senderName'),
    body: j.str('body'),
    createdAt: j.time('createdAt'),
  );
}

// ── partner (#61) ──

Map<String, Object?> becomePartnerBody({
  required PartnerKind kind,
  String? headline,
}) => {
  'kind': kind.name,
  'headline': ?headline,
};

Map<String, Object?> invitePartnerBody(String partnerId) => {
  'partnerId': partnerId,
};

Map<String, Object?> respondPartnerInviteBody({required bool accept}) => {
  'accept': accept,
};

Map<String, Object?> addPartnerLineBody({
  required String addonId,
  required int qty,
  required String method,
}) => {
  'addonId': addonId,
  'qty': qty,
  'method': method,
};

PartnerProfile partnerProfileFromJson(Object? json) {
  final j = _Json(json);
  return PartnerProfile(
    userId: j.str('userId'),
    kind: _enumOf(j.str('kind'), PartnerKind.fromCode),
    headline: j.optStr('headline'),
    verified: j.boolean('verified'),
    suspended: j.boolean('suspended'),
    suspendedReason: j.optStr('suspendedReason'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

PartnerProfile becomePartnerResponseFromJson(Object? json) {
  final j = _Json(json);
  if (j.str('providerType') != 'partner') _malformed();
  return partnerProfileFromJson(j.obj('profile').m);
}

PartnerLink partnerLinkFromJson(Object? json) {
  final j = _Json(json);
  final kindRaw = j.optStr('partnerKind');
  return PartnerLink(
    id: j.str('id'),
    photographerId: j.str('photographerId'),
    partnerId: j.str('partnerId'),
    photographerName: j.optStr('photographerName'),
    photographerAvatarUrl: j.optStr('photographerAvatarUrl'),
    partnerName: j.optStr('partnerName'),
    partnerAvatarUrl: j.optStr('partnerAvatarUrl'),
    partnerKind: kindRaw == null ? null : _enumOf(kindRaw, PartnerKind.fromCode),
    status: _enumOf(j.str('status'), PartnerLinkStatus.fromCode),
    invitedAt: j.time('invitedAt'),
    respondedAt: j.optTime('respondedAt'),
    endedAt: j.optTime('endedAt'),
    endedBy: j.optStr('endedBy'),
    updatedAt: j.time('updatedAt'),
  );
}

PhotographerPartnerSummary photographerPartnerSummaryFromJson(Object? json) {
  final j = _Json(json);
  return PhotographerPartnerSummary(
    partnerId: j.str('partnerId'),
    name: j.str('name'),
    avatarUrl: j.optStr('avatarUrl'),
    kind: _enumOf(j.str('kind'), PartnerKind.fromCode),
    headline: j.optStr('headline'),
    verified: j.boolean('verified'),
    tomatoPct: j.integer('tomatoPct'),
    reviewCount: j.integer('reviewCount'),
  );
}

PartnerEarningItem _partnerEarningItemFromJson(Object? json) {
  final j = _Json(json);
  final status = j.str('status');
  if (status != 'active' && status != 'cancelled') _malformed();
  return PartnerEarningItem(
    bookingId: j.str('bookingId'),
    day: j.str('day'),
    amountVnd: j.integer('amountVnd'),
    grossVnd: j.integer('grossVnd'),
    refundedVnd: j.integer('refundedVnd'),
    releasedVnd: j.integer('releasedVnd'),
    status: status,
  );
}

PartnerEarningsSummary partnerEarningsSummaryFromJson(Object? json) {
  final j = _Json(json);
  return PartnerEarningsSummary(
    heldVnd: j.integer('heldVnd'),
    releasedVnd: j.integer('releasedVnd'),
    refundedVnd: j.integer('refundedVnd'),
    items: [
      for (final item in j.list('items')) _partnerEarningItemFromJson(item),
    ],
  );
}

CancelPartnerLineResult cancelPartnerLineResultFromJson(Object? json) {
  final j = _Json(json);
  return CancelPartnerLineResult(
    refundAmount: j.integer('refundAmount'),
    shares: [
      for (final sh in j.list('shares')) partyShareFromJson(sh),
    ],
  );
}

AddPartnerLineResult addPartnerLineResultFromJson(Object? json) {
  final j = _Json(json);
  return AddPartnerLineResult(
    paymentId: j.str('paymentId'),
    amount: j.integer('amount'),
    checkout: checkoutFromJson(j.obj('checkout').m),
  );
}
