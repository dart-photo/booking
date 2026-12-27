// lib/features/staff/inbox/staff_thread_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/data/support/support_thread.dart'
    show SupportSenderRole;
import 'package:photobooking/features/staff/inbox/close_thread_sheet.dart';
import 'package:photobooking/features/staff/inbox/note_sheet.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_controller.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_text.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_polling.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// How often an open thread asks for new messages.
const staffThreadRefreshEvery = Duration(seconds: 10);

/// S23.06-chat: take the conversation, then answer as "Hỗ trợ". Lives inside
/// `StaffGate`, which removes it when the access is not open.
class StaffThreadScreen extends ConsumerWidget {
  const StaffThreadScreen({super.key, required this.threadId, this.draft});

  final String threadId;

  /// Fills the reply box; nothing is sent by itself.
  final String? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    final access = backOfficeAccessFor(
      ref.watch(backOfficeAccessProvider),
      uid,
    );
    if (uid == null || access is! BackOfficeOpen) {
      return const SizedBox.shrink();
    }
    final thread = (uid: uid, threadId: threadId);
    return _Thread(
      key: ValueKey(thread),
      thread: thread,
      myName: access.displayName,
      draft: draft,
    );
  }
}

/// Below this height the line about the thread gives way to the messages.
const _contextMinHeight = 300.0;

enum _MenuAction { notes, release, close }

class _Thread extends ConsumerStatefulWidget {
  const _Thread({
    super.key,
    required this.thread,
    required this.myName,
    required this.draft,
  });

  final StaffThreadKey thread;
  final String? myName;
  final String? draft;

  @override
  ConsumerState<_Thread> createState() => _ThreadState();
}

class _ThreadState extends ConsumerState<_Thread> with StaffPolling<_Thread> {
  late final _provider = staffThreadProvider(widget.thread);
  late final _text = TextEditingController(text: widget.draft);
  final _focus = FocusNode();

  StaffThreadController get _controller => ref.read(_provider.notifier);

  @override
  Duration get pollEvery => staffThreadRefreshEvery;

  @override
  DateTime? get lastReadAt => ref.read(_provider).readAt;

  @override
  Future<void> poll() => _controller.refresh();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _report(Object? error) => reportStaffFailure(
    context,
    ref,
    error,
    notEligible: context.l10n.s2306_ended,
  );

  Future<void> _claim() async {
    final error = await _controller.claim(widget.myName);
    if (!mounted) return;
    if (error == null) {
      // The reply box is there with the next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    } else if (staffFailureOf(error) != StaffFailure.handledElsewhere) {
      // A lost race is told in place of the button.
      await _report(error);
    }
  }

  Future<void> _reply() async {
    final body = _text.text;
    if (!_controller.canReply(body)) return;
    final sending = _controller.reply(body);
    _text.clear();
    final error = await sending;
    if (mounted) await _report(error);
  }

  Future<void> _retry(String id) async {
    final error = await _controller.retry(id);
    if (mounted) await _report(error);
  }

  Future<void> _onMenu(_MenuAction action) async {
    switch (action) {
      case _MenuAction.notes:
        await showStaffNoteSheet(
          context,
          thread: widget.thread,
          myName: widget.myName,
        );
      case _MenuAction.close:
        await showCloseThreadSheet(context, thread: widget.thread);
      case _MenuAction.release:
        final error = await _controller.release();
        if (mounted) await _report(error);
    }
  }

