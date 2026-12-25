// lib/data/partner/http_partner_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

/// `PartnerRepository` over the booking-be HTTP API (#61).
class HttpPartnerRepository implements PartnerRepository {
  HttpPartnerRepository(this._api, {this.uid, this.channel});

  final ApiClient _api;
  final String? uid;
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw PartnerException(
        e.code == ApiException.malformed ? 'invalid_response' : e.code,
        field: e.field,
      );
    }
  }

  static Map<String, dynamic> _object(Object? json) => json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  @override
  Future<PartnerProfile?> getMyProfile() => _guard(() async {
    try {
      return partnerProfileFromJson(await _api.get(ApiPaths.myPartner));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  });

  @override
  Future<PartnerProfile> becomePartner({
    required PartnerKind kind,
    String? headline,
  }) => _guard(
    () async => becomePartnerResponseFromJson(
      await _api.put(
        ApiPaths.myPartner,
        becomePartnerBody(kind: kind, headline: headline),
      ),
    ),
  );

  @override
  Future<PartnerLink> invite({required String partnerId}) => _guard(
    () async => partnerLinkFromJson(
      await _api.post(
        ApiPaths.partnerLinks,
        invitePartnerBody(partnerId),
        idempotencyKey: newUlid(),
      ),
    ),
  );

  @override
  Future<PartnerLink> respond({
    required String linkId,
    required bool accept,
  }) => _guard(
    () async => partnerLinkFromJson(
      await _api.post(
        ApiPaths.partnerLinkRespond(linkId),
        respondPartnerInviteBody(accept: accept),
      ),
    ),
  );

  @override
  Future<void> end({required String linkId}) =>
      _guard(() => _api.delete(ApiPaths.partnerLink(linkId)));

  @override
  Stream<List<PartnerLink>> watchLinks() => watchQuery(
    topics: [if (uid != null) BookingTopics.partnerLinks(uid!)],
    channel: channel,
    fetch: () => _guard(() async {
      final res = _object(await _api.get(ApiPaths.partnerLinks));
      return listReported(
        res['items'],
        partnerLinkFromJson,
        list: 'partner links',
      );
    }),
  );

  @override
  Future<List<PhotographerPartnerSummary>> listPhotographerPartners(
    String photographerId,
  ) => _guard(() async {
    final res = _object(
      await _api.get(ApiPaths.photographerPartners(photographerId)),
    );
    return listReported(
      res['items'],
      photographerPartnerSummaryFromJson,
      list: 'photographer partners',
    );
  });

  @override
  Stream<PartnerEarningsSummary> watchEarnings() => watchQuery(
    topics: [if (uid != null) BookingTopics.partnerEarnings(uid!)],
    channel: channel,
    fetch: () => _guard(
      () async => partnerEarningsSummaryFromJson(
        await _api.get(ApiPaths.myPartnerEarnings),
      ),
    ),
  );

  @override
  Future<CancelPartnerLineResult> cancelPartnerLine({
    required String bookingId,
    required String partnerId,
    String? idempotencyKey,
  }) => _guard(
    () async => cancelPartnerLineResultFromJson(
      await _api.post(
        ApiPaths.bookingPartnerLineCancel(bookingId, partnerId),
        const <String, Object?>{},
        idempotencyKey: idempotencyKey ?? newUlid(),
      ),
    ),
  );

  @override
  Future<AddPartnerLineResult> addPartnerLine({
    required String bookingId,
    required String addonId,
    required int qty,
    required String method,
    String? idempotencyKey,
  }) => _guard(
    () async => addPartnerLineResultFromJson(
      await _api.post(
        ApiPaths.bookingPartnerLines(bookingId),
        addPartnerLineBody(addonId: addonId, qty: qty, method: method),
        idempotencyKey: idempotencyKey ?? newUlid(),
      ),
    ),
  );
}
