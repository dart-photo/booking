// lib/features/staff/inbox/staff_inbox_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_controller.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_text.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_polling.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// How often S23.06 reads the list again while it is on screen.
const staffInboxRefreshEvery = Duration(seconds: 30);

/// How long a customer may wait for an answer, as on the dashboard.
const staffReplyLateAfter = Duration(hours: 12);

/// S23.06 "Hộp thư": who waits longest comes first. Lives inside `StaffGate`,
/// which removes it when the access is not open.
class StaffInboxScreen extends ConsumerWidget {
  const StaffInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    final access = backOfficeAccessFor(
      ref.watch(backOfficeAccessProvider),
      uid,
    );
    return uid != null && access is BackOfficeOpen
        ? _Inbox(key: ValueKey((uid, access.role)), uid: uid, role: access.role)
        : const SizedBox.shrink();
  }
}

class _Inbox extends ConsumerStatefulWidget {
  const _Inbox({super.key, required this.uid, required this.role});

  final String uid;
  final BackOfficeRole role;

  @override
  ConsumerState<_Inbox> createState() => _InboxState();
}

class _InboxState extends ConsumerState<_Inbox> with StaffPolling<_Inbox> {
  // Sales may not read disputes.
  late final _inbox = staffInboxProvider((
    uid: widget.uid,
    helpOnly: widget.role == BackOfficeRole.sales,
  ));

  StaffInboxController get _controller => ref.read(_inbox.notifier);

  @override
  Duration get pollEvery => staffInboxRefreshEvery;

  @override
  DateTime? get lastReadAt => ref.read(_inbox).readAt;

  @override
  Future<void> poll() => _controller.refresh();

  Future<void> _pull() async {
    await _controller.refresh();
    if (!mounted) return;
    final error = ref.read(_inbox).error;
    final text = error == null
        ? null
        : staffFailureText(context.l10n, staffFailureOf(error));
    if (text == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _open(StaffThread thread) async {
    await context.push<void>(
      '$staffHomePath/${StaffQueue.inbox.name}/'
      '${Uri.encodeComponent(thread.id)}',
    );
    // It may have been taken, answered or closed there.
    if (mounted) unawaited(_controller.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(_inbox);
    final awaiting = state.counts?.awaiting;
    final rows = state.rows;
    final error = state.error;
    return StaffScaffold(
      code: ScreenCodes.staffSupportInbox,
      title: l.s23_queueInbox,
      error: error,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s2,
              AppSpace.s4,
              AppSpace.s2,
            ),
            child: SegmentedTabs<StaffInboxFilter>(
              value: state.filter,
              onChanged: _controller.show,
              options: [
                SegmentOption(
                  value: StaffInboxFilter.awaiting,
                  label: awaiting == null
                      ? l.s2306_tabAwaiting
                      : l.s2306_tabAwaitingCount(awaiting),
                ),
                SegmentOption(
                  value: StaffInboxFilter.mine,
                  label: l.s2306_tabMine,
                ),
                SegmentOption(
                  value: StaffInboxFilter.closed,
                  label: l.s2306_tabClosed,
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<StaffThread>>(
              key: ValueKey(state.filter),
              value: rows != null
                  ? AsyncData(rows)
                  : error != null
                  ? AsyncError(error, StackTrace.empty)
                  : const AsyncLoading(),
              skeleton: (_) => const _InboxSkeleton(),
              onRetry: () => unawaited(_controller.refresh()),
              data: (context, rows) => RefreshIndicator(
                onRefresh: _pull,
                child: rows.isEmpty
                    ? _Empty(filter: state.filter)
                    : _list(rows, state),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<StaffThread> rows, StaffInboxState state) =>
      ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s6),
        itemCount: rows.length + (state.next == null ? 0 : 1),
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => i == rows.length
            ? _NextPage(
                key: ValueKey(state.next),
                failed: state.error != null,
                onLoad: () => unawaited(_controller.loadMore()),
              )
            : _ThreadRow(
                rows[i],
                key: Key('staff-thread-${rows[i].id}'),
                uid: widget.uid,
                onTap: () => unawaited(_open(rows[i])),
              ),
      );
}

/// Loads the next page when it comes into view; a button after a failure.
class _NextPage extends StatefulWidget {
  const _NextPage({super.key, required this.failed, required this.onLoad});

  final bool failed;
  final VoidCallback onLoad;

  @override
  State<_NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<_NextPage> {
  @override
  void initState() {
    super.initState();
    if (!widget.failed) _load();
  }

  @override
  void didUpdateWidget(_NextPage old) {
    super.didUpdateWidget(old);
    // A refresh went through since: the page can be asked for again.
    if (old.failed && !widget.failed) _load();
  }

  void _load() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoad();
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s3),
    child: Center(
      child: widget.failed
          ? AppButton.text(
              context.l10n.s2306_loadMore,
              onPressed: widget.onLoad,
            )
          : const DotRingLoader(size: LoaderSize.inline),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filter});

  final StaffInboxFilter filter;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Scrolls, so that it can be pulled to refresh.
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          child: EmptyState(
            title: switch (filter) {
              StaffInboxFilter.awaiting => l.s2306_emptyAwaiting,
              StaffInboxFilter.mine => l.s2306_emptyMine,
              StaffInboxFilter.closed => l.s2306_emptyClosed,
            },
          ),
        ),
      ],
    );
  }
}

/// One conversation (mock `.crow`): who, the last message, the kind, and how
/// long they have waited.
class _ThreadRow extends ConsumerWidget {
  const _ThreadRow(
    this.thread, {
    super.key,
    required this.uid,
    required this.onTap,
  });

  final StaffThread thread;
  final String uid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final name = staffThreadName(l, thread);
    final at = thread.lastMessageAt ?? thread.createdAt;
    final meta = [
      staffThreadKind(l, thread),
      ?staffSenderRole(l, thread.lastSenderRole),
      if (thread.assigneeId != null)
        thread.assigneeId == uid ? l.s2306_mine : l.s2306_taken,
    ].join(' · ');
    // Only a thread that waits for staff can be late.
    final when = thread.open && thread.awaitingStaff
        ? OverdueLabel(since: at, lateAfter: staffReplyLateAfter)
        : Text(
            staffMessageTime(at, ref.watch(clockProvider)()),
            style: theme.textTheme.bodySmall,
          );
    // Large text leaves no room at the side.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s3,
            ),
            child: Row(
              children: [
                AppAvatar(name: name, decorative: true),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: stacked ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (thread.preview case final preview?
                          when preview.isNotEmpty)
                        Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      Text(meta, style: theme.textTheme.bodySmall),
                      if (stacked) when,
                    ],
                  ),
                ),
                if (!stacked) ...[const SizedBox(width: AppSpace.s3), when],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InboxSkeleton extends StatelessWidget {
  const _InboxSkeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [for (var i = 0; i < 6; i++) ConversationRow.skeleton()],
      ),
    ),
  );
}