  Widget _menu(StaffThreadState state, StaffThreadDetail detail) {
    final l = context.l10n;
    final holds = detail.thread.assigneeId == widget.thread.uid;
    final open = detail.thread.open;
    final notes = detail.notes.length;
    return PopupMenuButton<_MenuAction>(
      key: const Key('staff-thread-more'),
      tooltip: l.photoMoreOptions,
      icon: const AppIcon(AppIcons.more),
      onSelected: (action) => unawaited(_onMenu(action)),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _MenuAction.notes,
          child: Text(notes == 0 ? l.s2306_notes : l.s2306_notesCount(notes)),
        ),
        if (holds && open)
          PopupMenuItem(
            value: _MenuAction.release,
            enabled: state.canWrite,
            child: Text(l.s2306_release),
          ),
        if (holds && open && !detail.thread.isDispute)
          PopupMenuItem(
            value: _MenuAction.close,
            enabled: state.canWrite,
            child: Text(l.s2306_close),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(_provider);
    final detail = state.detail;
    final error = state.error;
    return StaffScaffold(
      code: ScreenCodes.staffSupportInbox,
      codeLabel: 'chat',
      title: detail == null
          ? l.s23_queueInbox
          : staffThreadName(l, detail.thread),
      error: error,
      action: detail == null ? null : _menu(state, detail),
      body: AsyncView<StaffThreadDetail>(
        value: detail != null
            ? AsyncData(detail)
            : error != null
            ? AsyncError(error, StackTrace.empty)
            : const AsyncLoading(),
        skeleton: (_) => const _ThreadSkeleton(),
        error: (context, error, _) => Center(
          child: ErrorState(
            message:
                staffFailureText(l, staffFailureOf(error)) ??
                errorMessage(error, l),
            onRetry: () => unawaited(_controller.refresh()),
          ),
        ),
        data: (context, detail) => LayoutBuilder(
          builder: (context, constraints) {
            // Large text and the keyboard leave little: the messages keep a
            // part of it, and the reply box scrolls.
            final height = constraints.maxHeight;
            return Column(
              children: [
                if (height >= _contextMinHeight)
                  _Context(detail: detail, uid: widget.thread.uid),
                Expanded(
                  child: _Messages(
                    detail: detail,
                    replies: state.replies,
                    onRetry:
                        state.modeFor(widget.thread.uid) == StaffThreadMode.mine
                        ? (id) => unawaited(_retry(id))
                        : null,
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: height * 0.5),
                  child: _footer(state, detail),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _footer(StaffThreadState state, StaffThreadDetail detail) {
    final l = context.l10n;
    final name = detail.assigneeName ?? l.s2306_colleague;
    return AppFooterBar(
      child: switch (state.modeFor(widget.thread.uid)) {
        StaffThreadMode.unclaimed => AppButton.primary(
          l.s2306_claim,
          loading: state.busy,
          onPressed: state.canWrite ? () => unawaited(_claim()) : null,
        ),
        StaffThreadMode.mine => _ReplyBox(
          controller: _text,
          focusNode: _focus,
          reopens: !detail.thread.open,
          enabled: state.canWrite,
          onSend: () => unawaited(_reply()),
        ),
        StaffThreadMode.others => _FooterText(
          state.lostRace ? l.s2306_takenBy(name) : l.s2306_heldBy(name),
        ),
        StaffThreadMode.ended || null => _FooterText(l.s2306_ended),
      },
    );
  }
}

/// Mock `.ctx`: the kind, and who handles it.
class _Context extends StatelessWidget {
  const _Context({required this.detail, required this.uid});

  final StaffThreadDetail detail;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final thread = detail.thread;
    // In a help thread the customer or provider is the only other person.
    final role = thread.isDispute
        ? null
        : detail.messages
              .map((m) => staffSenderRole(l, m.senderRole))
              .nonNulls
              .lastOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s2,
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.s2,
          children: [
            Text(
              [staffThreadKind(l, thread), ?role].join(' · '),
              style: theme.textTheme.bodyMedium,
            ),
            if (thread.assigneeId == uid)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: dark
                      ? AppColorsDark.successSubtle
                      : AppColors.successSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s2,
                    vertical: AppSpace.s1,
                  ),
                  child: Text(
                    l.s2306_mine,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: dark ? AppColorsDark.success : AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The messages, newest at the bottom, then the replies on their way.
/// Internal notes are never here.
class _Messages extends StatelessWidget {
  const _Messages({
    required this.detail,
    required this.replies,
    required this.onRetry,
  });

  final StaffThreadDetail detail;
  final List<StaffReply> replies;

  /// Null when this user may not reply (any more).
  final ValueChanged<String>? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final messages = detail.messages;
    if (messages.isEmpty && replies.isEmpty) {
      return EmptyState(title: l.s2306_noMessages);
    }
    final total = messages.length + replies.length;
    return ListView.builder(
      key: const Key('staff-messages'),
      // Opens at, and stays with, the newest message.
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      itemCount: total + (detail.cut ? 1 : 0),
      itemBuilder: (context, fromEnd) {
        final i = total - 1 - fromEnd;
        if (i < 0) {
          return ChatBubble(
            content: SystemContent(l.s2306_newestOnly(messages.length)),
            mine: false,
          );
        }
        return i < messages.length
            ? _Message(
                messages[i],
                key: Key('staff-message-${messages[i].id}'),
                named: detail.thread.isDispute,
              )
            : _Reply(
                replies[i - messages.length],
                key: Key('staff-message-${replies[i - messages.length].id}'),
                onRetry: onRetry,
              );
      },
    );
  }
}

class _Message extends ConsumerWidget {
  const _Message(this.message, {super.key, required this.named});

  final StaffMessage message;

  /// Whether to say who wrote it: a dispute has two sides.
  final bool named;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final role = message.senderRole;
    if (role == SupportSenderRole.system) {
      return ChatBubble(content: SystemContent(message.body), mine: false);
    }
    final staff = role == SupportSenderRole.staff;
    final time = staffMessageTime(
      message.createdAt,
      ref.watch(clockProvider)(),
    );
    return _Bubble(
      body: message.body,
      mine: staff,
      senderName: named && !staff
          ? [message.senderName, ?staffSenderRole(l, role)].join(' · ')
          : null,
      caption: Text(staff ? l.s2306_sentAs(time) : time),
    );
  }
}

class _Reply extends StatelessWidget {
  const _Reply(this.reply, {super.key, required this.onRetry});

  final StaffReply reply;
  final ValueChanged<String>? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final failed = reply.status == StaffReplyStatus.failed;
    final retry = onRetry;
    return _Bubble(
      body: reply.body,
      mine: true,
      state: failed ? BubbleSendState.sent : BubbleSendState.sending,
      caption: failed
          ? Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s2,
              children: [
                Text(
                  l.s2306_notSent,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                if (retry != null)
                  AppButton.text(
                    l.s2306_resend,
                    size: AppButtonSize.small,
                    onPressed: () => retry(reply.id),
                  ),
              ],
            )
          : Text(l.s2306_sending),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.body,
    required this.mine,
    this.state = BubbleSendState.sent,
    this.senderName,
    required this.caption,
  });

  final String body;
  final bool mine;
  final BubbleSendState state;
  final String? senderName;
  final Widget caption;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: mine
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      ChatBubble(
        content: TextContent(body),
        mine: mine,
        state: state,
        senderName: senderName,
      ),
      DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.bodySmall,
        child: caption,
      ),
    ],
  );
}

class _FooterText extends StatelessWidget {
  const _FooterText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}

/// The reply box. Not `ChatComposer`: this one has the limit of the server, a
/// 48dp button, and keeps what is typed out of the keyboard's memory. While
/// [enabled] is false typing goes on and only sending is off.
class _ReplyBox extends StatelessWidget {
  const _ReplyBox({
    required this.controller,
    required this.focusNode,
    required this.reopens,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool reopens;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        final length = value.text.trim().characters.length;
        final tooLong = length > staffMessageMax;
        final canSend = enabled && length > 0 && !tooLong;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (reopens)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                child: Text(
                  l.s2306_reopens,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            Flexible(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('staff-reply-field'),
                      controller: controller,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      enableIMEPersonalizedLearning: false,
                      decoration: InputDecoration(
                        hintText: l.s2306_replyHint,
                        hintMaxLines: 1,
                        errorText: tooLong
                            ? l.s23_reasonCount(length, staffMessageMax)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Opacity(
                    opacity: canSend ? 1 : 0.4,
                    child: CtaSurface(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: IconButton(
                        key: const Key('staff-reply-send'),
                        tooltip: l.s2306_send,
                        constraints: const BoxConstraints.tightFor(
                          width: AppSpace.s12,
                          height: AppSpace.s12,
                        ),
                        onPressed: canSend ? onSend : null,
                        icon: const AppIcon(
                          AppIcons.forward,
                          color: AppColors.ctaForeground,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ThreadSkeleton extends StatelessWidget {
  const _ThreadSkeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          for (var i = 0; i < 6; i++) ChatBubble.skeleton(mine: i.isOdd),
        ],
      ),
    ),
  );
}
