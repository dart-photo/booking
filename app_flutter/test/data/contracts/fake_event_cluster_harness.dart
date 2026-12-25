// test/data/contracts/fake_event_cluster_harness.dart
//
// The in-memory fakes of the events cluster seeded with the contract world's
// `events` block, and a viewer model of what the server decides by caller
// (who reads a draft, who is in a chat, who may pin), so the same contract
// suites run against the Fake and the HTTP adapters.
import 'dart:async';

import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/events/event_chat.dart';
import 'package:photobooking/data/events/event_chat_repository.dart';
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_registration.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/events/event_timeline_repository.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/core/payments.dart';

import 'contract_world.dart';
import 'event_chat_contract.dart';
import 'event_contract.dart';
import 'event_timeline_contract.dart';

const _image = PickedImage(path: '/tmp/sample.jpg', name: 'sample.jpg');

/// The fakes of the cluster with the world's four events, their tickets, the
/// chats' members and the completed event's timeline.
class _Cluster {
  _Cluster(this.w) {
    final now = DateTime.now().toUtc();
    DateTime at(Duration d) => now.add(d);
    EventTicketSnapshot snap(WorldEvent e, DateTime start, DateTime end) =>
        EventTicketSnapshot(
          title: e.title,
          type: EventType.fromCode(e.type),
          startsAt: start,
          endsAt: end,
          locationName: e.locationName,
          lat: e.lat,
          lng: e.lng,
        );

    final open = w.open;
    final openStart = at(Duration(days: open.startsInDays!));
    events.putEvent(
      _detail(
        id: open.id,
        title: open.title,
        description: open.description,
        hashtag: open.hashtag,
        type: EventType.fromCode(open.type),
        host: w.host,
        createdBy: w.host,
        start: openStart,
        end: openStart.add(const Duration(hours: 3)),
        price: 0,
        capacity: open.capacity!,
        registered: 1,
        status: EventStatus.open,
        place: open,
        chatId: 'event_${open.id}',
      ),
    );
    events.putRegistration(
      _ticket(
        open.registration!['id'] as String,
        open.id,
        w.customer,
        EventRegistrationState.paid,
        0,
        snap(open, openStart, openStart.add(const Duration(hours: 3))),
        code: open.registration!['ticketCode'] as String,
      ),
    );

    final paid = w.paid;
    final paidStart = at(Duration(days: paid.startsInDays!));
    events.putEvent(
      _detail(
        id: paid.id,
        title: paid.title,
        description: paid.description,
        hashtag: paid.hashtag,
        type: EventType.fromCode(paid.type),
        host: w.host,
        createdBy: w.host,
        start: paidStart,
        end: paidStart.add(const Duration(hours: 3)),
        price: paid.price!,
        capacity: paid.capacity!,
        held: 1,
        status: EventStatus.open,
        place: paid,
        chatId: 'event_${paid.id}',
      ),
    );
    final held = paid.held!;
    events.putRegistration(
      _ticket(
        held['registrationId'] as String,
        paid.id,
        held['userId'] as String,
        EventRegistrationState.held,
        paid.price!,
        snap(paid, paidStart, paidStart.add(const Duration(hours: 3))),
        code: held['ticketCode'] as String,
        paymentId: held['paymentId'] as String,
        holdExpiresAt: at(const Duration(minutes: 10)),
      ),
    );

    final draft = w.draftInvitation;
    final draftStart = at(Duration(days: draft.startsInDays!));
    events.putEvent(
      _detail(
        id: draft.id,
        title: draft.title,
        description: draft.description,
        hashtag: draft.hashtag,
        type: EventType.fromCode(draft.type),
        host: w.host,
        createdBy: w.staff,
        start: draftStart,
        end: draftStart.add(const Duration(hours: 3)),
        price: draft.price!,
        capacity: draft.capacity!,
        status: EventStatus.draft,
        place: draft,
        hostConsent: HostConsent.pending,
      ),
    );

    final done = w.completed;
    final doneStart = at(-Duration(hours: done.startedHoursAgo!));
    final doneEnd = at(-Duration(hours: done.endedHoursAgo!));
    events.putEvent(
      _detail(
        id: done.id,
        title: done.title,
        description: done.description,
        hashtag: done.hashtag,
        type: EventType.fromCode(done.type),
        host: w.host,
        createdBy: w.host,
        start: doneStart,
        end: doneEnd,
        price: done.price!,
        capacity: 20,
        registered: 1,
        status: EventStatus.completed,
        place: done,
        chatId: 'event_${done.id}',
        postCount: w.visiblePostIds.length,
        completedAt: doneEnd,
      ),
    );
    events.putRegistration(
      _ticket(
        done.registration!['id'] as String,
        done.id,
        w.customer,
        EventRegistrationState.paid,
        done.price!,
        snap(done, doneStart, doneEnd),
        code: done.registration!['ticketCode'] as String,
        paymentId: done.registration!['paymentId'] as String,
        contactEligible: true,
      ),
    );

    // Members follow the paid tickets; the host moderates every published chat.
    for (final id in [open.id, paid.id, done.id]) {
      members[id] = {w.host: GroupRole.moderator};
    }
    members[open.id]![w.customer] = GroupRole.member;
    members[done.id]![w.customer] = GroupRole.member;
    messages[open.id] = [];

    for (final (key, status) in [
      ('visible', TimelineStatus.visible),
      ('pending', TimelineStatus.pending),
    ]) {
      timeline.put(done.id, [
        ...timeline.itemsOf(done.id),
        for (final p in (done.timeline![key] as List).cast<Map<String, dynamic>>())
          TimelineItem(
            postId: p['postId'] as String,
            authorId: w.authorOf(p['author'] as String),
            authorName: p['author'] as String,
            imageUrl: 'https://storage.test/${p['postId']}.jpg',
            status: status,
            isHost: p['author'] == 'host',
            addedAt: now.subtract(Duration(hours: p['hoursAgo'] as int)),
          ),
      ]);
    }
  }

