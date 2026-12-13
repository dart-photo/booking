// lib/features/profile/checkin_timeline_section.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/features/spots/checkin_timeline_screen.dart';

/// The newest check-in of [uid]'s timeline, or null when it is private
/// (`not_found`), empty or cannot be read: then S03.01 shows nothing.
final publicCheckinPreviewProvider = FutureProvider.autoDispose
    .family<CheckinEntry?, String>((ref, uid) async {
      try {
        final page = await ref
            .watch(checkinRepositoryProvider)
            .userCheckins(uid, limit: 1);
        return page.items.isEmpty ? null : page.items.first;
      } catch (_) {
        return null;
      }
    });

/// S03.01: "Dòng thời gian chụp" of another user, only when their timeline is
/// public (spec 12-12 §5); opens S29.12 for them. Never says why it is absent.
class CheckinTimelineSection extends ConsumerWidget {
  const CheckinTimelineSection({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(publicCheckinPreviewProvider(uid)).value;
    if (latest == null) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);
    final sub = l.s2912_entryLatest(
      latest.spotName,
      checkinDate(latest.takenAt),
    );
    void open() => context.push('/u/$uid/checkins');
    return Padding(
      key: const Key('checkin-timeline-section'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        0,
        AppSpace.s4,
        AppSpace.s3,
      ),
      child: GlassCard(
        highlight: false,
        child: Semantics(
          button: true,
          label: '${l.s2912_entry}. $sub',
          excludeSemantics: true,
          onTap: open,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: Row(
                children: [
                  const AppIcon(AppIcons.pinDrop),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.s2912_entry, style: theme.textTheme.titleMedium),
                        Text(sub, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const AppIcon(AppIcons.chevron),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
