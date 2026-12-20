// test/data/contracts/selfhosted_contracts_test.dart
@Tags(['selfhosted'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/addons/http_addon_repository.dart';
import 'package:photobooking/data/booking/http_booking_repository.dart';
import 'package:photobooking/data/collab/http_collab_repository.dart';
import 'package:photobooking/data/organizer/http_organizer_repository.dart';
import 'package:photobooking/data/recruit/http_recruit_repository.dart';
import 'package:photobooking/data/studio/http_studio_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/passes/http_pass_repository.dart';
import 'package:photobooking/data/photographer/http_availability_repository.dart';
import 'package:photobooking/data/pricing/http_price_rule_repository.dart';
import 'package:photobooking/data/account/http_account_repository.dart';
import 'package:photobooking/data/album/http_album_repository.dart';
import 'package:photobooking/data/award/http_award_repository.dart';
import 'package:photobooking/data/badges/http_badge_repository.dart';
import 'package:photobooking/data/chat/http_chat_repository.dart';
import 'package:photobooking/data/checkins/http_checkin_repository.dart';
import 'package:photobooking/data/delivery/http_delivery_repository.dart';
import 'package:photobooking/data/disputes/http_dispute_repository.dart';
import 'package:photobooking/data/events/http_event_chat_repository.dart';
import 'package:photobooking/data/events/http_event_repository.dart';
import 'package:photobooking/data/events/http_event_timeline_repository.dart';
import 'package:photobooking/data/instant/http_instant_repository.dart';
import 'package:photobooking/data/jobs/http_job_repository.dart';
import 'package:photobooking/data/payments/http_payments_repository.dart';
import 'package:photobooking/data/media/http_media_uploader.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/review/http_review_repository.dart';
import 'package:photobooking/data/support/http_support_repository.dart';
import 'package:photobooking/data/money/http_normalisation_repository.dart';
import 'package:photobooking/data/notifications/http_notification_prefs_repository.dart';
import 'package:photobooking/data/notifications/http_notification_repository.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/content/http_post_engagement_repository.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/http_saved_follow_repository.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/contact/http_contact_link_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/photographer/http_photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/http_provider_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';
import 'package:photobooking/data/safety/http_safety_repository.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/user/http_user_contact_repository.dart';
import 'package:photobooking/data/user/http_user_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/viewpoints/http_staff_viewpoints_repository.dart';
import 'package:photobooking/data/viewpoints/http_viewpoints_repository.dart';
import 'package:photobooking/data/viewpoints/viewpoint_cache.dart';

import 'package:photobooking/data/location/http_area_catalog_repository.dart';

import 'account_repository_contract.dart';
import 'area_contract.dart';
import 'addon_contract.dart';
import 'availability_contract.dart';
import 'booking_contract.dart';
import 'booking_contract_world.dart';
import 'collab_contract.dart';
import 'organizer_contract.dart';
import 'recruit_contract.dart';
import 'spot_schedule_contract.dart';
import 'studio_contract.dart';
import 'pass_contract.dart';
import 'price_rule_contract.dart';
import 'chat_contract.dart';
import 'checkin_contract.dart';
import 'content_world_contract.dart';
import 'contract_world.dart';
import 'contact_link_contract.dart';
import 'delivery_contract.dart';
import 'dispute_contract.dart';
import 'event_chat_contract.dart';
import 'event_contract.dart';
import 'event_timeline_contract.dart';
import 'instant_contract.dart';
import 'job_contract.dart';
import 'review_contract.dart';
import 'support_contract.dart';
import '../http/mock_api.dart' show FakeRealtimeChannel;
import 'emulator_token.dart';
import 'normalisation_contract.dart';
import 'notification_contract.dart';
import 'photographer_contact_contract.dart';
import 'provider_repository_contract.dart';
import 'safety_repository_contract.dart';
import 'user_contact_contract.dart';
import 'user_repository_contract.dart';
import 'viewpoints_contract.dart';

/// Needs the compose stack with AUTH_MODE=firebase-emulator and the contract
/// world seeded:
///   (booking-be checkout) docker compose up --build -d
///   docker compose run --rm api node dist/tools/seed-contract.js
///   (app_flutter) flutter test test/data/contracts/selfhosted_contracts_test.dart \
///     --tags selfhosted --dart-define=API_BASE_URL=http://localhost:8787
const _base = String.fromEnvironment('API_BASE_URL');
const _project = String.fromEnvironment(
  'API_PROJECT_ID',
  defaultValue: 'demo-nag',
);

var _n = 0;
String _freshUid() => 'ctr_${DateTime.now().microsecondsSinceEpoch}_${_n++}';

ApiClient _api(String uid) => ApiClient(
  baseUrl: Uri.parse(_base),
  tokens: StaticIdTokenSource(emulatorIdToken(uid, projectId: _project)),
);

/// A real 64x48 JPEG: the server watermarks the delivery samples, so the bytes
/// have to decode.
const _sampleJpeg =
    '/9j/4AAQSkZJRgABAQAASABIAAD/4QBMRXhpZgAATU0AKgAAAAgAAYdpAAQAAAABAAAAGgAAAAAAA6ABAAMAAAABAAEAAKACAAQAAAABAAAAQKADAAQAAAABAAAAMAAAAAD/7QA4UGhvdG9zaG9wIDMuMAA4QklNBAQAAAAAAAA4QklNBCUAAAAAABDUHYzZjwCyBOmACZjs+EJ+/8AAEQgAMABAAwEiAAIRAQMRAf/EAB8AAAEFAQEBAQEBAAAAAAAAAAABAgMEBQYHCAkKC//EALUQAAIBAwMCBAMFBQQEAAABfQECAwAEEQUSITFBBhNRYQcicRQygZGhCCNCscEVUtHwJDNicoIJChYXGBkaJSYnKCkqNDU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6g4SFhoeIiYqSk5SVlpeYmZqio6Slpqeoqaqys7S1tre4ubrCw8TFxsfIycrS09TV1tfY2drh4uPk5ebn6Onq8fLz9PX29/j5+v/EAB8BAAMBAQEBAQEBAQEAAAAAAAABAgMEBQYHCAkKC//EALURAAIBAgQEAwQHBQQEAAECdwABAgMRBAUhMQYSQVEHYXETIjKBCBRCkaGxwQkjM1LwFWJy0QoWJDThJfEXGBkaJicoKSo1Njc4OTpDREVGR0hJSlNUVVZXWFlaY2RlZmdoaWpzdHV2d3h5eoKDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uLj5OXm5+jp6vLz9PX29/j5+v/bAEMABAQEBAQEBgQEBgkGBgYJDAkJCQkMDwwMDAwMDxIPDw8PDw8SEhISEhISEhUVFRUVFRkZGRkZHBwcHBwcHBwcHP/bAEMBBAUFBwcHDAcHDB0UEBQdHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHR0dHf/dAAQABP/aAAwDAQACEQMRAD8A+IYLD2rYgsPatyCw6cVswWHtXXRZzYLMdtTDgsPatmCw9q24LD2rZgsPavaos+5wWY7amHBYe1bMFh7VuQWHtWxBYe1e1RZ9xgsx21MOCw9q2YLD2rcgsPatiCw9q9uiz7jBZjtqf//Q8KgsPatiCw9q3ILDpxWzBYe1bUWflmCzHbUw4LD2rYgsPatyCw9q2YLD2r2qLPuMFmO2phwWHTitmCw6cVtwWHtWzBYe1e3RZ9xgsx21MOCw9q2IbEKNzcAckmtyGxCjc3AHJJqjcZuT5UQxEP8Ax7/61eZxBxPhslw3taus38Merf6JdX+tkff5Zi5VGknof//RpQWHtWzBYe1bkFh04rYgsPanRZ/MOCzHbUxILDpxWxBYdOK3ILD2rZgsPavaos+4wWY7amHBYdOK2IbEKNzcAckmtuGxCjc3AHJJqlcZuT5UQxEP/Hvf6e1eZxBxPhslw3taus38Merf6JdX+tkfoGWYuVSSSZh3Gbk+VEMRD/x7/wCtUsFh7VuQWHtWzBYe1fy5j82xOZYmWLxcryf3JdEl0S/4L1P1fL8coRUYn//Z';

/// Hands the sample JPEG on as the compressed image of any purpose (the
/// compressor of the app is native). The uploader deletes the compressed file
/// when it is done, so every call makes a copy.
class _SampleJpegCompressor implements ImageCompressor {
  @override
  Future<CompressedImage> compress(
    PickedImage source,
    ImagePurpose purpose,
  ) async {
    final dir = await Directory.systemTemp.createTemp('delivery_upload_');
    final copy = await File(source.path).copy('${dir.path}/upload.jpg');
    return CompressedImage(
      path: copy.path,
      width: 64,
      height: 48,
      sizeBytes: copy.lengthSync(),
    );
  }
}

void main() {
  // Real sockets: no widget-test HTTP override in this file.
  HttpOverrides.global = null;
  final skip = _base.isEmpty
      ? 'needs the compose stack: --dart-define=API_BASE_URL=http://localhost:8787'
      : null;

  group('selfhosted', skip: skip, () {
    // be#66: the seeded catalogue answers the query table like the fake.
    areaCatalogContract(
      'HTTP',
      () async => HttpAreaCatalogRepository(_api(ContactWorld.load().customer)),
    );

    userRepositoryContract('HTTP', () async {
      final uid = _freshUid();
      return (repo: HttpUserRepository(api: _api(uid)), uid: uid);
    });

    userContactRepositoryContract('HTTP', () async {
      final uid = _freshUid();
      final api = _api(uid);
      await HttpUserRepository(api: api)
          .ensureProfile(AuthUser(uid: uid, displayName: 'Hợp đồng'));
      return (repo: HttpUserContactRepository(api: api), uid: uid);
    });

    photographerContactRepositoryContract('HTTP', () async {
      final uid = _freshUid();
      final api = _api(uid);
      final users = HttpUserRepository(api: api);
      await users.ensureProfile(
        AuthUser(uid: uid, displayName: 'Thợ hợp đồng'),
      );
      await users.setRole(uid, UserRole.photographer);
      return (repo: HttpPhotographerContactRepository(api: api), uid: uid);
    });

    contactLinkRepositoryContract(
      'HTTP',
      (world) async => HttpContactLinkRepository(api: _api(world.customer)),
    );

    accountRepositoryContract('HTTP', ({
      bool deadlinePassedOnRestore = false,
      bool limitExceededOnExport = false,
      List<DeletionBlocker>? blockers,
    }) async {
      final uid = _freshUid();
      final api = _api(uid);
      await HttpUserRepository(api: api)
          .ensureProfile(AuthUser(uid: uid, displayName: 'User Account'));
      return (repo: HttpAccountRepository(api: api), uid: uid);
    });

    providerRepositoryContract('HTTP', ({ProviderError? failWith}) async {
      final uid = _freshUid();
      final api = _api(uid);
      final users = HttpUserRepository(api: api);
      await users.ensureProfile(
        AuthUser(uid: uid, displayName: 'Thợ Provider'),
      );
      await users.setRole(uid, UserRole.photographer);
      return (repo: HttpProviderRepository(api: api), uid: uid);
    });

    safetyRepositoryContract('HTTP', ({SafetyError? nextError}) async {
      final uid = _freshUid();
      final api = _api(uid);
      await HttpUserRepository(api: api)
          .ensureProfile(AuthUser(uid: uid, displayName: 'User Safety'));
      return (
        repo: HttpSafetyRepository(api: api, currentUid: () => uid),
        uid: uid,
      );
    });

    // #52: the content block of the seeded world, read by the world customer.
    // Lists are fetched once (watchQuery's first value), so a quiet channel is enough.
    allContentContracts('HTTP', (world, {String? as}) async {
      final viewer = as ?? ContactWorld.load().customer;
      final api = _api(viewer);
      final channel = FakeRealtimeChannel();
      return (
        posts: HttpPostRepository(api),
        engagement: HttpPostEngagementRepository(api),
        albums: HttpAlbumRepository(api, channel: channel),
        awards: HttpAwardRepository(api, channel: channel),
        badges: HttpBadgeRepository(api, channel: channel),
        spots: HttpSpotRepository(api),
        photographers: HttpPhotographerRepository(api),
        saved: HttpSavedFollowRepository(
          api,
          photographers: HttpPhotographerRepository(api),
        ),
        viewer: viewer,
      );
    });

    // be#77/#81/#82/#83: viewpoints of the seeded world; the create and update
    // cases add rows (seed again for a clean run).
    viewpointsContract(
      'HTTP',
      publicAs: (uid) => HttpViewpointsRepository(
        api: _api(uid),
        cache: ViewpointDiskCache(
          Directory.systemTemp.createTempSync('vp_contract_'),
        ),
        channel: FakeRealtimeChannel(),
      ),
      staffAs: (uid) => HttpStaffViewpointsRepository(api: _api(uid)),
      customer: ContactWorld.load().customer,
    );

    // be#64: check-ins of the seeded content block; reads only.
    checkinRepositoryContract('HTTP', (uid) => HttpCheckinRepository(_api(uid)));

    // be#67: the checklist of a fresh user and proposals that do not exist;
    // reads only.
    normalisationRepositoryContract(
      'HTTP',
      (uid) async => HttpNormalisationRepository(
        _api(uid),
        channel: FakeRealtimeChannel(),
      ),
      uid: ContactWorld.load().customer,
    );

    // #58: the inbox and the chats of the seeded world. Each case reads the
    // server again (nothing is cached), so a quiet channel is enough. The
    // notification and chat cases change the world: seed it again to re-run.
    final chatWorld = ChatWorld.load();
    notificationRepositoryContract(
      'HTTP',
      (uid) async {
        final api = _api(uid);
        final channel = FakeRealtimeChannel();
        return NotificationHarness(
          notifications: HttpNotificationRepository(api, channel: channel),
          prefs: HttpNotificationPrefsRepository(api, channel: channel),
        );
      },
      uid: chatWorld.booking.customerId,
      chatIds: [
        for (final c in chatWorld.of(chatWorld.booking.customerId)) c.id,
      ],
    );

    // The chat cases mark the booking chat read, which reads its grouped
    // inbox row too: they run after the inbox cases.
    chatRepositoryContract(
      'HTTP',
      () async => ChatHarness(
        multiUser: true,
        as: (uid) => HttpChatRepository(
          api: _api(uid),
          uid: uid,
          mediaUploader: FakeMediaUploader(),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );

    // #54: the booking cluster. The booking cases move `ctr_b_requested`
    // along, hand the studio booking to a collaborator and scan the entry
    // pass: seed the world again to re-run. Bookings use the real realtime
    // channel (SSE), so "emits again" is the server's own push.
    // Each user gets a channel that drops its connection soon after its last
    // listener leaves; the group waits for that.
    tearDownAll(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    bookingRepositoryContract('HTTP', () async {
      // The world's customer has no phone yet, and booking needs one.
      final world = BookingContractWorld.load();
      await HttpUserContactRepository(api: _api(world.customer)).save(
        world.customer,
        phone: '+84903123999',
        allowZalo: true,
        allowWhatsApp: false,
      );
      return BookingHarness(
        as: (uid) {
          final channel = RealtimeChannel(
            baseUrl: Uri.parse(_base),
            tokens: StaticIdTokenSource(
              emulatorIdToken(uid, projectId: _project),
            ),
            idleGrace: const Duration(milliseconds: 200),
          );
          return HttpBookingRepository(_api(uid), channel: channel);
        },
      );
    });
    addonRepositoryContract(
      'HTTP',
      () async => AddonHarness(
        as: (uid) =>
            HttpAddonRepository(_api(uid), channel: FakeRealtimeChannel()),
      ),
    );
    priceRuleRepositoryContract(
      'HTTP',
      () async => PriceRuleHarness(
        as: (uid) =>
            HttpPriceRuleRepository(_api(uid), channel: FakeRealtimeChannel()),
      ),
    );
    availabilityRepositoryContract(
      'HTTP',
      () async => AvailabilityHarness(
        as: (uid) => HttpAvailabilityRepository(
          _api(uid),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );
    passRepositoryContract(
      'HTTP',
      () async => PassHarness(
        as: (uid) =>
            HttpPassRepository(_api(uid), channel: FakeRealtimeChannel()),
        gateOpenToday:
            dayKeyOf(vnToday(DateTime.now().toUtc())) ==
            BookingContractWorld.load().entry['visitDay'],
      ),
    );

    // #54 Task 20: studio, collab, recruit, organizer, spot schedules. The
    // invite, offer and apply cases change the world: seed it again to re-run.
    studioRepositoryContract(
      'HTTP',
      () async => StudioHarness(
        as: (uid) =>
            HttpStudioRepository(_api(uid), channel: FakeRealtimeChannel()),
      ),
    );
    collabRepositoryContract('HTTP', () async {
      final w = BookingContractWorld.load();
      final bookings = BookingHarness(
        as: (uid) =>
            HttpBookingRepository(_api(uid), channel: FakeRealtimeChannel()),
      );
      return CollabHarness(
        as: (uid) => HttpCollabRepository(
          _api(uid),
          uid: uid,
          channel: FakeRealtimeChannel(),
        ),
        pendingOffer: () async {
          await HttpUserContactRepository(api: _api(w.customer)).save(
            w.customer,
            phone: '+84903123999',
            allowZalo: true,
            allowWhatsApp: false,
          );
          final id = await acceptedStudioBooking(bookings, w);
          await bookings
              .as(w.studio)
              .assign(
                id,
                w.collaborator,
                collaborator: true,
                agreedFee: w.collaborationFee,
              );
          return id;
        },
      );
    });
    recruitRepositoryContract(
      'HTTP',
      () async => RecruitHarness(
        as: (uid) =>
            HttpRecruitRepository(_api(uid), channel: FakeRealtimeChannel()),
      ),
    );
    organizerRepositoryContract(
      'HTTP',
      () async => OrganizerHarness(
        as: (uid) => HttpOrganizerRepository(
          _api(uid),
          uid: uid,
          uploader: FakeMediaUploader(),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );
    spotScheduleContract(
      'HTTP',
      () async => SpotScheduleHarness(
        as: (uid) =>
            HttpSpotRepository(_api(uid), channel: FakeRealtimeChannel()),
      ),
    );

    // #55: the delivery cluster. The delivery case uploads a real sample as
    // the photographer (the stack's object store and watermark job), submits
    // the shot-late booking and approves the delivered one; the review and
    // dispute cases review and dispute seeded bookings: seed the world again to
    // re-run.
    final sampleDir = Directory.systemTemp.createTempSync('delivery_contract_');
    final sampleFile = File('${sampleDir.path}/sample.jpg')
      ..writeAsBytesSync(base64Decode(_sampleJpeg));
    tearDownAll(() => sampleDir.deleteSync(recursive: true));
    deliveryRepositoryContract('HTTP', (world) async {
      // One repository per user: it remembers which local sample id is which
      // server file.
      final repos = <String, HttpDeliveryRepository>{};
      return DeliveryHarness(
        delivery: (uid) => repos.putIfAbsent(
          uid,
          () => HttpDeliveryRepository(
            api: _api(uid),
            uploader: HttpMediaUploader(
              api: _api(uid),
              compressor: _SampleJpegCompressor(),
            ),
            channel: FakeRealtimeChannel(),
          ),
        ),
        bookings: (uid) =>
            HttpBookingRepository(_api(uid), channel: FakeRealtimeChannel()),
        image: PickedImage(path: sampleFile.path, name: 'sample.jpg'),
      );
    });
    reviewRepositoryContract(
      'HTTP',
      (world) async => ReviewHarness(
        as: (uid) => HttpReviewRepository(
          api: _api(uid),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );
    disputeRepositoryContract(
      'HTTP',
      (world) async => DisputeHarness(
        as: (uid) => HttpDisputeRepository(
          api: _api(uid),
          uid: uid,
          uploader: FakeMediaUploader(),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );
    supportRepositoryContract('HTTP', (world) async {
      // A new user per case, so a run leaves no help thread behind to clash.
      final uid = _freshUid();
      await HttpUserRepository(api: _api(uid))
          .ensureProfile(AuthUser(uid: uid, displayName: 'User Support'));
      return SupportHarness(
        freshUid: () => uid,
        as: (uid) => HttpSupportRepository(
          api: _api(uid),
          channel: FakeRealtimeChannel(),
        ),
      );
    });

    // #56: the events cluster. The cases publish their own events (each on a
    // day of its own), buy and cancel a ticket of the seeded priced event, send
    // a message and an announcement in the seeded free event's chat and share
    // to the seeded completed event: none of that needs a new seed. A real
    // sample photo is the cover and the share (the stack's object store).
    HttpEventRepository events(String uid) => HttpEventRepository(
      api: _api(uid),
      uploader: HttpMediaUploader(
        api: _api(uid),
        compressor: _SampleJpegCompressor(),
      ),
      uid: uid,
      channel: FakeRealtimeChannel(),
    );
    final eventImage = PickedImage(path: sampleFile.path, name: 'sample.jpg');
    eventRepositoryContract(
      'HTTP',
      (world) async => EventHarness(
        as: events,
        pay: (uid, paymentId) async {
          await HttpPaymentsRepository(
            _api(uid),
            channel: FakeRealtimeChannel(),
          ).confirmFake(paymentId);
        },
        image: eventImage,
      ),
    );
    eventChatRepositoryContract(
      'HTTP',
      (world) async => EventChatHarness(
        as: (uid) => HttpEventChatRepository(
          api: _api(uid),
          uid: uid,
          uploader: FakeMediaUploader(),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );
    eventTimelineRepositoryContract(
      'HTTP',
      (world) async => EventTimelineHarness(
        timeline: (uid) => HttpEventTimelineRepository(
          api: _api(uid),
          uploader: HttpMediaUploader(
            api: _api(uid),
            compressor: _SampleJpegCompressor(),
          ),
          uid: uid,
          channel: FakeRealtimeChannel(),
        ),
        events: events,
        image: eventImage,
      ),
    );

    // #57: Chụp ngay. The cases only read the seeded world (the price list, the
    // customer's cancelled request) and dry-run Live Shutter, so they can run
    // again without seeding.
    instantRepositoryContract(
      'HTTP',
      (world) async => InstantHarness(
        as: (uid) => HttpInstantRepository(
          api: _api(uid),
          uid: uid,
          channel: FakeRealtimeChannel(),
        ),
      ),
    );

    // #57: Đăng việc. Reads the seeded jobs and quote; the writes are Dũng
    // submitting and withdrawing a quote on the Hà Nội job, and Lan's own job
    // of the contract (posted once, then reused) that An quotes and Lan
    // accepts, so it can run again without seeding.
    jobRepositoryContract(
      'HTTP',
      (world) async => JobHarness(
        as: (uid) => HttpJobRepository(
          api: _api(uid),
          uid: uid,
          mediaUploader: FakeMediaUploader(),
          channel: FakeRealtimeChannel(),
        ),
      ),
    );
  });
}