  final EventWorld w;
  final events = FakeEventRepository();
  final timeline = FakeEventTimelineRepository();

  /// Chat members by event id (uid to role), messages and the newest pin.
  final Map<String, Map<String, GroupRole>> members = {};
  final Map<String, List<ChatMessage>> messages = {};
  final Map<String, PinnedMessage> pins = {};
  final chatChanges = StreamController<void>.broadcast();

  EventDetail? detail(String id) => events.event(id);

  /// Keeps what the server keeps when a post lands: the visible count.
  void countPost(String eventId) {
    final d = events.event(eventId);
    if (d == null) return;
    events.putEvent(_copy(d, postCount: d.postCount + 1));
  }
}

enum EventRegistrationState {
  held(RegistrationStatus.held),
  paid(RegistrationStatus.paid);

  const EventRegistrationState(this.status);
  final RegistrationStatus status;
}

EventRegistration _ticket(
  String id,
  String eventId,
  String userId,
  EventRegistrationState state,
  int amount,
  EventTicketSnapshot event, {
  required String code,
  String? paymentId,
  DateTime? holdExpiresAt,
  bool contactEligible = false,
}) => EventRegistration(
  id: id,
  eventId: eventId,
  userId: userId,
  userName: 'Khách $userId',
  ticketCode: state == EventRegistrationState.paid ? code : '',
  quantity: 1,
  amount: amount,
  status: state.status,
  paymentId: paymentId,
  holdExpiresAt: holdExpiresAt,
  contactEligible: contactEligible,
  event: event,
  createdAt: DateTime.now().toUtc().subtract(const Duration(days: 2)),
);

