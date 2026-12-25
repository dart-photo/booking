// lib/data/events/event_wire.dart
import 'package:photobooking/core/vn_time.dart';
import 'package:photobooking/data/chat/chat_wire.dart' show listFromJson;
import 'package:photobooking/data/events/event_chat.dart';
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_registration.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/organizer/organizer.dart';

/// JSON of the booking-be events contract (#56, `api/schemas/events.yaml`) to
/// and from the app models. Times are ISO-8601 UTC; a draft's missing date,
/// price or capacity is null on the wire and keeps the meaning the models give
/// it (`hasSchedule`, `priceSet`, `capacitySet`). The models carry no
/// Firestore type; the Firestore reading lives in `firestore_event_mapping`.

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String _req(Map<String, dynamic> m, String k) {
  final v = m[k];
  return v is String && v.isNotEmpty ? v : _malformed();
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

int _int(Object? v) => v is num ? v.toInt() : 0;

int? _intN(Object? v) => v is num ? v.toInt() : null;

double? _dbl(Object? v) => v is num ? v.toDouble() : null;

DateTime? _time(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

DateTime _reqTime(Map<String, dynamic> m, String k) =>
    _time(m[k]) ?? _malformed();

Map<String, dynamic> _obj(Object? v) => v is Map<String, dynamic> ? v : const {};

List<Object?> _list(Object? v) => v is List ? v : const [];

/// An `EventSummary` of the contract.
EventSummary eventSummaryFromJson(Object? json) {
  final m = _map(json);
  final id = _req(m, 'id');
  final title = m['title'] is String ? m['title'] as String : _malformed();
  final host = _obj(m['host']);
  final loc = _obj(m['location']);
  final createdAt = _reqTime(m, 'createdAt');
  final startAt = _time(m['startAt']);
  final hostType = HostType.fromCode(_str(host['type']));
  return EventSummary(
    id: id,
    title: title,
    hostName: hostType == HostType.platform ? '' : _str(host['name']) ?? '',
    hostVerified: host['verified'] == true,
    hostType: hostType,
    hostId: hostType == HostType.platform ? null : _str(host['id']),
    createdBy: _str(m['createdBy']) ?? '',
    type: EventType.fromCode(_str(m['type'])),
    startsAt: startAt ?? createdAt,
    endsAt: _time(m['endAt']),
    hasSchedule: startAt != null,
    locationName: _str(loc['name']),
    geohash: _str(loc['geohash']),
    lat: _dbl(loc['lat']),
    lng: _dbl(loc['lng']),
    priceVnd: _int(m['price']),
    capacity: _int(m['capacity']),
    registeredCount: _int(m['registeredCount']),
    heldCount: _int(m['heldCount']),
    status: EventStatus.fromCode(_str(m['status'])),
    createdAt: createdAt,
    coverUrl: _str(m['coverUrl']),
  );
}

/// An `EventPage`: the rows that cannot be read are left out.
EventPage eventPageFromJson(Object? json) {
  final m = _map(json);
  return EventPage(
    events: listFromJson(m['items'], eventSummaryFromJson),
    nextCursor: _str(m['next']),
  );
}

/// An `EventDetail` of the contract.
EventDetail eventDetailFromJson(Object? json) {
  final m = _map(json);
  final summary = eventSummaryFromJson(m);
  final host = _obj(m['host']);
  final loc = _obj(m['location']);
  return EventDetail(
    summary: summary,
    description: m['description'] is String ? m['description'] as String : '',
    hashtag: m['hashtag'] is String ? m['hashtag'] as String : '',
    endsAt: _time(m['endAt']) ?? summary.startsAt,
    registrationDeadline:
        _time(m['registrationDeadline']) ?? summary.startsAt,
    createdBy: summary.createdBy,
    meetingPoint: _str(loc['meetingPoint']),
    hostAvatarUrl: _str(host['avatarUrl']),
    chatId: _str(m['chatId']),
    postCount: _int(m['postCount']),
    completedAt: _time(m['completedAt']),
    faq: [
      for (final f in _list(m['faq']))
        if (f is Map) EventFaq.fromJson(f.cast<String, Object?>()),
    ],
    hostConsent: HostConsent.fromCode(_str(m['hostConsent'])),
    hostConsentExpiresAt: _time(m['hostConsentExpiresAt']),
    hashtagLocked: m['hashtagLocked'] == true,
    areaId: _str(loc['areaId']),
    coverPath: _str(m['coverPath']),
    priceSet: m['price'] is num,
    capacitySet: m['capacity'] is num,
    spotId: _str(m['spotId']),
    spotDecided: m['spotDecided'] == true || _str(m['spotId']) != null,
    venue: EventVenue.fromJson(m['venue']),
    venueConsent: HostConsent.fromCode(_str(m['venueConsent'])),
    venueConsentExpiresAt: _time(m['venueConsentExpiresAt']),
    venueFeePerGuest: _int(m['venueFeePerGuest']),
    entry: _entryRulesFromJson(m, summary),
  );
}

/// The per-day rules of an entry event; null for any other event. The sale
/// range is the event's `startAt`/`endAt` (start 00:00 Vietnam of the first
/// day, 00:00 of the day after the last one).
EntryEvent? _entryRulesFromJson(Map<String, dynamic> m, EventSummary s) {
  final rules = m['entry'];
  final start = _time(m['startAt']);
  final end = _time(m['endAt']);
  if (rules is! Map<String, dynamic> || start == null || end == null) {
    return null;
  }
  final hours = _obj(rules['openHours']);
  return EntryEvent(
    id: s.id,
    title: s.title,
    spotId: _str(m['spotId']) ?? '',
    organizerId: s.hostId ?? '',
    organizerName: s.hostName,
    status: s.status,
    startDay: vnDateKey(start),
    endDay: vnDateKey(end.subtract(const Duration(milliseconds: 1))),
    closedWeekdays: [
      for (final d in _list(rules['closedWeekdays']))
        if (d is num) d.toInt(),
    ],
    closedDays: [
      for (final d in _list(rules['closedDays']))
        if (d is String) d,
    ],
    openHours: OpenHours(
      start: _str(hours['start']) ?? '00:00',
      end: _str(hours['end']) ?? '23:59',
    ),
    ticketTypes: [
      for (final t in _list(rules['ticketTypes']))
        if (t is Map<String, dynamic>)
          EntryTicketType(
            id: _req(t, 'id'),
            name: _str(t['name']) ?? '',
            price: _int(t['price']),
            hidden: t['hidden'] == true,
          ),
    ],
    dailyCapacity: _intN(rules['dailyCapacity']),
    refundCutoffHours: _intN(rules['refundCutoffHours']) ?? 48,
  );
}

/// A `Registration` of the contract (never a phone number).
EventRegistration eventRegistrationFromJson(Object? json) {
  final m = _map(json);
  final ev = _obj(m['event']);
  final createdAt = _reqTime(m, 'createdAt');
  final startsAt = _time(ev['startAt']) ?? createdAt;
  return EventRegistration(
    id: _req(m, 'id'),
    eventId: _req(m, 'eventId'),
    userId: _req(m, 'userId'),
    userName: _str(m['userName']) ?? '',
    ticketCode: _str(m['ticketCode']) ?? '',
    userAvatarUrl: _str(m['userAvatarUrl']),
    paymentId: _str(m['paymentId']),
    quantity: _int(m['quantity']),
    amount: _int(m['amount']),
    status: RegistrationStatus.fromCode(_str(m['status'])),
    holdExpiresAt: _time(m['holdExpiresAt']),
    checkedInAt: _time(m['checkedInAt']),
    cancelledAt: _time(m['cancelledAt']),
    refundPercent: _intN(m['refundPercent']),
    contactEligible: m['contactEligible'] == true,
    refundDue: m['refundDue'] == true,
    refundStatus: TicketRefundStatus.fromCode(_str(m['refundStatus'])),
    disputeId: _str(m['disputeId']),
    visitDay: _str(m['visitDay']),
    items: [
      for (final i in _list(m['items']))
        if (i is Map<String, dynamic>)
          EntryLine(
            ticketTypeId: _req(i, 'ticketTypeId'),
            name: _str(i['name']) ?? '',
            price: _int(i['price']),
            qty: _int(i['qty']),
          ),
    ],
    bookingId: _str(m['bookingId']),
    gateCheckedInAt: _time(m['gateCheckedInAt']),
    ticketCodeLast4: _str(m['ticketCodeLast4']) ?? '',
    event: EventTicketSnapshot(
      title: _str(ev['title']) ?? '',
      type: EventType.fromCode(_str(ev['type'])),
      startsAt: startsAt,
      endsAt: _time(ev['endAt']) ?? startsAt,
      locationName: _str(ev['locationName']),
      lat: _dbl(ev['lat']),
      lng: _dbl(ev['lng']),
      coverUrl: _str(ev['coverUrl']),
    ),
    createdAt: createdAt,
  );
}

/// A `GroupChat` of the contract.
GroupChatThread groupChatThreadFromJson(Object? json) {
  final m = _map(json);
  return GroupChatThread(
    id: _req(m, 'id'),
    eventId: _req(m, 'eventId'),
    title: m['title'] is String ? m['title'] as String : '',
    memberCount: _int(m['memberCount']),
    moderators: [
      for (final u in _list(m['moderators']))
        if (u is String) u,
    ],
    moderatorsOnly: m['moderatorsOnly'] == true,
    readOnlyAt: _time(m['readOnlyAt']),
  );
}

GroupRole _roleOf(Object? v) =>
    v == 'moderator' ? GroupRole.moderator : GroupRole.member;

/// A `GroupMember` row of the member list.
GroupMember groupMemberFromJson(Object? json) {
  final m = _map(json);
  return GroupMember(
    uid: _req(m, 'uid'),
    name: m['name'] is String ? m['name'] as String : '',
    avatarUrl: _str(m['avatarUrl']),
    role: _roleOf(m['role']),
    mutedUntil: _time(m['mutedUntil']),
    removedByModerator: m['removedByModerator'] == true,
  );
}

/// `EventChatMe`: the caller's own member row; null when they are no member.
GroupMemberState? groupMemberStateFromJson(Object? json) {
  final me = _map(json)['me'];
  if (me == null) return null;
  final m = _map(me);
  return GroupMemberState(
    role: _roleOf(m['role']),
    mutedUntil: _time(m['mutedUntil']),
    removed: m['removed'] == true,
  );
}

/// A `TimelineItem` of the contract.
TimelineItem timelineItemFromJson(Object? json) {
  final m = _map(json);
  return TimelineItem(
    postId: _req(m, 'postId'),
    authorId: _str(m['authorId']) ?? '',
    authorName: m['authorName'] is String ? m['authorName'] as String : '',
    imageUrl: _str(m['imageUrl']) ?? '',
    imageW: _intN(m['imageW']),
    imageH: _intN(m['imageH']),
    imageCount: _intN(m['imageCount']) ?? 1,
    isHost: m['isHost'] == true,
    status: TimelineStatus.fromCode(_str(m['status'])),
    addedAt: _reqTime(m, 'addedAt'),
  );
}

TimelinePage timelinePageFromJson(Object? json) {
  final m = _map(json);
  return TimelinePage(
    items: listFromJson(m['items'], timelineItemFromJson),
    cursor: _str(m['next']),
  );
}

/// Body of `POST /v1/events/drafts` (the callable's `data`): the draft's
/// filled fields. `coverPath` carries the cover's file id; the contract has no
/// `coverUrl` (the server resolves it).
Map<String, Object?> eventDraftToWire(EventDraft draft) =>
    draft.toCallable()..remove('coverUrl');

/// Body of `PATCH /v1/events/{eventId}`: the draft's fields without the id.
Map<String, Object?> eventUpdateToWire(EventDraft draft) =>
    eventDraftToWire(draft)
      ..remove('eventId')
      ..remove('hostPhotographerId');

/// Body of `saveEventDraft` for an entry event (`type: entry`).
Map<String, Object?> entryEventDraftToWire(EntryEventDraft draft) =>
    draft.toCallable();

/// Body of `PATCH /v1/events/{eventId}` for an entry event.
Map<String, Object?> entryEventUpdateToWire(EntryEventDraft draft) =>
    entryEventDraftToWire(draft)..remove('eventId');
