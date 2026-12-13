// lib/features/photographer_profile/photographer_profile_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/photographer/public_profile.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/safety/safety_providers.dart';
import 'package:photobooking/data/skills/skills_providers.dart';
import 'package:photobooking/features/discovery/engagement_controller.dart';
import 'package:photobooking/features/profile/checkin_timeline_section.dart';
import 'package:photobooking/features/photographer_profile/profile_providers.dart';
import 'package:photobooking/features/photographer_profile/profile_section.dart';
import 'package:photobooking/features/photographer_profile/widgets/profile_bottom_bar.dart';
import 'package:photobooking/features/photographer_profile/widgets/profile_header.dart';
import 'package:photobooking/features/photographer_profile/widgets/profile_sections.dart';
import 'package:photobooking/features/safety/blocked_profile_view.dart';
import 'package:photobooking/features/safety/safety_menu.dart';

/// S03.01 "Hồ sơ nhiếp ảnh gia" at `/u/:uid`, for visitors and the owner.
class PhotographerProfileScreen extends ConsumerStatefulWidget {
  const PhotographerProfileScreen({
    super.key,
    required this.uid,
    this.initialSection = ProfileSection.portfolio,
  });

  final String uid;
  final ProfileSection initialSection;

  @override
  ConsumerState<PhotographerProfileScreen> createState() =>
      _PhotographerProfileScreenState();
}

