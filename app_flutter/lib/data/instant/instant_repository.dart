// lib/data/instant/instant_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/map/meet.dart';

/// A position sent with a call (`{lat, lng, accuracyM}`).
typedef InstantLocation = ({double lat, double lng, double accuracyM});

/// A new request, and the contribution discount its first payment would get
/// (be#203): a preview, nothing is reserved before the payment; 0 = none.
typedef InstantCreated = ({String requestId, int discountVnd});

/// Port of Chụp ngay (S13–S14). Every state change is a callable; the only
/// direct writes are the photographer's own heartbeat and track point.
/// Calls throw [InstantError] (server `details.code`, or `network`).
/// Streams surface their errors, except where a document is legitimately
/// unreadable (see each method).
abstract class InstantRepository {
  /// `instant_config/current`; `not_eligible` when it does not exist.
  Future<InstantConfig> config();

  // ---- customer (used by the companion plan) -------------------------------

  /// `createInstantRequest`.
  Future<InstantCreated> createRequest({
    required String packageCode,
    required InstantGenre genre,
    required double lat,
    required double lng,
    required String meetPointName,
    String? note,
  });

  /// `nextInstantCandidates`: a new round without [skipped].
  Future<void> nextCandidates(
    String requestId, {
    List<String> skipped = const [],
  });

  /// `inviteInstant`. The first round sends [payMethod] (its code) and gets
  /// [InstantPaymentNeeded]; later rounds send none and get [InstantInvited].
  Future<InstantInviteResult> invite(
    String requestId, {
    required List<String> photographerIds,
    required List<String> skipped,
    required int expectedAmountVnd,
    PayMethod? payMethod,
  });

  /// `checkInstantPayment` (S04.04 on resume): applies what the gateway
  /// reports for the request's open payments; true once the request is paid.
  /// The fake confirmation is V1's `PaymentsRepository.confirmFake`.
  Future<bool> checkPayment(String requestId);

  /// `confirmInstantComplete`.
  Future<void> confirmComplete(String requestId);

  /// The signed-in customer's active request, if any (one read).
  Future<String?> myActiveRequestId();

  /// The photographer's position while en route. Before and after, the
  /// track does not exist and the rules deny the read: the stream then emits
  /// null and ENDS, so subscribe only while the request is `en_route`
  /// (`instantTrackProvider` does) and again after a status change.
  Stream<InstantTrack?> watchTrack(String requestId);

  // ---- both ------------------------------------------------------------------

  /// Where the other person of the meeting stands while they share it (S13.09);
  /// null when they do not, or the request is not `en_route` or `arrived`.
  Stream<MeetPerson?> watchMeetPoint(String requestId);

  /// Shows the other person where the caller stands (at most every 4 s).
  /// Only after the caller chose to share.
  Future<void> shareMeetPoint(String requestId, MeetPerson me);

  /// Stops sharing: the server deletes the caller's point at once.
  Future<void> stopMeetPoint(String requestId);

  /// The request; null when missing, unknown, or no longer readable by the
  /// caller (e.g. the photographer cancelled and was removed from it).
  /// A denied read emits null and ends the stream.
  Stream<InstantRequest?> watchRequest(String requestId);

  /// `cancelInstantRequest`; [dryRun] only quotes. A real cancel sends the
  /// quote the user confirmed as [expected]: when the server's rule or amount
  /// changed in between (a window ended), it refuses with `conflict`.
  Future<InstantCancelQuote> cancel(
    String requestId, {
    required bool dryRun,
    InstantCancelQuote? expected,
  });

  /// `tickInstantRequest`: settles timers when a countdown reaches zero.
  Future<void> tick(String requestId);

  // ---- photographer ------------------------------------------------------------

  /// The signed-in photographer's presence; null when there is none yet.
  Stream<LiveShutterState?> watchPresence();

  /// `setLiveShutter`; returns the reasons it was refused (empty = done).
  Future<List<LiveShutterReason>> setLiveShutter({
    required bool online,
    bool dryRun = false,
    InstantLocation? location,
  });

  /// `saveInstantSettings`.
  Future<void> saveSettings({
    int? acceptPriceListVersion,
    bool? helpReady,
    bool? borderOnly,
  });

  /// Direct write of the own presence position (≥ 60 s apart). Throws
  /// `not_eligible` when too soon or no longer online.
  Future<void> heartbeat({
    required double lat,
    required double lng,
    required double accuracyM,
  });

  /// The signed-in photographer's pending offers, soonest expiry first.
  Stream<List<InstantOffer>> watchPendingOffers();

  /// `answerInstantOffer`; returns the request id.
  Future<String> answerOffer(String offerId, {required bool accept});

  /// `updateInstantJob(no_show, dryRun: true)`: the server's split for
  /// "Khách không có mặt" (S14.03 shows it; the app never computes money).
  Future<InstantCancelQuote> noShowQuote(String requestId);

  /// `updateInstantJob`; returns the new status.
  Future<InstantStatus> updateJob(
    String requestId,
    InstantJobAction action, {
    InstantLocation? location,
    bool force = false,
  });

  /// Direct write of the own track point (≥ 15 s apart). Throws
  /// `not_eligible` when too soon or no longer en route.
  Future<void> shareTrack(
    String requestId, {
    required double lat,
    required double lng,
    required double accuracyM,
    double? heading,
  });

  /// The customer's contact copy for the assigned photographer; null while
  /// it is not readable (unpaid — always in #140 — or the request ended).
  /// A denied read emits null and ends the stream.
  Stream<BookingContactSnapshot?> watchCustomerContact(String requestId);

  /// The signed-in photographer's active job, if any.
  Stream<InstantRequest?> watchMyActiveJob();
}
