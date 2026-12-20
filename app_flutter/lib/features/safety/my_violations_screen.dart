import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/violations/violation.dart';
import 'package:photobooking/data/violations/violations_providers.dart';
import 'package:photobooking/features/safety/upload_rejected.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S20.03 "Vi phạm của tôi" (be#84): why photos were blocked, the penalty in
/// force and how long it lasts, and a once-only appeal inside 14 days.
class MyViolationsScreen extends ConsumerWidget {
  const MyViolationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(myViolationsProvider);
    return ScreenCode(
      ScreenCodes.myViolations,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(l.violationsTitle),
          ),
          body: AsyncView<MyViolations>(
            value: async,
            isEmpty: (v) => v.items.isEmpty,
            empty: (context) => Center(
              child: EmptyState(
                title: l.violationsEmptyTitle,
                body: l.violationsEmptyBody,
              ),
            ),
            error: (context, _, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.violationsLoadFailed),
                  const SizedBox(height: AppSpace.s2),
                  AppButton.outline(
                    l.violationsRetry,
                    onPressed: () => ref.invalidate(myViolationsProvider),
                  ),
                ],
              ),
            ),
            data: (context, v) => _Body(data: v),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.data});

  final MyViolations data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final upload = data.penalties.uploadSuspendedAt(now);
    final orders = data.penalties.ordersPausedAt(now);
    final next = switch (data.activeCount + 1) {
      <= 2 => l.violationsNextWarning,
      3 => l.violationsNextUploadLock,
      4 => l.violationsNextOrdersPause,
      _ => l.violationsNextStaffReview,
    };
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        if (upload != null) ...[
          ViolationWarnCard(
            key: const Key('violations-upload-banner'),
            icon: AppIcons.noPhotography,
            title: l.violationsUploadLocked(uploadUntilLabel(l, upload, now)),
            body: l.violationsUploadLockedBody,
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        if (orders != null) ...[
          ViolationWarnCard(
            key: const Key('violations-orders-banner'),
            icon: AppIcons.noPhotography,
            title: l.violationsOrdersPaused(formatDayMonth(toVn(orders))),
            body: l.violationsOrdersPausedBody,
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
          child: Text.rich(
            TextSpan(
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              children: [
                TextSpan(text: '${l.violationsRuleIntro} $next '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: InkWell(
                    key: const Key('violations-rules-link'),
                    onTap: () => context.push(kContactRulesPath),
                    child: Text(
                      l.violationsRulesLink,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        GlassCard(
          highlight: false,
          child: Column(
            children: [
              for (var i = 0; i < data.items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.2,
                    ),
                  ),
                _ViolationRow(violation: data.items[i], now: now),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

String _kindLabel(AppLocalizations l, String kind) => switch (kind) {
  'phone' => l.violationsKindPhone,
  'email' => l.violationsKindEmail,
  'link' => l.violationsKindLink,
  'zalo' => l.violationsKindZalo,
  'social' => l.violationsKindSocial,
  'qr' => l.violationsKindQr,
  _ => kind,
};

String _levelLabel(AppLocalizations l, int level) => switch (level) {
  <= 1 => l.violationsLevel1,
  2 => l.violationsLevel2,
  3 => l.violationsLevel3,
  4 => l.violationsLevel4,
  _ => l.violationsLevel5,
};

class _ViolationRow extends ConsumerWidget {
  const _ViolationRow({required this.violation, required this.now});

  final ContactViolation violation;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = violation;
    final kind = _kindLabel(l, v.kind);
    final title = v.source == ViolationSource.image
        ? l.violationsRowImage(kind)
        : l.violationsRowText(kind);
    final canAppeal = v.source == ViolationSource.image && v.canAppealAt(now);
    final tail = v.isVoided
        ? l.violationsVoidedNote
        : switch (v.appealStatus) {
            AppealStatus.none =>
              v.appealDeadline.isAfter(now)
                  ? l.violationsAppealUntil(
                      formatDayMonth(toVn(v.appealDeadline)),
                    )
                  : l.violationsAppealExpired,
            _ => null,
          };
    final meta = [
      l.violationsMeta(formatDayMonth(toVn(v.createdAt)), v.evidence),
      ?tail,
    ].join(' · ');
    final status = v.isVoided
        ? l.violationsVoided
        : switch (v.appealStatus) {
            AppealStatus.pending => l.violationsAppealPending,
            AppealStatus.upheld => l.violationsAppealUpheld,
            AppealStatus.voided => l.violationsVoided,
            AppealStatus.none => _levelLabel(l, v.level),
          };
    return Opacity(
      opacity: v.isVoided ? 0.7 : 1,
      child: Padding(
        key: Key('violation-${v.id}'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    meta,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (canAppeal)
                    InkWell(
                      key: Key('violation-appeal-${v.id}'),
                      onTap: () => _appeal(context, ref),
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s1),
                        child: Text(
                          l.violationsAppealAction,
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
            const SizedBox(width: AppSpace.s2),
            _StatusPill(
              key: Key('violation-status-${v.id}'),
              label: status,
              good: v.isVoided || v.appealStatus == AppealStatus.voided,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _appeal(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final sent = await showAppSheet<bool>(
      context,
      builder: (_) => ScreenCode(
        ScreenCodes.myViolations,
        child: AppealSheet(violation: violation),
      ),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.violationsAppealSent)));
    }
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({super.key, required this.label, required this.good});

  final String label;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = good ? AppColors.success : theme.colorScheme.onSurfaceVariant;
    // Capped so a long label wraps instead of squeezing the row at 1.3x.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 104),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s2,
            vertical: AppSpace.s1,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// S20.03-appeal: an optional note (at most 300 characters) and one tap. Pops
/// true once the appeal was sent.
class AppealSheet extends ConsumerStatefulWidget {
  const AppealSheet({super.key, required this.violation});

  final ContactViolation violation;

  @override
  ConsumerState<AppealSheet> createState() => _AppealSheetState();
}

class _AppealSheetState extends ConsumerState<AppealSheet> {
  static const _maxNote = 300;

  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(violationsRepositoryProvider)
          .appeal(widget.violation.id, note: _note.text);
      // The realtime topic refreshes the list; do not wait for it.
      ref.invalidate(myViolationsProvider);
      if (mounted) Navigator.of(context).pop(true);
    } on AppealException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (e.failure) {
          AppealFailure.alreadyAppealed => l.violationsAppealAlready,
          AppealFailure.deadlinePassed => l.violationsAppealLate,
          _ => l.violationsAppealFailed,
        };
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l.violationsAppealFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = widget.violation;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.violationsAppealTitle(formatDayMonth(toVn(v.createdAt))),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            Text('"${v.evidence}". ${l.violationsAppealIntro}', style: muted),
            const SizedBox(height: AppSpace.s3),
            Text(
              l.violationsAppealNoteLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpace.s1),
            TextField(
              key: const Key('appeal-note'),
              controller: _note,
              enabled: !_busy,
              minLines: 3,
              maxLines: 5,
              inputFormatters: [LengthLimitingTextInputFormatter(_maxNote)],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                l.violationsAppealCount(_note.text.characters.length),
                key: const Key('appeal-count'),
                style: muted,
              ),
            ),
            Text(l.violationsAppealOnce, style: muted),
            if (_error != null) ...[
              const SizedBox(height: AppSpace.s2),
              Text(
                _error!,
                key: const Key('appeal-error'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpace.s3),
            AppButton.primary(
              l.violationsAppealSend,
              key: const Key('appeal-send'),
              loading: _busy,
              onPressed: _busy ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}