EventDetail _detail({
  required String id,
  required String title,
  required String description,
  required String hashtag,
  required EventType type,
  required String host,
  required String createdBy,
  required DateTime start,
  required DateTime end,
  required int price,
  required int capacity,
  required EventStatus status,
  required WorldEvent place,
  int registered = 0,
  int held = 0,
  String? chatId,
  int postCount = 0,
  DateTime? completedAt,
  HostConsent hostConsent = HostConsent.notRequired,
  DateTime? deadline,
}) {
  final now = DateTime.now().toUtc();
  return EventDetail(
    summary: EventSummary(
      id: id,
      title: title,
      hostName: 'Chủ sự kiện',
      hostVerified: true,
      hostId: host,
      createdBy: createdBy,
      type: type,
      startsAt: start,
      endsAt: end,
      locationName: place.locationName,
      lat: place.lat,
      lng: place.lng,
      priceVnd: price,
      capacity: capacity,
      registeredCount: registered,
      heldCount: held,
      status: status,
      createdAt: now.subtract(const Duration(days: 30)),
    ),
    description: description,
    hashtag: hashtag,
    endsAt: end,
    registrationDeadline: deadline ?? start.subtract(const Duration(hours: 12)),
    createdBy: createdBy,
    meetingPoint: place.location['meetingPoint'] as String?,
    chatId: chatId,
    postCount: postCount,
    completedAt: completedAt,
    hostConsent: hostConsent,
    hostConsentExpiresAt: hostConsent == HostConsent.pending
        ? now.add(const Duration(hours: 24))
        : null,
  );
}

/// The same event with another status, chat id or post count.
EventDetail _copy(
  EventDetail d, {
  EventStatus? status,
  String? chatId,
  int? postCount,
}) {
  final s = d.summary;
  return EventDetail(
    summary: EventSummary(
      id: s.id,
      title: s.title,
      hostName: s.hostName,
      hostVerified: s.hostVerified,
      hostType: s.hostType,
      hostId: s.hostId,
      createdBy: s.createdBy,
      type: s.type,
      startsAt: s.startsAt,
      endsAt: s.endsAt,
      hasSchedule: s.hasSchedule,
      locationName: s.locationName,
      lat: s.lat,
      lng: s.lng,
      priceVnd: s.priceVnd,
      capacity: s.capacity,
      registeredCount: s.registeredCount,
      heldCount: s.heldCount,
      status: status ?? s.status,
      createdAt: s.createdAt,
      coverUrl: s.coverUrl,
    ),
    description: d.description,
    hashtag: d.hashtag,
    endsAt: d.endsAt,
    registrationDeadline: d.registrationDeadline,
    createdBy: d.createdBy,
    meetingPoint: d.meetingPoint,
    chatId: chatId ?? d.chatId,
    postCount: postCount ?? d.postCount,
    completedAt: d.completedAt,
    hostConsent: d.hostConsent,
    hostConsentExpiresAt: d.hostConsentExpiresAt,
    coverPath: d.coverPath,
    venue: d.venue,
  );
}

// ---- events --------------------------------------------------------------

EventHarness fakeEventHarness(EventWorld w) {
  final c = _Cluster(w);
  return EventHarness(
    as: (uid) => _EventViewer(c, uid),
    pay: (uid, paymentId) async {
      c.events.gatewayPaid.add(paymentId);
    },
    image: _image,
  );
}

/// The checks the server makes on the event calls, over [FakeEventRepository]:
/// a draft is the managers' alone, saving makes a draft, publishing opens it.
class _EventViewer implements EventRepository {
  _EventViewer(this._c, this._uid);
  final _Cluster _c;
  final String _uid;

  FakeEventRepository get _f => _c.events;

  /// Runs [call] as this viewer: the fake reads its signed-in user when a
  /// call starts or a stream is first listened to.
  T _as<T>(T Function() call) {
    _f.uid = _uid;
    return call();
  }

  bool _mayRead(EventDetail e) =>
      e.summary.status != EventStatus.draft ||
      e.createdBy == _uid ||
      e.summary.hostId == _uid;

  @override
  Future<EventPage> list({
    EventType? type,
    bool freeOnly = false,
    required DateTime from,
    String? cursor,
    int limit = 20,
  }) => _as(
    () => _f.list(
      type: type,
      freeOnly: freeOnly,
      from: from,
      cursor: cursor,
      limit: limit,
    ),
  );

  @override
  Stream<EventDetail?> watchEvent(String eventId) => _f
      .watchEvent(eventId)
      .map((e) => e != null && _mayRead(e) ? e : null);

  @override
  Stream<List<EventSummary>> watchMine() => _as(_f.watchMine);