class _PhotographerProfileScreenState
    extends ConsumerState<PhotographerProfileScreen> {
  late final ValueNotifier<ProfileSection> _section = ValueNotifier(
    widget.initialSection,
  );

  @override
  void initState() {
    super.initState();
    // After the first frame: providers must not change while building.
    Future.microtask(() {
      if (!mounted) {
        return;
      }
      final me = ref.read(authRepositoryProvider).currentUser?.uid;
      if (me != null && me != widget.uid) {
        ref.read(followProvider.notifier).load(widget.uid);
        ref.read(savedPhotographerProvider.notifier).load(widget.uid);
      }
    });
  }

  @override
  void dispose() {
    _section.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final messenger = ScaffoldMessenger.of(context);
    final text = context.l10n.profileShareCopied;
    await Clipboard.setData(ClipboardData(text: '/u/${widget.uid}'));
    if (!mounted) {
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _edit() async {
    final target = await showAppSheet<String>(
      context,
      builder: (_) => const _EditSheet(),
    );
    if (target == null || !mounted) {
      return;
    }
    await context.push(target);
    if (!mounted) {
      return;
    }
    ref
      ..invalidate(photographerProfileProvider(widget.uid))
      ..invalidate(profilePackagesProvider(widget.uid))
      ..invalidate(photographerSkillsSnapshotProvider(widget.uid));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final profile = ref.watch(photographerProfileProvider(widget.uid));
    final owner =
        ref.read(authRepositoryProvider).currentUser?.uid == widget.uid;
    final blockIndex = ref.watch(blockIndexProvider).value;
    if (blockIndex != null && blockIndex.hides(widget.uid) && !owner) {
      final byMe = blockIndex.blockedByMe(widget.uid);
      final name = profile.value?.summary.displayName ?? '';
      return BlockedProfileView(uid: widget.uid, name: name, byMe: byMe);
    }
    return ScreenCode(
      ScreenCodes.photographerProfile,
      child: AsyncView<PhotographerProfile?>(
        value: profile,
        onRetry: () => ref.invalidate(photographerProfileProvider(widget.uid)),
        skeleton: (_) => const _ProfileSkeleton(),
        error: (context, _, _) => _Message(
          title: l.profileLoadError,
          onRetry: () =>
              ref.invalidate(photographerProfileProvider(widget.uid)),
        ),
        data: (context, value) {
          if (value == null) {
            return _Message(title: l.profileNotFound);
          }
          if (!value.published && !owner) {
            return _Message(
              title: l.profileNotReadyTitle,
              body: l.profileNotReadyBody,
            );
          }
          return _loaded(context, value, owner);
        },
      ),
    );
  }

  Widget _loaded(BuildContext context, PhotographerProfile p, bool owner) {
    final l = context.l10n;
    final hero = p.summary.heroUrl;
    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        leading: context.canPop()
            ? Padding(
                padding: const EdgeInsets.all(AppSpace.s1),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.overlay,
                    shape: BoxShape.circle,
                  ),
                  child: BackButton(
                    color: Colors.white,
                    onPressed: () => context.pop(),
                  ),
                ),
              )
            : null,
        actions: [
          if (!owner)
            Consumer(
              builder: (context, ref, _) {
                final saved = ref
                        .watch(savedPhotographerProvider)[widget.uid] ??
                    false;
                final toggleTip = saved
                    ? l.profileUnsavePhotographer
                    : l.profileSavePhotographer;
                return Padding(
                  padding: const EdgeInsets.all(AppSpace.s1),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.overlay,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      key: const Key('profile-save'),
                      tooltip: toggleTip,
                      icon: AppIcon(
                        AppIcons.save,
                        selected: saved,
                        color: Colors.white,
                      ),
                      onPressed: () => ref
                          .read(savedPhotographerProvider.notifier)
                          .toggle(widget.uid),
                    ),
                  ),
                );
              },
            ),
          if (!owner)
            Padding(
              padding: const EdgeInsets.all(AppSpace.s1),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.overlay,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  key: const Key('profile-more'),
                  tooltip: l.profileMoreOptions,
                  icon: const AppIcon(AppIcons.more, color: Colors.white),
                  onPressed: () => showSafetyMenu(
                    context,
                    ref,
                    target: ReportTarget.user(
                      uid: widget.uid,
                      name: p.summary.displayName,
                      avatarUrl: p.summary.avatarUrl,
                    ),
                    blockUserId: widget.uid,
                    blockName: p.summary.displayName,
                    onShare: _share,
                  ),
                ),
              ),
            ),
          const SizedBox(width: AppSpace.s1),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ProfileHeader(profile: p, owner: owner),
          ),
          // S29.12 entry (be#64): only another user's public timeline.
          if (!owner)
            SliverToBoxAdapter(child: CheckinTimelineSection(uid: widget.uid)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
              child: ValueListenableBuilder<ProfileSection>(
                valueListenable: _section,
                builder: (context, value, _) => SegmentedTabs<ProfileSection>(
                  key: const Key('profile-tabs'),
                  options: [
                    SegmentOption(
                      value: ProfileSection.portfolio,
                      label: l.profileTabPortfolio,
                    ),
                    SegmentOption(
                      value: ProfileSection.services,
                      label: l.profileTabServices,
                    ),
                    SegmentOption(
                      value: ProfileSection.calendar,
                      label: l.profileTabCalendar,
                    ),
                    SegmentOption(
                      value: ProfileSection.reviews,
                      label: l.profileTabReviews,
                    ),
                  ],
                  value: value,
                  onChanged: (s) => _section.value = s,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s3,
              AppSpace.s4,
              AppSpace.s6,
            ),
            sliver: ValueListenableBuilder<ProfileSection>(
              valueListenable: _section,
              builder: (context, value, _) => switch (value) {
                ProfileSection.portfolio => PortfolioSliver(
                  photographerId: widget.uid,
                  owner: owner,
                ),
                ProfileSection.services => ServicesSliver(
                  photographerId: widget.uid,
                  owner: owner,
                  acceptingOrders: p.summary.acceptingOrders,
                ),
                ProfileSection.calendar => CalendarSliver(
                  photographerId: widget.uid,
                ),
                ProfileSection.reviews => ReviewsSliver(
                  photographerId: widget.uid,
                ),
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: ProfileBottomBar(
        photographerId: widget.uid,
        owner: owner,
        acceptingOrders: p.summary.acceptingOrders,
        onEdit: _edit,
      ),
    );
    return hero == null
        ? AuroraBackground(child: scaffold)
        : ImageBackdrop(image: NetworkImage(hero), child: scaffold);
  }
}

class _EditSheet extends StatelessWidget {
  const _EditSheet();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final entries = [
      ('edit-intro', l.profileEditIntro, AppIcons.badge, '/setup/1'),
      ('edit-packages', l.profileEditPackages, AppIcons.tag, '/me/packages'),
      ('edit-addons', l.profileEditAddons, AppIcons.addCircle, '/me/addons'),
      (
        'edit-skills',
        l.profileEditSkills,
        AppIcons.autoAwesome,
        '/profile/skills',
      ),
      ('edit-photo', l.profileEditPhoto, AppIcons.profile, '/settings/profile'),
      ('edit-contact', l.profileEditContact, AppIcons.phone, '/setup/4'),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s5,
            AppSpace.s2,
            AppSpace.s5,
            AppSpace.s2,
          ),
          child: Text(
            l.profileEdit,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        for (final (key, label, icon, path) in entries)
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              key: Key(key),
              leading: AppIcon(icon),
              title: Text(label),
              trailing: const AppIcon(AppIcons.chevron),
              onTap: () => Navigator.of(context).pop(path),
            ),
          ),
        const SizedBox(height: AppSpace.s3),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, this.body = '', this.onRetry});

  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => AuroraBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(),
      body: onRetry != null
          ? ErrorState(message: title, onRetry: onRetry)
          : EmptyState(title: title, body: body),
    ),
  );
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) => AuroraBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          Center(child: AppAvatar.skeleton(size: AppAvatarSize.lg)),
          const SizedBox(height: AppSpace.s4),
          Center(child: AppSkeleton.line(width: 180)),
          const SizedBox(height: AppSpace.s2),
          Center(child: AppSkeleton.line(width: 240)),
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(child: FittedBox(child: StatTile.skeleton())),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          AppSkeleton.card(height: 90),
        ],
      ),
    ),
  );
}
