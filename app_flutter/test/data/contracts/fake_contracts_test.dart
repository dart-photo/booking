// test/data/contracts/fake_contracts_test.dart
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/contact/contact_link_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/notification_prefs_repository.dart';
import 'package:photobooking/data/notifications/notification_repository.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_repository.dart';

import '../../support/fake_account_repository.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_safety_repository.dart';
import 'package:photobooking/data/location/fake_area_catalog_repository.dart';

import 'account_repository_contract.dart';
import 'area_contract.dart';
import 'addon_contract.dart';
import 'availability_contract.dart';
import 'booking_contract.dart';
import 'collab_contract.dart';
import 'delivery_contract.dart';
import 'dispute_contract.dart';
import 'fake_delivery_cluster_harness.dart';
import 'fake_booking_cluster_harness.dart';
import 'fake_event_cluster_harness.dart';
import 'event_chat_contract.dart';
import 'event_contract.dart';
import 'event_timeline_contract.dart';
import 'fake_studio_cluster_harness.dart';
import 'organizer_contract.dart';
import 'recruit_contract.dart';
import 'review_contract.dart';
import 'support_contract.dart';
import 'spot_schedule_contract.dart';
import 'studio_contract.dart';
import 'pass_contract.dart';
import 'price_rule_contract.dart';
import 'chat_contract.dart';
import 'checkin_contract.dart';
import 'content_world_contract.dart';
import 'contact_link_contract.dart';
import '../../support/fake_normalisation_repository.dart';
import 'normalisation_contract.dart';
import 'notification_contract.dart';
import 'photographer_contact_contract.dart';
import 'provider_repository_contract.dart';
import 'safety_repository_contract.dart';
import 'user_contact_contract.dart';
import 'user_repository_contract.dart';