  @override
  Stream<List<EventDetail>> watchHostInvitations() =>
      _as(_f.watchHostInvitations);

  @override
  Stream<List<EventDetail>> watchVenueRequests(String spotId) =>
      _as(() => _f.watchVenueRequests(spotId));

  @override
  Stream<EventRegistration?> watchMyRegistration(String eventId) =>
      _as(() => _f.watchMyRegistration(eventId));

  @override
  Stream<List<EventRegistration>> watchMyTickets() => _as(_f.watchMyTickets);

  @override
  Stream<List<EventRegistration>> watchRegistrations(String eventId) =>
      _as(() => _f.watchRegistrations(eventId));

  @override
  Stream<List<EventRegistration>> watchEntryRegistrations(
    String eventId, {
    String? day,
    String? fromDay,
  }) => _as(
    () => _f.watchEntryRegistrations(eventId, day: day, fromDay: fromDay),
  );

  @override
  Stream<BookingContactSnapshot?> watchRegistrationContact(
    String eventId,
    String registrationId,
  ) => _as(() => _f.watchRegistrationContact(eventId, registrationId));

  @override
  Future<({String eventId, String hashtag})> saveDraft(EventDraft draft) async {
    final saved = await _as(() => _f.saveDraft(draft));
    final start = draft.startsAt ?? DateTime.now().toUtc();
    final place = draft.place;
    _f.putEvent(
      EventDetail(
        summary: EventSummary(
          id: saved.eventId,
          title: draft.title ?? '',
          hostName: 'Chủ sự kiện',
          hostVerified: true,
          hostId: _uid,
          createdBy: _uid,
          type: draft.type ?? EventType.other,
          startsAt: start,
          endsAt: draft.endsAt,
          locationName: place?.name,
          lat: place?.lat,
          lng: place?.lng,
          priceVnd: draft.priceVnd ?? 0,
          capacity: draft.capacity ?? 0,
          registeredCount: 0,
          heldCount: 0,
          status: EventStatus.draft,
          createdAt: DateTime.now().toUtc(),
          coverUrl: draft.coverUrl,
        ),
        description: draft.description ?? '',
        hashtag: saved.hashtag,
        endsAt: draft.endsAt ?? start,
        registrationDeadline:
            draft.registrationDeadline ?? start.subtract(const Duration(hours: 12)),
        createdBy: _uid,
        meetingPoint: place?.meetingPoint,
        coverPath: draft.coverPath,
        venue: draft.venue,
      ),
    );
    return saved;
  }

  @override
  Future<void> publish(String eventId) async {
    await _as(() => _f.publish(eventId));
    final e = _f.event(eventId);
    if (e == null) throw const EventError('not_found');
    if (e.createdBy != _uid) throw const EventError('permission_denied');
    _f.putEvent(_copy(e, status: EventStatus.open, chatId: 'event_$eventId'));
    _c.members[eventId] = {_uid: GroupRole.moderator};
  }

  @override
  Future<void> cancelEvent(String eventId) =>
      _as(() => _f.cancelEvent(eventId));

  @override
  Future<void> respondToHostConsent(String eventId, {required bool accept}) =>
      _as(() => _f.respondToHostConsent(eventId, accept: accept));

  @override
  Future<RegisterOutcome> register(
    String eventId, {
    required int quantity,
    required String name,
    PayMethod? method,
  }) async {
    final out = await _as(
      () => _f.register(eventId, quantity: quantity, name: name, method: method),
    );
    // A paid ticket (the free one is paid at once) joins the group chat.
    if (out.status == RegistrationStatus.paid) {
      _c.members.putIfAbsent(eventId, () => {})[_uid] = GroupRole.member;
    }
    return out;
  }

  @override
  Future<({RegistrationStatus status, int? refundPercent})> cancelRegistration(
    String eventId,
    String registrationId,
  ) => _as(() => _f.cancelRegistration(eventId, registrationId));

  @override
  Future<RegisterOutcome> registerEntry({
    required String eventId,
    required String visitDay,
    required List<EntryItem> items,
    required String name,
    PayMethod? method,
  }) => _as(
    () => _f.registerEntry(
      eventId: eventId,
      visitDay: visitDay,
      items: items,
      name: name,
      method: method,
    ),
  );

