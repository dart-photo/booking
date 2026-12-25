// lib/data/booking/booking_topics.dart

/// The realtime topics of the booking cluster, copied once from booking-be
/// `src/modules/booking/pg/emit.ts` (`TOPICS`): a booking write emits to the
/// parties of the booking, a price or availability write to everyone. Names
/// use `_`, never `-` (the topic grammar). Only the topics the app's
/// repositories watch are listed.
abstract final class BookingTopics {
  static String booking(String id) => 'booking:$id';
  static String bookings(String uid) => 'user:$uid:bookings';
  static String assigned(String uid) => 'user:$uid:assigned';
  static String addons(String uid) => 'user:$uid:addons';
  static String priceRules(String providerId) => 'price_rules:$providerId';
  static String availability(String uid) => 'availability:$uid';
  static String eventRegistration(String regId) => 'event_registration:$regId';
  static String entryDay(String eventId, String day) =>
      'entry_day:${eventId}_$day';

  // studio, collab, recruit (Task 20)
  static String collaborations(String uid) => 'user:$uid:collaborations';
  static String collabJobs(String uid) => 'user:$uid:collab_jobs';
  static String studioRelations(String uid) => 'user:$uid:studio_relations';
  static String studioQuota(String uid) => 'user:$uid:studio_quota';
  static String recruitPosts(String studioId) => 'user:$studioId:recruit_posts';
  static String recruitApplication(String postId, String uid) =>
      'recruit_application:${postId}_$uid';
  static String recruitCounters(String uid) => 'user:$uid:recruit_counters';
  static String recruitFacts(String uid) => 'user:$uid:recruit_facts';

  // organizer, spots (Task 20)
  static String organizerPrivate(String uid) => 'user:$uid:organizer';
  static String organizerPublic(String uid) => 'organizer:$uid';
  static String spotClaims(String uid) => 'user:$uid:spot_claims';
  static String gateStaff(String uid) => 'user:$uid:gate_staff';
  static String gateInvites(String uid) => 'user:$uid:gate_invites';
  static String spotSchedules(String uid) => 'user:$uid:spot_schedules';
  static String slotOffers(String uid) => 'user:$uid:slot_offers';
  static String spotResidents(String spotId) => 'spot:$spotId:residents';
  static String spotEntryEvent(String spotId) => 'spot:$spotId:entry_event';

  // partner (#61)
  static String partnerLinks(String uid) => 'user:$uid:partner_links';
  static String partnerEarnings(String uid) => 'user:$uid:partner_earnings';
}
