// lib/data/instant/instant_wire.dart
//
// JSON of the booking-be Chụp ngay contract (#57, `api/schemas/instant.yaml`)
// → the app models. Times are ISO-8601 UTC. It reads like the Firestore
// mapping does (`firestore_instant_mapping.dart`; the wire test pins both to
// the same result): a request of an unknown status or genre reads as absent
// (null), an offer of an unknown genre is dropped, an unknown offer outcome
// reads as expired. No Firebase type in this file.
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/meet.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : const {};

Map<String, dynamic> _obj(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : _malformed();

List<Object?> _list(Object? v) => v is List ? v : const [];
String _str(Object? v) => v is String ? v : '';
String? _strOrNull(Object? v) => v is String && v.isNotEmpty ? v : null;
String? _code(Object? v) => v is String ? v : null;
List<String> _strings(Object? v) => _list(v).whereType<String>().toList();
int _int(Object? v, [int fallback = 0]) =>
    v is num && v.isFinite ? v.round() : fallback;
int? _intOrNull(Object? v) => v is num && v.isFinite ? v.round() : null;
double _dbl(Object? v) => v is num && v.isFinite ? v.toDouble() : 0;
bool _bool(Object? v) => v == true;
DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

InstantCandidate _candidate(Object? v) {
  final d = _map(v);
  return InstantCandidate(
    photographerId: _str(d['photographerId']),
    name: _str(d['name']),
    avatarUrl: _strOrNull(d['avatarUrl']),
    verified: _bool(d['verified']),
    tomatoPct: _int(d['tomatoPct']),
    reviewCount: _int(d['reviewCount']),
    completedCount: _int(d['completedCount']),
    distanceKm: _dbl(d['distanceKm']),
    etaMinutes: _int(d['etaMinutes'], 1),
    photos: _strings(d['photos']),
    reasons: [
      for (final r in _list(d['reasons']))
        if (_map(r) case {
          'code': 'genre' || 'distance',
          'text': final String text,
        })
          text,
    ],
  );
}

InstantOfferRow _offerRow(Object? v) {
  final d = _map(v);
  return InstantOfferRow(
    photographerId: _str(d['photographerId']),
    name: _str(d['name']),
    avatarUrl: _strOrNull(d['avatarUrl']),
    tomatoPct: _int(d['tomatoPct']),
    reviewCount: _int(d['reviewCount']),
    etaMinutes: _int(d['etaMinutes'], 1),
    outcome: OfferOutcome.fromCode(_code(d['outcome'])),
    expiresAt: _date(d['expiresAt']),
  );
}

InstantParty? _party(Object? v) {
  if (v is! Map) return null;
  final d = _map(v);
  return InstantParty(
    id: _str(d['id']),
    name: _str(d['name']),
    avatarUrl: _strOrNull(d['avatarUrl']),
    verified: _bool(d['verified']),
    tomatoPct: _int(d['tomatoPct']),
    reviewCount: _int(d['reviewCount']),
    completedCount: _int(d['completedCount']),
  );
}

/// `InstantRequest` of the contract; null when its status or genre is unknown
/// to this build. The photographer's copy has `payMethod` and
/// `paymentDeadlineAt` null, no candidates, offers or pending invites, and no
/// `discountVnd`.
InstantRequest? instantRequestFromJson(Object? json) {
  final d = _obj(json);
  final status = InstantStatus.fromCode(_code(d['status']));
  final genre = InstantGenre.fromCode(_code(d['genre']));
  if (status == null || genre == null) return null;
  final meet = _map(d['meetPoint']);
  return InstantRequest(
    id: _str(d['id']),
    customerId: _str(d['customerId']),
    customerName: _str(d['customerName']),
    customerAvatarUrl: _strOrNull(d['customerAvatarUrl']),
    status: status,
    packageCode: _str(d['packageCode']),
    durationMin: _int(d['durationMin']),
    photos: _int(d['photos']),
    genre: genre,
    note: _str(d['note']),
    meetPoint: InstantMeetPoint(
      lat: _dbl(meet['lat']),
      lng: _dbl(meet['lng']),
      name: _str(meet['name']),
    ),
    areaLabel: _str(d['areaLabel']),
    amountVnd: _int(d['amountVnd']),
    // Absent on the photographer's copy (be#207): reads 0.
    discountVnd: _int(d['discountVnd']),
    earningVnd: _int(d['earningVnd']),
    platformFeeBp: _int(d['platformFeeBp']),
    arrivedCancelPhotographerPercent: _int(
      d['arrivedCancelPhotographerPercent'],
    ),
    payMethod: PayMethod.fromCode(_code(d['payMethod'])),
    paid: _bool(d['paid']),
    committed: _bool(d['committed']),
    round: _int(d['round'], 1),
    invitedTotal: _int(d['invitedTotal']),
    roundsWithInvites: _int(d['roundsWithInvites']),
    candidates: _list(d['candidates']).map(_candidate).toList(),
    offers: _list(d['offers']).map(_offerRow).toList(),
    pendingInviteIds: _strings(d['pendingInviteIds']),
    roundEnded: _bool(d['roundEnded']),
    photographerId: _strOrNull(d['photographerId']),
    photographer: _party(d['photographer']),
    chatId: _strOrNull(d['chatId']),
    etaMinutes: _intOrNull(d['etaMinutes']),
    assignedAt: _date(d['assignedAt']),
    freeCancelUntil: _date(d['freeCancelUntil']),
    lateDeadlineAt: _date(d['lateDeadlineAt']),
    startedRouteAt: _date(d['startedRouteAt']),
    arrivedAt: _date(d['arrivedAt']),
    startedAt: _date(d['startedAt']),
    shootEndsAt: _date(d['shootEndsAt']),
    finishedAt: _date(d['finishedAt']),
    completedAt: _date(d['completedAt']),
    cancelledAt: _date(d['cancelledAt']),
    cancelledBy: InstantParticipant.fromCode(_code(d['cancelledBy'])),
    cancelRule: InstantCancelRule.fromCode(_code(d['cancelRule'])),
    refundPercent: _intOrNull(d['refundPercent']),
    feeVnd: _intOrNull(d['feeVnd']),
    searchDeadlineAt: _date(d['searchDeadlineAt']),
    paymentDeadlineAt: _date(d['paymentDeadlineAt']),
  );
}

/// `InstantOffer` of the contract; null without its instants or with an
/// unknown genre (as the Firestore mapping).
InstantOffer? instantOfferFromJson(Object? json) {
  final d = _map(json);
  final offeredAt = _date(d['offeredAt']);
  final expiresAt = _date(d['expiresAt']);
  final genre = InstantGenre.fromCode(_code(d['genre']));
  if (offeredAt == null || expiresAt == null || genre == null) return null;
  return InstantOffer(
    id: _str(d['id']),
    requestId: _str(d['requestId']),
    round: _int(d['round'], 1),
    offeredAt: offeredAt,
    expiresAt: expiresAt,
    outcome: OfferOutcome.fromCode(_code(d['outcome'])),
    packageCode: _str(d['packageCode']),
    durationMin: _int(d['durationMin']),
    photos: _int(d['photos']),
    genre: genre,
    areaLabel: _str(d['areaLabel']),
    distanceKm: _dbl(d['distanceKm']),
    etaMinutes: _int(d['etaMinutes'], 1),
    earningVnd: _int(d['earningVnd']),
    note: _str(d['note']),
    invitedCount: _int(d['invitedCount'], 1),
  );
}

/// `InstantPresenceState`: `{presence: null}` is null, `{presence: row}` the
/// state; anything else is malformed.
LiveShutterState? liveShutterStateFromJson(Object? json) {
  if (json is! Map || !json.containsKey('presence')) _malformed();
  final inner = json['presence'];
  if (inner == null) return null;
  if (inner is! Map) _malformed();
  final d = _map(inner);
  final spot = _map(d['currentSpot']);
  return LiveShutterState(
    online: _bool(d['online']),
    helpReady: _bool(d['helpReady']),
    borderOnly: _bool(d['borderOnly']),
    currentSpot: switch ((_strOrNull(spot['id']), _strOrNull(spot['name']))) {
      (final id?, final name?) => (id: id, name: name),
      _ => null,
    },
    priceListVersion: _intOrNull(d['priceListVersion']),
    heartbeatAt: _date(d['heartbeatAt']),
    activeRequestId: _strOrNull(d['activeRequestId']),
  );
}

/// `InstantTrack`; null without a position.
InstantTrack? instantTrackFromJson(Object? json) {
  final d = _map(json);
  final lat = d['lat'];
  final lng = d['lng'];
  final at = _date(d['at']);
  if (lat is! num || lng is! num || at == null) return null;
  return InstantTrack(
    lat: lat.toDouble(),
    lng: lng.toDouble(),
    accuracyM: _dbl(d['accuracyM']),
    at: at,
  );
}

/// `InstantMeetState`: the other person's point, null while they do not share.
/// Its age comes from the server and is counted back from [now], the phone's own
/// clock: that clock may be minutes off the server's.
MeetPerson? meetPersonFromJson(Object? json, DateTime now) {
  final d = _map(_map(json)['other']);
  final lat = d['lat'];
  final lng = d['lng'];
  final age = d['ageSeconds'];
  if (lat is! num || lng is! num || age is! num) return null;
  return MeetPerson(
    at: MapPoint(lat: lat.toDouble(), lng: lng.toDouble()),
    accuracyM: _dbl(d['accuracyM']),
    seenAt: now.subtract(Duration(seconds: age.toInt())),
    heightM: (d['heightM'] as num?)?.toDouble(),
    avatar: MeetAvatar.of(d['avatar']),
    avatarUrl: d['avatarUrl'] is String ? d['avatarUrl'] as String : null,
  );
}

/// `InstantConfig`: the server validated it (`not_eligible` otherwise).
InstantConfig instantConfigFromJson(Object? json) {
  final d = _obj(json);
  return InstantConfig(
    enabled: _bool(d['enabled']),
    priceListVersion: _int(d['priceListVersion']),
    platformFeeBp: _int(d['platformFeeBp']),
    instantArrivedCancelPhotographerPercent: _int(
      d['instantArrivedCancelPhotographerPercent'],
    ),
    packages: [
      for (final p in _list(d['packages']))
        InstantPackage(
          code: _str(_map(p)['code']),
          durationMin: _int(_map(p)['durationMin']),
          photos: _int(_map(p)['photos']),
          priceVnd: _int(_map(p)['priceVnd']),
        ),
    ],
    cityNames: _strings(d['cityNames']),
  );
}

/// `InstantContact` (the customer's contact copy).
BookingContactSnapshot bookingContactFromInstantJson(Object? json) {
  final d = _obj(json);
  return BookingContactSnapshot(
    name: _str(d['name']),
    phone: _strOrNull(d['phone']),
    allowZalo: d['allowZalo'] as bool? ?? true,
    allowWhatsApp: d['allowWhatsApp'] as bool? ?? false,
  );
}

/// `InstantCancelQuote` or the `no_show` dry run of `UpdateInstantJobResult`.
InstantCancelQuote instantCancelQuoteFromWire(Object? json) {
  final d = _map(json);
  final rule = _code(d['rule']);
  return InstantCancelQuote(
    rule: InstantCancelRule.fromCode(rule),
    ruleCode: rule,
    refundPercent: _int(d['refundPercent']),
    refundVnd: _int(d['refundVnd']),
    feeVnd: _int(d['feeVnd']),
    amountVnd: _int(d['amountVnd']),
  );
}

/// `InstantInviteResult`; an unknown kind or unreadable instructions is an
/// `unknown` error.
InstantInviteResult instantInviteResultFromWire(Object? json) {
  final d = _map(json);
  final discountVnd = _int(d['discountVnd']);
  return switch (d['kind']) {
    'payment' => InstantPaymentNeeded(
      // The contract has the discount next to the instructions, not in them;
      // S04.04 reads it from there ("Đã giảm …").
      instructions:
          paymentInstructionsFrom({
            ..._map(d['instructions']),
            if (discountVnd > 0) 'discountVnd': discountVnd,
          }) ??
          (throw const InstantError('unknown')),
      amountVnd: _int(d['amountVnd']),
      discountVnd: discountVnd,
    ),
    'invited' => InstantInvited(
      invited: _strings(d['invited']),
      unavailable: _strings(d['unavailable']),
    ),
    'price_changed' => InstantPriceChanged(amountVnd: _int(d['amountVnd'])),
    _ => throw const InstantError('unknown'),
  };
}