  @override
  Future<String> saveEntryDraft(EntryEventDraft draft) =>
      _as(() => _f.saveEntryDraft(draft));

  @override
  Future<void> updateEntryEvent(String eventId, EntryEventDraft draft) =>
      _as(() => _f.updateEntryEvent(eventId, draft));

  @override
  Future<void> respondVenueConsent(
    String eventId, {
    required bool accept,
    int? venueFeePerGuest,
  }) => _as(
    () => _f.respondVenueConsent(
      eventId,
      accept: accept,
      venueFeePerGuest: venueFeePerGuest,
    ),
  );

  @override
  Future<({bool paid, RegistrationStatus status})> checkTicketPayment(
    String eventId,
    String registrationId,
  ) => _as(() => _f.checkTicketPayment(eventId, registrationId));

  @override
  Future<({String name, int quantity})> checkIn(
    String eventId,
    String ticketCode,
  ) => _as(() => _f.checkIn(eventId, ticketCode));

  @override
  Future<String> uploadCover(String eventId, PickedImage image) =>
      _as(() => _f.uploadCover(eventId, image));

  @override
  String? coverPathOf(String url) => _f.coverPathOf(url);

  @override
  Future<void> deleteCover(String path) => _f.deleteCover(path);
}

// ---- chat ----------------------------------------------------------------

EventChatHarness fakeEventChatHarness(EventWorld w) {
  final c = _Cluster(w);
  return EventChatHarness(as: (uid) => _ChatViewer(c, uid));
}

/// A group chat as the server shows it: members only read and send, a
/// moderator announces and pins.
class _ChatViewer implements EventChatRepository {
  _ChatViewer(this._c, this._uid);
  final _Cluster _c;
  final String _uid;

  GroupRole? _role(String eventId) => _c.members[eventId]?[_uid];

  void _requireMember(String eventId) {
    if (_role(eventId) == null) {
      throw const ChatException(ChatErrorCode.permissionDenied);
    }
  }

