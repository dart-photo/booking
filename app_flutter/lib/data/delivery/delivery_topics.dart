// lib/data/delivery/delivery_topics.dart

/// The realtime topics of the delivery, review, dispute and support cluster,
/// copied once from booking-be `src/modules/delivery/pg/emit.ts` (`TOPICS`).
/// An event carries no data: it only says "fetch again". Names use `_`, never
/// `-`, in the last segment (the topic grammar).
abstract final class DeliveryTopics {
  /// A round was submitted, decided or its link changed (customer and provider).
  static String delivery(String bookingId) => 'booking:$bookingId:delivery';

  /// The provider's staged samples changed (provider only).
  static String deliverySamples(String bookingId) =>
      'booking:$bookingId:delivery_samples';
  static String review(String bookingId) => 'booking:$bookingId:review';
  static String dispute(String disputeId) => 'dispute:$disputeId';
  static String userDisputes(String uid) => 'user:$uid:disputes';
  static String support(String threadId) => 'support:$threadId';
}
