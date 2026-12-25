// test/support/profile_world.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:photobooking/data/album/album_providers.dart';
import 'package:photobooking/data/badges/badge_providers.dart';
import 'package:photobooking/data/badges/badge_repository.dart';
import 'package:photobooking/data/award/award_providers.dart';
import 'package:photobooking/data/award/award_repository.dart';
import 'package:photobooking/data/album/album_repository.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/contact/contact_link_repository.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/photographer/availability_providers.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact_providers.dart';
import 'package:photobooking/data/photographer/photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/photographer_setup_providers.dart';
import 'package:photobooking/data/photographer/public_profile.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';
import 'package:photobooking/data/pricing/pricing_providers.dart';
import 'package:photobooking/data/skills/photographer_skills.dart';
import 'package:photobooking/data/skills/skills_providers.dart';
import 'package:photobooking/data/skills/skills_repository.dart';
import 'package:photobooking/data/recruit/recruit_providers.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';
import 'package:photobooking/data/review/review_providers.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/verification/verification_providers.dart';
import 'package:photobooking/data/verification/verification_repository.dart';
import 'package:photobooking/features/album/album_detail_screen.dart';
import 'package:photobooking/features/photographer_profile/photographer_profile_screen.dart';
import 'package:photobooking/features/photographer_profile/profile_section.dart';

import 'badges_world.dart';
import 'discovery_world.dart';
import 'fake_price_rule_repository.dart';
import 'fake_review_repository.dart';
import 'screen_host.dart';

const profileBio =
    'Ánh sáng tự nhiên, ít dàn dựng. Chuyên chân dung ngoài trời ở Sài Gòn.';

/// A phone tall enough that S03.01's header, tabs and the start of the tab
/// content are all laid out (slivers below the viewport are not built).
void usePhoneFor(
  WidgetTester tester, {
  double width = 390,
  double height = 1400,
}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// 3b4's discovery world (p1 Minh Trí verified, p2 Hồng Nhung, p3, p4 …)
/// plus what S03.01 reads: public profiles, skills, the availability month,
/// the photographer's contact flags, and stub routes for every link.
class ProfileWorld {
  ProfileWorld({
    UserRole role = UserRole.customer,
    bool hasPhone = true,
    List<PhotographerSummary>? photographers,
  }) : _photographers = photographers ?? discoveryPhotographers(),
       discovery = DiscoveryWorld(
         role: role,
         hasPhone: hasPhone,
         photographers: photographers,
       );

  final List<PhotographerSummary> _photographers;
  final DiscoveryWorld discovery;
  final profiles = FakePublicProfileRepository();
  final availability = FakeAvailabilityRepository();
  final skills = FakeSkillsRepository();
  final contacts = FakePhotographerContactRepository();
  final reviews = FakeReviewRepository();

  /// The price series of any photographer (S03.01 "Gói"); none unless a test
  /// seeds some, with `providerId` of the photographer.
  final priceRules = FakePriceRuleRepository(
    today: () => DateTime.utc(2026, 10, 1),
  );

  /// Badge catalogue of the app; nobody holds a badge unless a test earns one.
  final badges = FakeBadgeRepository(catalog: badgeCatalogue());

  /// Approved awards of any photographer; empty unless a test adds some.
  FakeAwardRepository awards = FakeAwardRepository();

  /// Albums of any photographer; empty unless a test adds some.
  final albums = FakeAlbumRepository();

  /// The signed-in user's `verifications/{uid}` (S03.01 owner card); none
  /// unless a test seeds one.
  final verifications = FakeVerificationRepository();

  /// The signed-in user's own `photographers/{uid}` intro (owner listener).
  final intros = FakePhotographerIntroRepository();

  /// Recruit posts (S03.01-studio "Đang tuyển"); the viewer's provider facts
  /// are unset (not a provider) unless a test sets them.
  final recruits = FakeRecruitRepository();
  late GoRouter router;

  String get uid => discovery.uid;
  FakeSavedFollowRepository get savedFollow => discovery.savedFollow;

  Future<void> init() async {
    await discovery.init();
    recruits.uid = uid;
    for (final p in _photographers) {
      profiles.add(
        PhotographerProfile(
          summary: p,
          intro: const PhotographerIntro(
            bio: profileBio,
            equipment: ['Sony A7 IV'],
            onboardingComplete: true,
          ),
        ),
      );
    }
    skills.seed(
      'p1',
      const PhotographerSkills(
        specialties: [
          SpecialtySkill(
            id: 'portrait',
            level: SkillLevels.expert,
            evidencePostIds: ['a'],
          ),
          SpecialtySkill(id: 'wedding'),
        ],
        languages: ['vi'],
        yearsExperience: 6,
      ),
    );
  }

  List<Override> get overrides => [
    ...discovery.overrides,
    publicProfileRepositoryProvider.overrideWithValue(profiles),
    availabilityRepositoryProvider.overrideWithValue(availability),
    calendarTodayProvider.overrideWithValue(DateTime.utc(2026, 10, 1)),
    skillsRepositoryProvider.overrideWithValue(skills),
    photographerContactRepositoryProvider.overrideWithValue(contacts),
    externalLauncherProvider.overrideWithValue(FakeExternalLauncher()),
    contactLinkRepositoryProvider.overrideWithValue(
      FakeContactLinkRepository(),
    ),
    reviewRepositoryProvider.overrideWithValue(reviews),
    albumRepositoryProvider.overrideWithValue(albums),
    awardRepositoryProvider.overrideWithValue(awards),
    badgeRepositoryProvider.overrideWithValue(badges),
    verificationRepositoryProvider.overrideWithValue(verifications),
    verificationFeeRequiredProvider.overrideWithValue(true),
    photographerIntroRepositoryProvider.overrideWithValue(intros),
    recruitRepositoryProvider.overrideWithValue(recruits),
    priceRuleRepositoryProvider.overrideWithValue(priceRules),
  ];

  Widget app(
    String location, {
    Brightness brightness = Brightness.dark,
    double textScale = 1.0,
    bool defaultRetry = false,
    List<Override> extraOverrides = const [],
  }) {
    Widget stub(BuildContext _, GoRouterState s) => Text('stub ${s.uri}');
    router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/u/:uid',
          builder: (_, s) => PhotographerProfileScreen(
            uid: s.pathParameters['uid']!,
            initialSection: profileSectionFromQuery(
              s.uri.queryParameters['tab'],
            ),
          ),
          routes: [
            GoRoute(path: 'book', builder: stub),
            GoRoute(path: 'ask', builder: stub),
            GoRoute(path: 'badges', builder: stub),
            GoRoute(
              path: 'albums/:albumId',
              builder: (_, s) => AlbumDetailScreen(
                uid: s.pathParameters['uid']!,
                albumId: s.pathParameters['albumId']!,
              ),
            ),
          ],
        ),
        for (final p in [
          '/home',
          '/profile/phone',
          '/profile/skills',
          '/setup/1',
          '/setup/2',
          '/setup/4',
          '/settings/profile',
          '/p/:id',
          '/me/albums',
          '/verify/start',
          '/me/addons',
          '/me/packages',
          '/recruit',
        ])
          GoRoute(path: p, builder: stub),
      ],
    );
    return screenRouterApp(
      router: router,
      overrides: [...overrides, ...extraOverrides],
      brightness: brightness,
      textScale: textScale,
      defaultRetry: defaultRetry,
    );
  }
}