  Stream<T> _watch<T>(T Function() read) {
    late final StreamController<T> controller;
    StreamSubscription<void>? sub;
    controller = StreamController<T>(
      onListen: () {
        controller.add(read());
        sub = _c.chatChanges.stream.listen((_) => controller.add(read()));
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  void _land(String eventId, ChatMessage m) {
    _c.messages.putIfAbsent(eventId, () => []).add(m);
    _c.chatChanges.add(null);
  }

  @override
  Stream<GroupChatThread?> watchChat(String eventId) => _watch(() {
    final e = _c.detail(eventId);
    final members = _c.members[eventId];
    if (e == null || members == null || _role(eventId) == null) return null;
    return GroupChatThread(
      id: 'event_$eventId',
      eventId: eventId,
      title: e.summary.title,
      memberCount: members.length,
      moderators: [
        for (final m in members.entries)
          if (m.value == GroupRole.moderator) m.key,
      ],
    );
  });

  @override
  Stream<GroupMemberState?> watchMe(String eventId) => _watch(() {
    final role = _role(eventId);
    return role == null ? null : GroupMemberState(role: role);
  });

  @override
  Stream<List<GroupMember>> watchMembers(String eventId) => _watch(() => [
    if (_role(eventId) != null)
      for (final m in _c.members[eventId]!.entries)
        GroupMember(uid: m.key, name: 'Khách ${m.key}', role: m.value),
  ]);

  @override
  Stream<List<ChatMessage>> watchMessages(String eventId, {int limit = 50}) =>
      _watch(() {
        if (_role(eventId) == null) return const <ChatMessage>[];
        final all = _c.messages[eventId] ?? const <ChatMessage>[];
        return all.length <= limit ? [...all] : all.sublist(all.length - limit);
      });

  @override
  Future<List<ChatMessage>> olderMessages(
    String eventId, {
    required DateTime before,
    int limit = 50,
  }) async => const [];

  @override
  Stream<PinnedMessage?> watchLatestPin(String eventId) =>
      _watch(() => _role(eventId) == null ? null : _c.pins[eventId]);

  @override
  Future<void> sendText(
    String eventId,
    String text, {
    required String clientId,
  }) async {
    _requireMember(eventId);
    _land(
      eventId,
      ChatMessage(
        id: clientId,
        senderId: _uid,
        type: MessageType.text,
        body: text,
        createdAt: DateTime.now().toUtc(),
        senderName: 'Khách $_uid',
      ),
    );
  }

  @override
  Future<void> sendImage(
    String eventId,
    PickedImage image, {
    required String clientId,
  }) async => _requireMember(eventId);

  @override
  Future<void> sendLocation(
    String eventId,
    ({double lat, double lng}) point, {
    required String clientId,
  }) async {
    _requireMember(eventId);
    _land(
      eventId,
      ChatMessage(
        id: clientId,
        senderId: _uid,
        type: MessageType.location,
        point: point,
        createdAt: DateTime.now().toUtc(),
        senderName: 'Khách $_uid',
      ),
    );
  }

  @override
  Future<void> moderate(String eventId, ChatModeration action) async {
    if (_role(eventId) != GroupRole.moderator) {
      throw const ChatException(ChatErrorCode.permissionDenied);
    }
    if (action case PinMessage(:final messageId)) {
      final m = (_c.messages[eventId] ?? const <ChatMessage>[])
          .where((x) => x.id == messageId)
          .firstOrNull;
      if (m == null) throw const ChatException(ChatErrorCode.notFound);
      _c.pins[eventId] = PinnedMessage(
        messageId: m.id,
        body: m.body ?? '',
        senderName: m.senderName ?? '',
        pinnedAt: DateTime.now().toUtc(),
      );
      _c.chatChanges.add(null);
    }
  }

  @override
  Future<void> announce(
    String eventId,
    String text, {
    required String clientId,
  }) async {
    if (_role(eventId) != GroupRole.moderator) {
      throw const ChatException(ChatErrorCode.permissionDenied);
    }
    final now = DateTime.now().toUtc();
    _land(
      eventId,
      ChatMessage(
        id: clientId,
        senderId: _uid,
        type: MessageType.text,
        body: text,
        createdAt: now,
        senderName: 'Khách $_uid',
      ),
    );
    _c.pins[eventId] = PinnedMessage(
      messageId: clientId,
      body: text,
      senderName: 'Khách $_uid',
      pinnedAt: now,
    );
    _c.chatChanges.add(null);
  }

  @override
  Future<void> markRead(String eventId) async {}

  @override
  Future<String> imageUrl(String imagePath) async =>
      'https://storage.test/$imagePath';
}

// ---- timeline ------------------------------------------------------------

EventTimelineHarness fakeEventTimelineHarness(EventWorld w) {
  final c = _Cluster(w);
  return EventTimelineHarness(
    timeline: (uid) => _TimelineViewer(c, uid),
    events: (uid) => _EventViewer(c, uid),
    image: _image,
  );
}

/// An attendee's share is visible at once and counted on the event; every
/// viewer reads the visible rows.
class _TimelineViewer implements EventTimelineRepository {
  _TimelineViewer(this._c, this._uid);
  final _Cluster _c;
  final String _uid;

  FakeEventTimelineRepository get _t => _c.timeline;

  @override
  Future<TimelinePage> page(
    String eventId, {
    TimelineStatus status = TimelineStatus.visible,
    String? cursor,
    int limit = 20,
  }) => _t.page(eventId, status: status, cursor: cursor, limit: limit);

  @override
  Stream<int> watchPendingCount(String eventId) =>
      _t.watchPendingCount(eventId);

  @override
  Future<String> share(
    String eventId, {
    required List<PickedImage> images,
    required String caption,
  }) async {
    _t
      ..authorId = _uid
      ..authorName = 'Khách $_uid';
    final id = await _t.share(eventId, images: images, caption: caption);
    _c.countPost(eventId);
    return id;
  }

  @override
  Future<void> moderate(String eventId, String postId, TimelineAction action) =>
      _t.moderate(eventId, postId, action);
}