void main() {
  areaCatalogContract('Fake', () async => FakeAreaCatalogRepository());
  userRepositoryContract(
    'Fake',
    () async => (repo: FakeUserRepository(), uid: 'u1'),
  );
  userContactRepositoryContract(
    'Fake',
    () async => (repo: FakeUserContactRepository(), uid: 'u1'),
  );
  photographerContactRepositoryContract(
    'Fake',
    () async => (repo: FakePhotographerContactRepository(), uid: 'p1'),
  );
  contactLinkRepositoryContract('Fake', (world) async {
    final fake = FakeContactLinkRepository();
    for (final b in world.bookings) {
      final p = world.photographers[b.photographerId]!;
      fake.add(
        ContactSubject.booking(b.id),
        numbers: p.numbers,
        channels: p.channels,
        unlocked: b.unlocked,
      );
    }
    return fake;
  });

  accountRepositoryContract('Fake', ({
    bool deadlinePassedOnRestore = false,
    bool limitExceededOnExport = false,
    List<DeletionBlocker>? blockers,
  }) async {
    final fake = FakeAccountRepository(
      blockers: blockers,
      deadlinePassedOnRestore: deadlinePassedOnRestore,
      limitExceededOnExport: limitExceededOnExport,
    );
    return (repo: fake, uid: 'u1');
  });

  providerRepositoryContract('Fake', ({ProviderError? failWith}) async {
    final fake = FakeProviderRepository();
    fake.failWith = failWith;
    return (repo: fake, uid: 'p1');
  });

  safetyRepositoryContract('Fake', ({SafetyError? nextError}) async {
    final fake = FakeSafetyRepository();
    fake.nextError = nextError;
    return (repo: fake, uid: 'u1');
  });

  // #52: the content cluster on the contract world's content block.
  allContentContracts('Fake', fakeContentRepos);

  // be#64: check-ins of the content block (density, timelines, settings).
  checkinRepositoryContract('Fake', fakeCheckinRepos(ContentWorld.load()));

  // #58: the chat block of the contract world, seen by one viewer.
  chatRepositoryContract('Fake', () async {
    final world = ChatWorld.load();
    return ChatHarness(
      as: (uid) {
        final fake = FakeChatRepository(currentUserId: uid);
        final now = DateTime.now();
        for (final c in world.of(uid)) {
          final messages = [
            for (var i = 0; i < c.texts.length; i++)
              ChatMessage(
                id: c.messageId(i + 1),
                senderId: c.texts[i].from,
                type: MessageType.text,
                body: c.texts[i].body,
                createdAt: now.subtract(
                  Duration(minutes: c.texts[i].agoMinutes),
                ),
              ),
          ];
          fake.seedThread(
            ChatThread(
              id: c.id,
              kind: ChatKind.values.byName(c.kind),
              customerId: c.customerId,
              photographerId: c.photographerId,
              bookingId: c.bookingId,
              lastMessageAt: messages.last.createdAt,
              lastMessagePreview: messages.last.body,
              lastSenderId: messages.last.senderId,
              createdAt: messages.first.createdAt,
            ),
          );
          fake.seedMessages(c.id, messages);
          fake.seedUnread(c.id, c.unread[uid] ?? 0);
        }
        return fake;
      },
    );
  });

  // be#67: the checklist and the proposals a user answers.
  normalisationRepositoryContract(
    'Fake',
    (_) async => FakeNormalisationRepository(),
    uid: 'ctr_customer',
  );

  // #58: ctr_customer's inbox as the world seeds it: 4 rows, 2 unread.
  notificationRepositoryContract(
    'Fake',
    (uid) async {
      final now = DateTime.utc(2026, 11, 20, 8);
      AppNotification row(
        String id,
        int minutes, {
        required bool unread,
        bool chat = false,
      }) => AppNotification(
        id: id,
        type: chat ? 'chat_message' : 'booking_accepted',
        tab: chat ? NotificationTab.system : NotificationTab.activity,
        category: chat
            ? NotificationCategory.chat
            : NotificationCategory.booking,
        title: id,
        body: '',
        target: chat ? '/chat/$id' : '/b/ctr_b_upcoming',
        createdAt: now.subtract(Duration(minutes: minutes)),
        readAt: unread ? null : now,
      );
      return NotificationHarness(
        notifications: FakeNotificationRepository([
          row(
            'g_chat_ctr_customer_ctr_photographer',
            1,
            unread: true,
            chat: true,
          ),
          row(
            'g_chat_ctr_customer_ctr_photographer_zalo',
            2,
            unread: false,
            chat: true,
          ),
          row('n_booking_1', 3, unread: true),
          row('n_booking_2', 4, unread: false),
        ]),
        prefs: FakeNotificationPrefsRepository(),
      );
    },
    uid: 'ctr_customer',
    chatIds: const [
      'ctr_customer_ctr_photographer',
      'ctr_customer_ctr_photographer_zalo',
    ],
  );

  // #54: the booking cluster of the contract world. The Fake models the
  // server's checks by caller in the harness (`fakeBookingHarness`).
  bookingRepositoryContract('Fake', () async => fakeBookingHarness());
  addonRepositoryContract('Fake', () async => fakeAddonHarness());
  priceRuleRepositoryContract('Fake', () async => fakePriceRuleHarness());
  availabilityRepositoryContract('Fake', () async => fakeAvailabilityHarness());
  passRepositoryContract('Fake', () async => fakePassHarness());

  // #54 Task 20: studio, collab, recruit, organizer and spot schedules.
  studioRepositoryContract('Fake', () async => fakeStudioHarness());
  collabRepositoryContract('Fake', () async => fakeCollabHarness());
  recruitRepositoryContract('Fake', () async => fakeRecruitHarness());
  organizerRepositoryContract('Fake', () async => fakeOrganizerHarness());
  spotScheduleContract('Fake', () async => fakeSpotScheduleHarness());

  // #55: the delivery cluster of the contract world. The Fake models the
  // server's checks by caller (`fake_delivery_cluster_harness.dart`).
  deliveryRepositoryContract('Fake', (w) async => fakeDeliveryHarness(w));
  reviewRepositoryContract('Fake', (w) async => fakeReviewHarness(w));
  disputeRepositoryContract('Fake', (w) async => fakeDisputeHarness(w));
  supportRepositoryContract('Fake', (w) async => fakeSupportHarness(w));

  // #56: the events cluster of the contract world. The Fake models the
  // server's checks by caller (`fake_event_cluster_harness.dart`).
  eventRepositoryContract('Fake', (w) async => fakeEventHarness(w));
  eventChatRepositoryContract('Fake', (w) async => fakeEventChatHarness(w));
  eventTimelineRepositoryContract(
    'Fake',
    (w) async => fakeEventTimelineHarness(w),
  );
}
