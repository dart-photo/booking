// lib/data/instant/instant_topics.dart

/// The realtime topics of Chụp ngay, copied once from booking-be
/// `src/modules/instant/topics.ts` (`INSTANT_TOPICS`). The last segment uses
/// `_`, never `-` (the topic grammar).
abstract final class InstantTopics {
  static String request(String id) => 'instant:$id';
  static String track(String id) => 'instant:$id:track';
  static String meet(String id) => 'instant:$id:meet';
  static String user(String uid) => 'user:$uid:instant';
}
