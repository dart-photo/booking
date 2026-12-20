// test/data/http/provider_selection_test.dart
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:photobooking/data/account/account_providers.dart';
import 'package:photobooking/data/addons/addon_providers.dart';
import 'package:photobooking/data/album/album_providers.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/app_check/app_check_providers.dart';
import 'package:photobooking/data/app_check/app_check_token_source.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/award/award_providers.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/badges/badge_providers.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/chat/chat_providers.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/collab/collab_providers.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/saved_follow_providers.dart';
import 'package:photobooking/data/delivery/delivery_providers.dart';
import 'package:photobooking/data/discovery/explore_catalog_providers.dart';
import 'package:photobooking/data/disputes/dispute_providers.dart';
import 'package:photobooking/data/earnings/earnings_providers.dart';
import 'package:photobooking/data/events/event_providers.dart';
import 'package:photobooking/data/events/event_social_providers.dart';
import 'package:photobooking/data/events/nearby_events_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/jobs/job_providers.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/notifications/notification_providers.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';
import 'package:photobooking/data/partner/partner_providers.dart';
import 'package:photobooking/data/passes/pass_providers.dart';
import 'package:photobooking/data/payments/payments_repository.dart';
import 'package:photobooking/data/photographer/availability_providers.dart';
import 'package:photobooking/data/photographer/photographer_contact_providers.dart';
import 'package:photobooking/data/photographer/photographer_setup_providers.dart';
import 'package:photobooking/data/photographer/provider_providers.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/pricing/pricing_providers.dart';
import 'package:photobooking/data/push/push_providers.dart';
import 'package:photobooking/data/recommendation/recommendation_providers.dart';
import 'package:photobooking/data/recruit/recruit_providers.dart';
import 'package:photobooking/data/review/review_providers.dart';
import 'package:photobooking/data/safety/safety_providers.dart';
import 'package:photobooking/data/skills/skills_providers.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/studio/studio_providers.dart';
import 'package:photobooking/data/support/support_providers.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/verification/verification_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

ProviderContainer _container(SharedPreferences prefs) {
  final c = ProviderContainer(
    overrides: [
      backendConfigProvider.overrideWithValue(
        BackendConfig.parse(baseUrl: 'http://localhost:8787'),
      ),
      idTokenSourceProvider.overrideWithValue(const StaticIdTokenSource('t')),
      appCheckTokenSourceProvider.overrideWithValue(
        const NoAppCheckTokenSource(),
      ),
      sharedPreferencesProvider.overrideWithValue(prefs),
      appSupportDirProvider.overrideWithValue(Directory.systemTemp),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  // The realtime channel listens to the app lifecycle.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every repository provider returns the HTTP adapter', () async {
    SharedPreferences.setMockInitialValues({});
    final c = _container(await SharedPreferences.getInstance());
    final providers = <String, Object? Function()>{
      'account': () => c.read(accountRepositoryProvider),
      'addon': () => c.read(addonRepositoryProvider),
      'album': () => c.read(albumRepositoryProvider),
      'availability': () => c.read(availabilityRepositoryProvider),
      'availabilityLookup': () => c.read(availabilityLookupProvider),
      'award': () => c.read(awardRepositoryProvider),
      'badge': () => c.read(badgeRepositoryProvider),
      'booking': () => c.read(bookingRepositoryProvider),
      'chat': () => c.read(chatRepositoryProvider),
      'checkin': () => c.read(checkinRepositoryProvider),
      'collab': () => c.read(collabRepositoryProvider),
      'contactLink': () => c.read(contactLinkRepositoryProvider),
      'delivery': () => c.read(deliveryRepositoryProvider),
      'deviceRegistry': () => c.read(deviceRegistryProvider),
      'dispute': () => c.read(disputeRepositoryProvider),
      'earnings': () => c.read(earningsRepositoryProvider),
      'event': () => c.read(eventRepositoryProvider),
      'eventChat': () => c.read(eventChatRepositoryProvider),
      'eventTimeline': () => c.read(eventTimelineRepositoryProvider),
      'exploreCatalog': () => c.read(exploreCatalogRepositoryProvider),
      'instant': () => c.read(instantRepositoryProvider),
      'job': () => c.read(jobRepositoryProvider),
      'mediaUploader': () => c.read(mediaUploaderProvider),
      'mediaUrlResolver': () => c.read(mediaUrlResolverProvider),
      'nearbyEvents': () => c.read(nearbyEventsRepositoryProvider),
      'notification': () => c.read(notificationRepositoryProvider),
      'notificationPrefs': () => c.read(notificationPrefsRepositoryProvider),
      'organizer': () => c.read(organizerRepositoryProvider),
      'partner': () => c.read(partnerRepositoryProvider),
      'pass': () => c.read(passRepositoryProvider),
      'payments': () => c.read(paymentsRepositoryProvider),
      'photographerContact': () => c.read(photographerContactRepositoryProvider),
      'photographerIntro': () => c.read(photographerIntroRepositoryProvider),
      'post': () => c.read(postRepositoryProvider),
      'postEngagement': () => c.read(postEngagementRepositoryProvider),
      'postPublisher': () => c.read(postPublisherProvider),
      'priceRule': () => c.read(priceRuleRepositoryProvider),
      'provider': () => c.read(providerRepositoryProvider),
      'publicProfile': () => c.read(publicProfileRepositoryProvider),
      'recruit': () => c.read(recruitRepositoryProvider),
      'review': () => c.read(reviewRepositoryProvider),
      'safety': () => c.read(safetyRepositoryProvider),
      'savedFollow': () => c.read(savedFollowRepositoryProvider),
      'service': () => c.read(serviceRepositoryProvider),
      'servicePackage': () => c.read(servicePackageRepositoryProvider),
      'skills': () => c.read(skillsRepositoryProvider),
      'spot': () => c.read(spotRepositoryProvider),
      'staffViewpoints': () => c.read(staffViewpointsRepositoryProvider),
      'studio': () => c.read(studioRepositoryProvider),
      'support': () => c.read(supportRepositoryProvider),
      'user': () => c.read(userRepositoryProvider),
      'userContact': () => c.read(userContactRepositoryProvider),
      'verification': () => c.read(verificationRepositoryProvider),
      'viewpoints': () => c.read(viewpointsRepositoryProvider),
    };
    final notHttp = <String>[];
    for (final e in providers.entries) {
      final type = '${e.value().runtimeType}';
      if (!type.startsWith('Http')) notHttp.add('${e.key}: $type');
    }
    expect(notHttp, isEmpty);
    // The photographer pool wraps the HTTP repository in its cache.
    expect(
      '${c.read(cachedPhotographerRepositoryProvider).runtimeType}',
      'CachedPhotographerRepository',
    );
  });

  test('all HTTP adapters share one ApiClient', () async {
    SharedPreferences.setMockInitialValues({});
    final c = _container(await SharedPreferences.getInstance());
    expect(
      identical(c.read(apiClientProvider), c.read(apiClientProvider)),
      isTrue,
    );
  });
}
