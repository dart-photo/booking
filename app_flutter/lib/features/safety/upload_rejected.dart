import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/media/upload_rejected.dart';
import 'package:photobooking/data/violations/violations_providers.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Where "Xem quy định" goes: Trợ giúp (S18.03).
const String kContactRulesPath = '/help';

/// Where "Xem chi tiết" goes: Vi phạm của tôi (S20.03).
const String kMyViolationsPath = '/settings/violations';

/// The refusal inside [error], or null when it is an ordinary failure. Reads
/// an [UploadRejected] as is and a chat repository's [ChatException] that
/// wraps one (`imageContact`, `uploadSuspended`).
UploadRejected? uploadRejectionOf(Object? error, {DateTime? now}) {
  if (error is UploadRejected) return error;
  if (error is ChatException) {
    switch (error.code) {
      case ChatErrorCode.imageContact:
        return const UploadRejected.contactInfo();
      case ChatErrorCode.uploadSuspended:
        return UploadRejected.suspended(
          error.until ?? now ?? DateTime.now().toUtc(),
        );
      default:
        return null;
    }
  }
  return null;
}

/// "20:31 hôm nay" while the end is on today's Vietnam date, else "08/12".
String uploadUntilLabel(AppLocalizations l, DateTime until, DateTime now) {
  final u = toVn(until);
  final n = toVn(now);
  final sameDay = u.year == n.year && u.month == n.month && u.day == n.day;
  return sameDay ? l.uploadUntilToday(formatHm(u)) : formatDayMonth(u);
}

/// The one-line message of [r] (§4.8): the contact-info text, or the
/// suspension with its end.
String uploadRejectedMessage(
  AppLocalizations l,
  UploadRejected r,
  DateTime now,
) => switch (r.kind) {
  UploadRejection.contactInfo => l.uploadContactInfoSnack,
  UploadRejection.suspended => l.uploadSuspendedTitle(
    uploadUntilLabel(l, r.until ?? now, now),
  ),
};

/// Shows [error] as a snackbar when it is an upload refusal and returns true;
/// false (nothing shown) for any other error. The action opens the rules
/// (S18.03) or, for a suspension, S20.03.
bool showUploadRejection(
  BuildContext context,
  Object? error, {
  GoRouter? router,
}) {
  final now = ProviderScope.containerOf(context).read(clockProvider)();
  final r = uploadRejectionOf(error, now: now);
  if (r == null) return false;
  final l = AppLocalizations.of(context);
  router ??= GoRouter.maybeOf(context);
  final suspended = r.kind == UploadRejection.suspended;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: const Key('upload-rejected-snack'),
        content: Text(uploadRejectedMessage(l, r, now)),
        action: router == null
            ? null
            : SnackBarAction(
                label: suspended ? l.uploadSuspendedDetails : l.uploadRulesLink,
                onPressed: () => router!.push(
                  suspended ? kMyViolationsPath : kContactRulesPath,
                ),
              ),
      ),
    );
  return true;
}

/// The red card of the mock (`.warnc`): an icon, a bold line, a sentence and
/// an optional link.
class ViolationWarnCard extends StatelessWidget {
  const ViolationWarnCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.linkLabel,
    this.onLink,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.55)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s3,
            vertical: AppSpace.s3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(icon, size: 18, color: AppColors.error),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (body != null)
                      Text(
                        body!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (linkLabel != null)
                      InkWell(
                        onTap: onLink,
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpace.s1),
                          child: Text(
                            linkLabel!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The inline card for a refused photo (S10.01-contact) or a suspension
/// (S10.01-suspended), by [rejection].
class UploadRejectedCard extends ConsumerWidget {
  const UploadRejectedCard(this.rejection, {super.key});

  final UploadRejected rejection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    return switch (rejection.kind) {
      UploadRejection.contactInfo => ViolationWarnCard(
        icon: AppIcons.hideImage,
        title: l.uploadContactInfoTitle,
        body: l.uploadContactInfoBody,
        linkLabel: l.uploadRulesLink,
        onLink: () => context.push(kContactRulesPath),
      ),
      UploadRejection.suspended => ViolationWarnCard(
        icon: AppIcons.noPhotography,
        title: l.uploadSuspendedTitle(
          uploadUntilLabel(l, rejection.until ?? now, now),
        ),
        body: l.uploadSuspendedReason,
        linkLabel: l.uploadSuspendedDetails,
        onLink: () => context.push(kMyViolationsPath),
      ),
    };
  }
}

/// The card shown before a photo is picked while uploads are suspended
/// (S10.01-suspended); nothing when they are not. Put it above the photo
/// picker and disable the picker with [uploadSuspendedUntilProvider].
class UploadSuspendedBanner extends ConsumerWidget {
  const UploadSuspendedBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final until = ref.watch(uploadSuspendedUntilProvider);
    if (until == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: UploadRejectedCard(UploadRejected.suspended(until)),
    );
  }
}

/// Upload refusals reported by controllers that have no context of their own
/// (event cover, event posts, job references, review photos, organizer
/// avatar). [UploadRejectionHost] shows each one.
class UploadRejectionReport {
  const UploadRejectionReport(this.seq, this.error);
  final int seq;
  final Object error;
}

class UploadRejectionNotifier extends Notifier<UploadRejectionReport?> {
  @override
  UploadRejectionReport? build() => null;

  /// True when [error] is an upload refusal (and is queued to be shown), so
  /// the caller skips its own generic "upload failed" text.
  bool report(Object? error) {
    if (uploadRejectionOf(error) == null) return false;
    state = UploadRejectionReport((state?.seq ?? 0) + 1, error!);
    return true;
  }
}

final uploadRejectionProvider =
    NotifierProvider<UploadRejectionNotifier, UploadRejectionReport?>(
      UploadRejectionNotifier.new,
    );

/// Shows the snackbar for every [uploadRejectionProvider] report. Put it
/// inside the app's `MaterialApp.builder`, so it sees the root
/// `ScaffoldMessenger`; [router] runs the action.
class UploadRejectionHost extends ConsumerWidget {
  const UploadRejectionHost({
    super.key,
    required this.router,
    required this.child,
  });

  final GoRouter router;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(uploadRejectionProvider, (_, next) {
      if (next != null) {
        showUploadRejection(context, next.error, router: router);
      }
    });
    return child;
  }
}
