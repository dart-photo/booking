// lib/data/events/http_event_repository.dart
import 'dart:async';
import 'dart:io' show SocketException;

import 'package:photobooking/core/payments.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/chat/chat_wire.dart' show listFromJson;
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_registration.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/event_topics.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/upload_rejected.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';

/// `EventRepository` over the booking-be API (#56): an event, a list or a
/// registration lives on the topics of [EventTopics]; an event says "something
/// changed" and the read is fetched again (every page, following `next`).
/// Failures leave as [EventError] with the server's `code`.
///
/// The cover is a file id both ways: [uploadCover] remembers `url -> fileId`
/// and [saveDraft] sends that id as `coverPath`.
class HttpEventRepository implements EventRepository {
  HttpEventRepository({
    required this.api,
    required this.uploader,
    this.uid,
    this.channel,
  });

  final ApiClient api;
  final MediaUploader uploader;
  final String? uid;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  /// Cover URL -> file id, so [saveDraft] can send `coverPath`.
  final Map<String, String> _coverIds = {};

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw switch (e.code) {
        ApiException.network => const EventError('network'),
        ApiException.malformed => const EventError('unknown'),
        final code => EventError(code, field: e.field),
      };
    } on EventError {
      rethrow;
    } on UploadRejected {
      rethrow; // be#84: the screen explains the refusal
    } on TimeoutException {
      throw const EventError('network');
    } on SocketException {
      throw const EventError('network');
    } on Object {
      throw const EventError('unknown');
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  /// Every row of a paged list, following `next` until it is exhausted, in the
  /// largest pages the server allows (100) so a long list costs few requests.
  Future<List<T>> _all<T>(
    String path,
    T Function(Object?) parse, {
    Map<String, String> query = const {},
  }) async {
    final out = <T>[];
    String? after;
    final seen = <String>{};
    do {
      final page = _object(
        await api.get(
          path,
          query: {...query, 'limit': '100', 'after': ?after},
        ),
      );
      out.addAll(listFromJson(page['items'], parse));
      final next = page['next'];
      after = next is String && next.isNotEmpty && seen.add(next) ? next : null;
    } while (after != null);
    return out;
  }

  Stream<T> _watch<T>(List<String> topics, Future<T> Function() read) =>
      watchQuery(
        topics: topics,
        channel: channel,
        fetch: () => _guard(read),
      );

  // ---- reads --------------------------------------------------------------

  @override
  Future<EventPage> list({
    EventType? type,
    bool freeOnly = false,
    required DateTime from,
    String? cursor,
    int limit = 20,
  }) => _guard(() async {
    final json = await api.get(
      ApiPaths.eventsUpcoming,
      query: {
        'type': ?type?.code,
        if (freeOnly) 'freeOnly': 'true',
        'from': from.toUtc().toIso8601String(),
        'after': ?cursor,
        'limit': '$limit',
      },
    );
    return eventPageFromJson(json);
  });

  @override
  Stream<EventDetail?> watchEvent(String eventId) => _watch(
    [EventTopics.event(eventId), EventTopics.seats(eventId)],
    () async {
      try {
        return eventDetailFromJson(await api.get(ApiPaths.event(eventId)));
      } on ApiException catch (e) {
        if (e.code == 'not_found' || e.code == 'permission_denied') return null;
        rethrow;
      }
    },
  );

  @override
  Stream<List<EventSummary>> watchMine() {
    final uid = this.uid;
    if (uid == null) return Stream.value(const []);
    return _watch(
      [EventTopics.events(uid)],
      () => _all(ApiPaths.myEvents, eventSummaryFromJson),
    );
  }

  @override
  Stream<List<EventDetail>> watchHostInvitations() {
    final uid = this.uid;
    if (uid == null) return Stream.value(const []);
    return _watch(
      [EventTopics.invitations(uid)],
      () => _all(ApiPaths.myEventInvitations, eventDetailFromJson),
    );
  }

  @override
  Stream<List<EventDetail>> watchVenueRequests(String spotId) => _watch(
    [EventTopics.venueRequests(spotId)],
    () => _all(
      ApiPaths.venueRequests,
      eventDetailFromJson,
      query: {'spotId': spotId},
    ),
  );

  @override
  Stream<EventRegistration?> watchMyRegistration(String eventId) {
    final uid = this.uid;
    if (uid == null) return Stream.value(null);
    return _watch([EventTopics.tickets(uid)], () async {
      final reg = _object(
        await api.get(ApiPaths.eventMyRegistration(eventId)),
      )['registration'];
      return reg == null ? null : eventRegistrationFromJson(reg);
    });
  }

  @override
  Stream<List<EventRegistration>> watchMyTickets() {
    final uid = this.uid;
    if (uid == null) return Stream.value(const []);
    return _watch(
      [EventTopics.tickets(uid)],
      () => _all(ApiPaths.myTickets, eventRegistrationFromJson),
    );
  }

  @override
  Stream<List<EventRegistration>> watchRegistrations(String eventId) => _watch(
    [EventTopics.registrations(eventId)],
    () => _all(ApiPaths.eventRegistrations(eventId), eventRegistrationFromJson),
  );

  @override
  Stream<List<EventRegistration>> watchEntryRegistrations(
    String eventId, {
    String? day,
    String? fromDay,
  }) => _watch(
    [EventTopics.registrations(eventId)],
    () => _all(
      ApiPaths.eventRegistrations(eventId),
      eventRegistrationFromJson,
      query: {'visitDay': ?day, 'fromDay': ?fromDay},
    ),
  );

  @override
  Stream<BookingContactSnapshot?> watchRegistrationContact(
    String eventId,
    String registrationId,
  ) => _watch([EventTopics.registrations(eventId)], () async {
    try {
      final contact = _object(
        await api.get(ApiPaths.eventRegistrationContact(eventId, registrationId)),
      )['contact'];
      return contact == null ? null : bookingContactFromJson(contact);
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  });

  // ---- writes -------------------------------------------------------------

  @override
  Future<({String eventId, String hashtag})> saveDraft(EventDraft draft) =>
      _guard(() async {
        final body = eventDraftToWire(draft);
        final url = draft.coverUrl;
        if (url != null && draft.coverPath == null) {
          final id = _coverIds[url];
          if (id != null) body['coverPath'] = id;
        }
        final res = _object(
          await api.post(ApiPaths.eventDrafts, body, idempotencyKey: newUlid()),
        );
        final id = res['eventId'];
        final tag = res['hashtag'];
        if (id is! String || tag is! String) {
          throw const ApiException(200, ApiException.malformed);
        }
        return (eventId: id, hashtag: tag);
      });

  @override
  Future<void> publish(String eventId) => _guard(() async {
    await api.post(ApiPaths.eventPublish(eventId), const {});
  });

  @override
  Future<void> cancelEvent(String eventId) => _guard(() async {
    await api.post(
      ApiPaths.eventCancel(eventId),
      const {},
      idempotencyKey: newUlid(),
    );
  });

  @override
  Future<void> respondToHostConsent(String eventId, {required bool accept}) =>
      _guard(() async {
        await api.post(ApiPaths.eventHostConsent(eventId), {'accept': accept});
      });

  RegisterOutcome _outcome(Object? json) {
    final m = _object(json);
    final id = m['registrationId'];
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    final hold = m['holdExpiresAt'];
    final paymentId = m['paymentId'];
    return RegisterOutcome(
      registrationId: id,
      status: RegistrationStatus.fromCode(m['status'] as String?),
      paymentId: paymentId is String ? paymentId : null,
      instructions: paymentInstructionsFrom(m['instructions']),
      holdExpiresAt: hold is String ? DateTime.tryParse(hold)?.toUtc() : null,
    );
  }

  @override
  Future<RegisterOutcome> register(
    String eventId, {
    required int quantity,
    required String name,
    PayMethod? method,
  }) => _guard(
    () async => _outcome(
      await api.post(
        ApiPaths.eventRegistrations(eventId),
        {'quantity': quantity, 'name': name, 'method': ?method?.code},
        idempotencyKey: newUlid(),
      ),
    ),
  );

  @override
  Future<({RegistrationStatus status, int? refundPercent})> cancelRegistration(
    String eventId,
    String registrationId,
  ) => _guard(() async {
    final m = _object(
      await api.post(
        ApiPaths.eventRegistrationCancel(eventId, registrationId),
        const {},
        idempotencyKey: newUlid(),
      ),
    );
    final pct = m['refundPercent'];
    return (
      status: RegistrationStatus.fromCode(m['status'] as String?),
      refundPercent: pct is num ? pct.toInt() : null,
    );
  });

  /// The contract requires `method` for an entry order; the port leaves it
  /// optional, so a missing one is the bank QR (the default of the screens).
  @override
  Future<RegisterOutcome> registerEntry({
    required String eventId,
    required String visitDay,
    required List<EntryItem> items,
    required String name,
    PayMethod? method,
  }) => _guard(
    () async => _outcome(
      await api.post(
        ApiPaths.entryEventRegistrations(eventId),
        {
          'visitDay': visitDay,
          'items': [for (final i in items) i.toCallable()],
          'name': name,
          'method': (method ?? PayMethod.bankQr).code,
        },
        idempotencyKey: newUlid(),
      ),
    ),
  );

  @override
  Future<String> saveEntryDraft(EntryEventDraft draft) => _guard(() async {
    final res = _object(
      await api.post(
        ApiPaths.eventDrafts,
        entryEventDraftToWire(draft),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['eventId'];
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    return id;
  });

  @override
  Future<void> updateEntryEvent(String eventId, EntryEventDraft draft) =>
      _guard(() async {
        await api.patch(ApiPaths.event(eventId), entryEventUpdateToWire(draft));
      });

  @override
  Future<void> respondVenueConsent(
    String eventId, {
    required bool accept,
    int? venueFeePerGuest,
  }) => _guard(() async {
    await api.post(ApiPaths.eventVenueConsent(eventId), {
      'accept': accept,
      if (accept) 'venueFeePerGuest': ?venueFeePerGuest,
    });
  });

  @override
  Future<({bool paid, RegistrationStatus status})> checkTicketPayment(
    String eventId,
    String registrationId,
  ) => _guard(() async {
    final m = _object(
      await api.post(
        ApiPaths.eventRegistrationCheckPayment(eventId, registrationId),
        const {},
      ),
    );
    return (
      paid: m['paid'] == true,
      status: RegistrationStatus.fromCode(m['status'] as String?),
    );
  });

  @override
  Future<({String name, int quantity})> checkIn(
    String eventId,
    String ticketCode,
  ) => _guard(() async {
    final m = _object(
      await api.post(ApiPaths.eventCheckIn(eventId), {'ticketCode': ticketCode}),
    );
    final name = m['name'];
    final qty = m['quantity'];
    if (name is! String || qty is! num) {
      throw const ApiException(200, ApiException.malformed);
    }
    return (name: name, quantity: qty.toInt());
  });

  // ---- cover --------------------------------------------------------------

  @override
  Future<String> uploadCover(String eventId, PickedImage image) =>
      _guard(() async {
        final me = uid;
        if (me == null) throw const EventError('permission_denied');
        final done = await uploader
            .upload(
              image,
              storagePath: 'eventCovers/$me/$eventId/${newUlid()}.jpg',
              purpose: ImagePurpose.share,
            )
            .lastWhere((e) => e.isDone);
        final media = done.media!;
        final fileId = media.fileId;
        if (fileId == null) throw const EventError('unknown');
        _coverIds[media.url] = fileId;
        return media.url;
      });

  @override
  String? coverPathOf(String url) => _coverIds[url];

  @override
  Future<void> deleteCover(String path) async {
    try {
      await api.delete(ApiPaths.file(path));
    } catch (_) {
      // An orphan file stays behind; nothing depends on it.
    }
  }
}
