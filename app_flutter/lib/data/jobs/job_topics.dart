// lib/data/jobs/job_topics.dart

/// The realtime topics of the job posts (S15, S16), copied once from
/// booking-be `src/modules/instant/topics.ts` (`JOB_TOPICS`). The last segment
/// of `user:<uid>:job_invites` uses `_`, never `-` (the topic grammar; ruling
/// R0.5).
abstract final class JobTopics {
  static String job(String id) => 'job:$id';
  static String quotes(String id) => 'job:$id:quotes';
  static String userJobs(String uid) => 'user:$uid:jobs';
  static String userQuotes(String uid) => 'user:$uid:quotes';
  static String userJobInvites(String uid) => 'user:$uid:job_invites';
}
