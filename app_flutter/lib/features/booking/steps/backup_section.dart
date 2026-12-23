// lib/features/booking/steps/backup_section.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/features/booking/backup_candidates_provider.dart';
import 'package:photobooking/features/booking/booking_flow_controller.dart';

/// #430 S04.03 "Thợ dự phòng (tuỳ chọn)": photographers free on the chosen day
/// at the same or a lower price, each with a toggle chip (never a primary
/// button: the pay button stays the screen's one primary action). Up to three
/// rows, the rest behind "Xem thêm". When the main photographer declines or
/// does not answer in time, the server moves the paid booking to the first
/// chosen backup that can still take it.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key, required this.args, required this.query});

  final BookingFlowArgs args;
  final BackupQuery query;

  /// Rows shown before "Xem thêm".
  static const visibleRows = 3;

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final queue = ref.watch(bookingQueueConfigProvider);
    final candidates = ref.watch(backupCandidatesProvider(widget.query));
    Widget emptyLine(BuildContext _) => Text(
      l10n.bookBackupEmpty,
      key: const Key('book-backups-empty'),
      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
    );

    return GlassCard(
      key: const Key('book-backups'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIcon(AppIcons.people, size: 18, color: muted),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    l10n.bookBackupTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              l10n.bookBackupHint(queue.backupAcceptMinutes),
              style: theme.textTheme.bodySmall?.copyWith(
                color: muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            AsyncView<List<BackupCandidate>>(
              value: candidates,
              loaderSize: LoaderSize.inline,
              skeleton: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 2; i++)
                    AppOptionTile.skeleton(withThumb: true),
                ],
              ),
              isEmpty: (list) => list.isEmpty,
              empty: emptyLine,
              // Backups are optional: a failed read reads as "none" and
              // never blocks the payment.
              error: (context, _, _) => emptyLine(context),
              data: (context, list) => _rows(context, list, queue.maxBackups),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rows(BuildContext context, List<BackupCandidate> list, int max) {
    final l10n = context.l10n;
    final state = ref.watch(bookingFlowControllerProvider(widget.args));
    final ctl = ref.read(bookingFlowControllerProvider(widget.args).notifier);
    final chosen = {for (final b in state.backups) b.photographer.id};
    final full = chosen.length >= max;
    final shown = _expanded || list.length <= BackupSection.visibleRows
        ? list
        : list.take(BackupSection.visibleRows).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in shown)
          _BackupRow(
            candidate: c,
            selected: chosen.contains(c.photographer.id),
            enabled: !state.busy && (chosen.contains(c.photographer.id) || !full),
            onToggle: () => ctl.toggleBackup(c),
          ),
        if (shown.length < list.length)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton.text(
              l10n.bookBackupMore,
              onPressed: () => setState(() => _expanded = true),
            ),
          ),
      ],
    );
  }
}

class _BackupRow extends StatelessWidget {
  const _BackupRow({
    required this.candidate,
    required this.selected,
    required this.enabled,
    required this.onToggle,
  });

  final BackupCandidate candidate;
  final bool selected;
  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final p = candidate.photographer;
    final meta = [
      candidate.serviceName,
      formatMoney(candidate.price),
      if (p.responseMinutes case final m?) l10n.bookBackupResponse(m),
    ].join(' · ');
    return Padding(
      key: Key('book-backup-row-${p.id}'),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s1),
      child: Row(
        children: [
          AppAvatar(
            url: p.avatarUrl,
            name: p.displayName,
            size: AppAvatarSize.sm,
            decorative: true,
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  meta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          AppChip(
            key: Key('book-backup-${p.id}'),
            kind: AppChipKind.context,
            label: selected ? l10n.bookBackupPicked : l10n.bookBackupPick,
            semanticsLabel: l10n.bookBackupPickLabel(p.displayName),
            selected: selected,
            enabled: enabled,
            onChanged: (_) => onToggle(),
          ),
        ],
      ),
    );
  }
}
