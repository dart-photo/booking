import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/events/event_chat.dart';
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_registration.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/organizer/organizer.dart';

import 'openapi_schema_check.dart';

/// Events of the backend's contract world (`events.open`, `events.paid`) as
/// `api/schemas/events.yaml` `EventDetail` sends them.
Map<String, Object?> _detail({
  required String id,
  required String title,
  required String type,
  required String hashtag,
  required int? price,
  required int capacity,
  required Map<String, Object?> location,
  String startAt = '2026-12-12T01:00:00.000Z',
  String endAt = '2026-12-12T03:00:00.000Z',
}) => {
  'id': id,
  'title': title,
  'description': 'Mô tả',
  'type': type,
  'status': 'open',
  'host': {
    'type': 'photographer',
    'id': 'ctr_photographer',
    'name': 'Nhiếp ảnh gia',
    'avatarUrl': 'https://media.test/avatar/a.jpg',
    'verified': true,
  },
  'createdBy': 'ctr_photographer',
  'createdByRole': 'photographer',
  'hostConsent': 'not_required',
  'hostConsentExpiresAt': null,
  'coverUrl': 'https://media.test/share/f1',
  'coverPath': 'f1',
  'startAt': startAt,
  'endAt': endAt,
  'dayKey': '2026-12-12',
  'location': location,
  'capacity': capacity,
  'price': price,
  'registrationDeadline': '2026-12-11T01:00:00.000Z',
  'faq': [
    {'question': 'Mang gì?', 'answer': 'Máy ảnh'},
  ],
  'hashtag': hashtag,
  'hashtagLocked': true,
  'spotId': 'ctr_spot_ho_guom',
  'spotDecided': true,
  'registeredCount': 3,
  'heldCount': 1,
  'chatId': 'event_$id',
  'postCount': 2,
  'version': 4,
  'publishedAt': '2026-12-01T00:00:00.000Z',
  'completedAt': null,
  'cancelledAt': null,
  'venue': {
    'kind': 'managed_spot',
    'spotId': 'ctr_spot_ho_guom',
    'entryFee': {'included': false, 'amountVnd': 20000},
    'commitmentAt': '2026-12-01T00:00:00.000Z',
    'termsVersion': '2026-10-18',
  },
  'venueConsent': 'accepted',
  'venueConsentExpiresAt': null,
  'venueFeePerGuest': 20000,
  'venueManagerId': null,
  'entry': null,
  'createdAt': '2026-11-30T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

Map<String, Object?> _open() => _detail(
  id: 'ctr_event_open',
  title: 'Chụp phố cổ buổi sáng',
  type: 'photo_walk',
  hashtag: 'CtrPhoGo01',
  price: 0,
  capacity: 20,
  location: {
    'name': 'Hồ Gươm',
    'meetingPoint': 'Cổng đền Ngọc Sơn',
    'lat': 21.0245,
    'lng': 105.8412,
    'geohash': 'w7er8u0ev',
    'areaId': 'hn',
  },
);

Map<String, Object?> _paid() => _detail(
  id: 'ctr_event_paid',
  title: 'Workshop chân dung ngoài trời',
  type: 'workshop',
  hashtag: 'CtrWorkshop02',
  price: 250000,
  capacity: 12,
  location: {
    'name': 'Công viên Thống Nhất',
    'meetingPoint': null,
    'lat': 21.0245,
    'lng': 105.8412,
    'geohash': 'w7er8u0ev',
    'areaId': null,
  },
);

Map<String, Object?> _summaryOf(Map<String, Object?> d) => {
  for (final k in [
    'id', 'title', 'type', 'status', 'host', 'createdBy', 'startAt', 'endAt',
    'location', 'price', 'capacity', 'registeredCount', 'heldCount',
    'coverUrl', 'createdAt',
  ])
    k: d[k],
};

Map<String, Object?> _registration({bool eligible = true}) => {
  'id': 'ctr_reg_event_paid',
  'eventId': 'ctr_event_paid',
  'userId': 'ctr_customer',
  'userName': 'Khách',
  'userAvatarUrl': null,
  'quantity': 2,
  'amount': 500000,
  'status': 'paid',
  'holdExpiresAt': null,
  'ticketCode': '',
  'ticketCodeLast4': 'A1B2',
  'paymentId': 'ctr_pay_1',
  'contactEligible': eligible,
  'checkedInAt': null,
  'gateCheckedInAt': null,
  'cancelledAt': null,
  'refundPercent': null,
  'refundDue': false,
  'refundStatus': 'awaiting_account',
  'disputeId': null,
  'visitDay': null,
  'items': [
    {'ticketTypeId': 't1', 'name': 'Người lớn', 'price': 250000, 'qty': 2},
  ],
  'bookingId': null,
  'event': {
    'title': 'Workshop chân dung ngoài trời',
    'type': 'workshop',
    'startAt': '2026-12-12T01:00:00.000Z',
    'endAt': '2026-12-12T03:00:00.000Z',
    'locationName': 'Công viên Thống Nhất',
    'lat': 21.0245,
    'lng': 105.8412,
    'coverUrl': null,
  },
  'createdAt': '2026-12-02T00:00:00.000Z',
  'updatedAt': '2026-12-02T00:00:00.000Z',
};

final _contract = OpenApiSchemaCheck();

/// [json] after checking it against the snapshot schema [name].
T _conforms<T extends Object>(String name, T json) {
  expect(_contract.validate(name, json), isEmpty, reason: name);
  return json;
}

void main() {
  group('EventDetail', () {
    test('the free open event reads whole, in UTC, with price 0 (free)', () {
      final d = eventDetailFromJson(_open());
      expect(d.id, 'ctr_event_open');
      expect(d.summary.startsAt.isUtc, isTrue);
      expect(d.summary.startsAt, DateTime.utc(2026, 12, 12, 1));
      expect(d.endsAt.isUtc, isTrue);
      expect(d.registrationDeadline, DateTime.utc(2026, 12, 11, 1));
      expect(d.summary.isFree, isTrue);
      expect(d.priceSet, isTrue);
      expect(d.summary.type, EventType.photoWalk);
      expect(d.summary.hostType, HostType.photographer);
      expect(d.summary.hostVerified, isTrue);
      expect(d.summary.hasSchedule, isTrue);
      expect(d.summary.geohash, 'w7er8u0ev');
      expect(d.meetingPoint, 'Cổng đền Ngọc Sơn');
      expect(d.areaId, 'hn');
      expect(d.hostAvatarUrl, 'https://media.test/avatar/a.jpg');
      expect(d.coverPath, 'f1');
      expect(d.summary.coverUrl, 'https://media.test/share/f1');
      expect(d.chatId, 'event_ctr_event_open');
      expect(d.postCount, 2);
      expect(d.hashtagLocked, isTrue);
      expect(d.spotId, 'ctr_spot_ho_guom');
      expect(d.spotDecided, isTrue);
      expect(d.faq.single.question, 'Mang gì?');
      expect(d.hostConsent, HostConsent.notRequired);
      expect(d.venueConsent, HostConsent.accepted);
      expect(d.venueFeePerGuest, 20000);
      expect(d.venue!.kind, VenueKind.managedSpot);
      expect(d.venue!.entryFeeIncluded, isFalse);
      expect(d.venue!.entryFeeVnd, 20000);
      expect(d.venue!.commitmentAt!.isUtc, isTrue);
      expect(d.entry, isNull);
    });

    test('the paid event keeps its price and has no meeting point', () {
      final d = eventDetailFromJson(_paid());
      expect(d.summary.priceVnd, 250000);
      expect(d.summary.isFree, isFalse);
      expect(d.meetingPoint, isNull);
      expect(d.areaId, isNull);
      expect(d.summary.capacity, 12);
      expect(d.summary.seatsLeft, 8);
    });

    test('a draft without date, price, capacity or location', () {
      final j = _open()
        ..['status'] = 'draft'
        ..['startAt'] = null
        ..['endAt'] = null
        ..['registrationDeadline'] = null
        ..['price'] = null
        ..['capacity'] = null
        ..['location'] = null
        ..['venue'] = null
        ..['chatId'] = null;
      final d = eventDetailFromJson(j);
      expect(d.summary.hasSchedule, isFalse);
      expect(d.summary.startsAt, DateTime.utc(2026, 11, 30));
      expect(d.endsAt, d.summary.startsAt);
      expect(d.priceSet, isFalse);
      expect(d.capacitySet, isFalse);
      expect(d.summary.hasGeo, isFalse);
      expect(d.venue, isNull);
      expect(d.chatId, isNull);
    });

    test('a platform event has no host id or name', () {
      final j = _open()
        ..['host'] = {
          'type': 'platform',
          'id': null,
          'name': null,
          'avatarUrl': null,
          'verified': false,
        };
      final d = eventDetailFromJson(j);
      expect(d.summary.isPlatformHosted, isTrue);
      expect(d.summary.hostId, isNull);
      expect(d.summary.hostName, '');
    });

    test('an entry event carries its per-day rules', () {
      final j = _open()
        ..['type'] = 'entry'
        ..['startAt'] = '2026-12-01T17:00:00.000Z'
        ..['endAt'] = '2026-12-10T17:00:00.000Z'
        ..['host'] = {
          'type': 'organizer',
          'id': 'ctr_org',
          'name': 'Nhà tổ chức',
          'avatarUrl': null,
          'verified': false,
        }
        ..['entry'] = {
          'closedWeekdays': [1],
          'closedDays': ['2026-12-05'],
          'openHours': {'start': '08:00', 'end': '17:00'},
          'ticketTypes': [
            {'id': 't1', 'name': 'Người lớn', 'price': 50000, 'hidden': false},
            {'id': 't2', 'name': 'Cũ', 'price': 30000, 'hidden': true},
          ],
          'dailyCapacity': 100,
          'refundCutoffHours': 24,
        };
      final d = eventDetailFromJson(j);
      expect(d.isEntry, isTrue);
      final e = d.entry!;
      expect(e.startDay, '2026-12-02');
      expect(e.endDay, '2026-12-10');
      expect(e.closedWeekdays, [1]);
      expect(e.closedDays, ['2026-12-05']);
      expect(e.openHours, const OpenHours(start: '08:00', end: '17:00'));
      expect(e.ticketTypes.last.hidden, isTrue);
      expect(e.dailyCapacity, 100);
      expect(e.refundCutoffHours, 24);
      expect(e.organizerId, 'ctr_org');
    });

    test('a row without an id is malformed', () {
      expect(
        () => eventDetailFromJson(_open()..remove('id')),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('EventSummary', () {
    test('reads the list row of the open and paid events', () {
      final open = eventSummaryFromJson(_summaryOf(_open()));
      expect(open.id, 'ctr_event_open');
      expect(open.startsAt.isUtc, isTrue);
      expect(open.createdAt.isUtc, isTrue);
      expect(open.isFree, isTrue);
      final paid = eventSummaryFromJson(_summaryOf(_paid()));
      expect(paid.priceVnd, 250000);
      expect(paid.status, EventStatus.open);
      expect(paid.registeredCount, 3);
      expect(paid.heldCount, 1);
    });

    test('a page keeps its next cursor and skips unreadable rows', () {
      final page = eventPageFromJson({
        'items': [_summaryOf(_open()), {'id': 5}],
        'next': 'c2',
      });
      expect(page.events.single.id, 'ctr_event_open');
      expect(page.nextCursor, 'c2');
      expect(eventPageFromJson({'items': [], 'next': null}).nextCursor, isNull);
    });
  });

  group('EventRegistration', () {
    test('a paid contact-eligible ticket reads whole', () {
      final r = eventRegistrationFromJson(_registration());
      expect(r.contactEligible, isTrue);
      expect(r.status, RegistrationStatus.paid);
      expect(r.createdAt.isUtc, isTrue);
      expect(r.event.startsAt.isUtc, isTrue);
      expect(r.event.endsAt, DateTime.utc(2026, 12, 12, 3));
      expect(r.codeLast4, 'A1B2');
      expect(r.ticketCode, '');
      expect(r.refundStatus, TicketRefundStatus.awaitingAccount);
      expect(r.items.single.amount, 500000);
      expect(r.isEntry, isFalse);
      expect(r.userAvatarUrl, isNull);
    });

    test('a free ticket is not contact-eligible', () {
      final r = eventRegistrationFromJson(
        _registration(eligible: false)
          ..['amount'] = 0
          ..['paymentId'] = null,
      );
      expect(r.contactEligible, isFalse);
      expect(r.isFree, isTrue);
    });

    test('an entry ticket has its visit day', () {
      final r = eventRegistrationFromJson(
        _registration()..['visitDay'] = '2026-12-03',
      );
      expect(r.isEntry, isTrue);
    });
  });

  group('group chat', () {
    test('GroupChat and its members', () {
      final c = groupChatThreadFromJson(_conforms('GroupChat', {
        'id': 'event_ctr_event_open',
        'eventId': 'ctr_event_open',
        'title': 'Chụp phố cổ buổi sáng',
        'memberCount': 7,
        'moderators': ['ctr_photographer'],
        'moderatorsOnly': true,
        'readOnlyAt': '2026-12-20T00:00:00.000Z',
        'lastMessageAt': null,
        'lastMessagePreview': null,
        'lastSenderId': null,
        'createdAt': '2026-12-01T00:00:00.000Z',
        'updatedAt': '2026-12-01T00:00:00.000Z',
      }));
      expect(c.memberCount, 7);
      expect(c.moderators, ['ctr_photographer']);
      expect(c.moderatorsOnly, isTrue);
      expect(c.readOnlyAt!.isUtc, isTrue);
      final m = groupMemberFromJson(_conforms('GroupMember', {
        'uid': 'u1',
        'role': 'moderator',
        'name': 'An',
        'avatarUrl': null,
        'mutedUntil': '2026-12-05T00:00:00.000Z',
        'removedByModerator': true,
      }));
      expect(m.role, GroupRole.moderator);
      expect(m.mutedUntil!.isUtc, isTrue);
      expect(m.removedByModerator, isTrue);
      final me = groupMemberStateFromJson(_conforms('EventChatMe', {
        'me': {'role': 'member', 'mutedUntil': null, 'removed': false},
      }));
      expect(me!.role, GroupRole.member);
      expect(groupMemberStateFromJson({'me': null}), isNull);
    });

    test('a member_joined system message keeps userId and name (F9)', () {
      final m = chatMessageFromJson({
        'id': 'm1',
        'senderId': null,
        'type': 'system',
        'body': null,
        'createdAt': '2026-12-02T00:00:00.000Z',
        'system': {'kind': 'member_joined', 'userId': 'u1', 'name': 'An'},
      });
      expect(m.system!.kind, 'member_joined');
      expect(m.system!.userId, 'u1');
      expect(m.system!.name, 'An');
    });

    test('moderation bodies match the contract', () {
      expect(const MuteMember('u1', minutes: 60).toCallable(), {
        'action': 'mute',
        'userId': 'u1',
        'minutes': 60,
      });
    });
  });

  group('timeline', () {
    test('a row and its page', () {
      final page = timelinePageFromJson(_conforms('TimelinePage', {
        'items': [
          {
            'postId': 'p1',
            'source': 'hashtag',
            'status': 'pending',
            'authorId': 'u1',
            'authorName': 'An',
            'isHost': true,
            'imageUrl': 'https://media.test/share/i1',
            'imageW': 800,
            'imageH': 600,
            'imageCount': 3,
            'addedAt': '2026-12-12T05:00:00.000Z',
            'moderatedBy': null,
          },
        ],
        'next': 'n1',
      }));
      final t = page.items.single;
      expect(t.status, TimelineStatus.pending);
      expect(t.addedAt.isUtc, isTrue);
      expect(t.imageCount, 3);
      expect(t.isHost, isTrue);
      expect(page.cursor, 'n1');
    });
  });

  group('EventDraft wire body', () {
    test('carries the file id as coverPath and no coverUrl', () {
      final body = eventDraftToWire(
        EventDraft(
          eventId: '01HZZZZZZZZZZZZZZZZZZZZZZZ',
          title: 'Mini',
          type: EventType.miniSession,
          coverUrl: 'https://media.test/share/f1',
          coverPath: 'f1',
          startsAt: DateTime.utc(2026, 12, 12, 1),
          place: const EventPlace(name: 'Hồ Tây', lat: 21.0, lng: 105.8),
          priceVnd: 0,
          spotDecided: true,
        ),
      );
      expect(body['coverPath'], 'f1');
      expect(body.containsKey('coverUrl'), isFalse);
      expect(body['startAt'], '2026-12-12T01:00:00.000Z');
      expect(body['price'], 0);
      expect(body['spotId'], isNull);
      expect(body['location'], {'name': 'Hồ Tây', 'lat': 21.0, 'lng': 105.8});
    });

    test('an emptied cover is an explicit null', () {
      final body = eventDraftToWire(
        const EventDraft(
          eventId: 'e1',
          coverUrl: null,
          cleared: {'cover'},
        ),
      );
      expect(body['coverPath'], isNull);
      expect(body.containsKey('coverPath'), isTrue);
      expect(body.containsKey('coverUrl'), isFalse);
    });

    test('an entry event body is the saveEventDraft data', () {
      final body = entryEventDraftToWire(
        const EntryEventDraft(
          spotId: 's1',
          startDay: '2026-12-01',
          endDay: '2026-12-10',
          openHours: OpenHours(start: '08:00', end: '17:00'),
          ticketTypes: [EntryTicketType(id: '', name: 'A', price: 1000)],
        ),
      );
      expect(body['type'], 'entry');
      expect(body['startAt'], '2026-12-01');
      expect(body['openHours'], {'start': '08:00', 'end': '17:00'});
    });
  });

  group('fixtures against the contract snapshot', () {
    test('the hand-built wire JSON conforms to its schemas', () {
      _conforms('EventDetail', _open());
      _conforms('EventDetail', _paid());
      _conforms('EventSummary', _summaryOf(_open()));
      _conforms('Registration', _registration());
      _conforms('Registration', _registration(eligible: false));
    });

    test('the checker rejects a wrong key, a missing key and a null', () {
      expect(
        _contract.validate('Registration', _registration()..['userNam'] = 'x'),
        isNotEmpty,
      );
      expect(
        _contract.validate('Registration', _registration()..remove('userName')),
        isNotEmpty,
      );
      expect(
        _contract.validate('Registration', _registration()..['quantity'] = null),
        isNotEmpty,
      );
    });

    test('a registration with every nullable field set reads each of them', () {
      final r = eventRegistrationFromJson(
        _conforms('Registration', {
          ..._registration(),
          'userName': 'Lan Anh',
          'userAvatarUrl': 'https://media.test/avatar/u.jpg',
          'quantity': 3,
          'amount': 750000,
          'status': 'refunded',
          'holdExpiresAt': '2026-12-02T00:10:00.000Z',
          'ticketCode': 'VE-CTRB-0000',
          'paymentId': 'ctr_pay_9',
          'checkedInAt': '2026-12-12T01:05:00.000Z',
          'gateCheckedInAt': '2026-12-12T01:06:00.000Z',
          'cancelledAt': '2026-12-05T00:00:00.000Z',
          'refundPercent': 100,
          'refundDue': true,
          'refundStatus': 'done',
          'disputeId': 'ctr_disp_1',
          'visitDay': '2026-12-12',
          'bookingId': 'ctr_b_1',
          'event': {
            ...(_registration()['event']! as Map<String, Object?>),
            'coverUrl': 'https://media.test/share/f9',
          },
        }),
      );
      expect(r.id, 'ctr_reg_event_paid');
      expect(r.eventId, 'ctr_event_paid');
      expect(r.userId, 'ctr_customer');
      expect(r.userName, 'Lan Anh');
      expect(r.userAvatarUrl, 'https://media.test/avatar/u.jpg');
      expect(r.quantity, 3);
      expect(r.amount, 750000);
      expect(r.status, RegistrationStatus.refunded);
      expect(r.holdExpiresAt, DateTime.utc(2026, 12, 2, 0, 10));
      expect(r.ticketCode, 'VE-CTRB-0000');
      expect(r.paymentId, 'ctr_pay_9');
      expect(r.checkedInAt, DateTime.utc(2026, 12, 12, 1, 5));
      expect(r.gateCheckedInAt, DateTime.utc(2026, 12, 12, 1, 6));
      expect(r.cancelledAt, DateTime.utc(2026, 12, 5));
      expect(r.refundPercent, 100);
      expect(r.refundDue, isTrue);
      expect(r.refundStatus, TicketRefundStatus.done);
      expect(r.disputeId, 'ctr_disp_1');
      expect(r.visitDay, '2026-12-12');
      expect(r.bookingId, 'ctr_b_1');
      expect(r.isCheckedIn, isTrue);
      expect(r.event.title, 'Workshop chân dung ngoài trời');
      expect(r.event.locationName, 'Công viên Thống Nhất');
      expect(r.event.lat, 21.0245);
      expect(r.event.lng, 105.8412);
      expect(r.event.coverUrl, 'https://media.test/share/f9');
    });

    test('a summary and detail with every nullable field set read each of them', () {
      final d = eventDetailFromJson(
        _conforms('EventDetail', {
          ..._open(),
          'status': 'completed',
          'hostConsent': 'pending',
          'hostConsentExpiresAt': '2026-12-03T00:00:00.000Z',
          'completedAt': '2026-12-12T03:30:00.000Z',
          'cancelledAt': '2026-12-12T03:40:00.000Z',
          'venueConsent': 'pending',
          'venueConsentExpiresAt': '2026-12-04T00:00:00.000Z',
          'venueManagerId': 'ctr_manager',
        }),
      );
      expect(d.summary.status, EventStatus.completed);
      expect(d.summary.hostName, 'Nhiếp ảnh gia');
      expect(d.summary.hostId, 'ctr_photographer');
      expect(d.summary.createdBy, 'ctr_photographer');
      expect(d.createdBy, 'ctr_photographer');
      expect(d.summary.createdAt, DateTime.utc(2026, 11, 30));
      expect(d.hostConsent, HostConsent.pending);
      expect(d.hostConsentExpiresAt, DateTime.utc(2026, 12, 3));
      expect(d.completedAt, DateTime.utc(2026, 12, 12, 3, 30));
      expect(d.venueConsent, HostConsent.pending);
      expect(d.venueConsentExpiresAt, DateTime.utc(2026, 12, 4));
      expect(d.summary.registeredCount, 3);
      expect(d.summary.heldCount, 1);
      expect(d.description, 'Mô tả');
      expect(d.hashtag, 'CtrPhoGo01');
      final s = eventSummaryFromJson(_conforms('EventSummary', _summaryOf(_open())));
      expect(s.hostName, 'Nhiếp ảnh gia');
      expect(s.hostId, 'ctr_photographer');
      expect(s.createdBy, 'ctr_photographer');
      expect(s.endsAt, DateTime.utc(2026, 12, 12, 3));
      expect(s.locationName, 'Hồ Gươm');
      expect(s.lat, 21.0245);
      expect(s.lng, 105.8412);
    });
  });
}
