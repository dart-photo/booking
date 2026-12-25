// lib/data/events/event_topics.dart

/// The realtime topics of the events cluster, copied once from booking-be
/// `src/modules/events/pg/emit.ts` (`EVENT_TOPICS`). Names use `_` in the last
/// segment, never `-` (the topic grammar). Only the topics the app's
/// repositories watch are listed.
abstract final class EventTopics {
  static String event(String id) => 'event:$id';
  static String seats(String id) => 'event:$id:seats';
  static String registrations(String id) => 'event:$id:registrations';
  static String events(String uid) => 'user:$uid:events';
  static String invitations(String uid) => 'user:$uid:event_invitations';
  static String tickets(String uid) => 'user:$uid:tickets';
  static String venueRequests(String spotId) => 'spot:$spotId:venue_requests';
  static String timeline(String id) => 'event:$id:timeline';
  static String timelinePending(String id) => 'event:$id:timeline_pending';
}
