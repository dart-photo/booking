import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_providers.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/safety/safety_providers.dart';
import 'package:photobooking/features/booking/booking_features.dart';
import 'package:photobooking/features/booking/booking_parties.dart';
import 'package:photobooking/features/chat/chat_bubble_mapping.dart';
import 'package:photobooking/features/chat/chat_controller.dart';
import 'package:photobooking/features/chat/group_members_sheet.dart';
import 'package:photobooking/features/chat/widgets/context_card.dart';
import 'package:photobooking/features/chat/widgets/quick_actions.dart';
import 'package:photobooking/features/chat/widgets/reschedule_sheet.dart';
import 'package:photobooking/features/safety/block_confirm.dart';
import 'package:photobooking/features/safety/report_sheet.dart';
import 'package:photobooking/features/safety/upload_rejected.dart';
import 'package:photobooking/l10n/app_localizations.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.chatId,
    this.serviceId,
    this.initialReschedule = false,
  });

  final String chatId;
  final String? serviceId;
  final bool initialReschedule;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _openedReschedule = false;
  bool _isLoadingOlder = false;
  final List<ChatMessage> _olderMessages = [];

  /// The composer's text: a message refused as `contact_leak` is put back
  /// here so the draft is not lost.
  final TextEditingController _draft = TextEditingController();

  /// Set once the thread was seen as a group chat (S07.01 group variant).
  bool _isGroup = false;
  bool _leaving = false;

  /// Who wrote a message that is not mine. A studio booking chat has three
  /// members (customer, studio, assignee): each message is named after its
  /// own sender, so the studio and its assignee are told apart; a two-member
  /// chat names the counterpart as before.
  String _senderName(
    String? senderId,
    ChatThread thread,
    String counterpartId,
    String counterpartName,
    AppLocalizations l10n,
  ) {
    if (senderId == null || senderId == counterpartId) return counterpartName;
    return ref.watch(partyProfileProvider(senderId)).value?.displayName ??
        (thread.isProviderSide(senderId)
            ? l10n.profileRolePhotographer
            : l10n.profileRoleCustomer);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(chatRepositoryProvider).markRead(widget.chatId);
      if (widget.initialReschedule && !_openedReschedule) {
        _openedReschedule = true;
        _handleOpenReschedule();
      }
    });

    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _draft.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 40 &&
        !_isLoadingOlder) {
      _loadOlderMessages();
    }
  }

  Future<void> _loadOlderMessages() async {
    final streamMsgs =
        ref.read(chatMessagesProvider(widget.chatId)).value ?? [];
    final all = [..._olderMessages, ...streamMsgs];
    if (all.isEmpty) return;

    all.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final oldest = all.first.createdAt;

    setState(() => _isLoadingOlder = true);
    try {
      final older = await ref
          .read(chatRepositoryProvider)
          .olderMessages(widget.chatId, before: oldest);
      if (mounted && older.isNotEmpty) {
        setState(() {
          _olderMessages.insertAll(0, older);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoadingOlder = false);
      }
    }
  }

  Future<void> _handleOpenReschedule() async {
    final thread = ref.read(chatThreadProvider(widget.chatId)).value;
    if (thread == null || thread.bookingId == null) return;
    final booking = ref.read(bookingProvider(thread.bookingId!)).value;
    // A studio booking cannot be moved (the reschedule callable refuses it).
    if (booking == null || booking.studio != null) return;

    final res = await showRescheduleSheet(
      context,
      photographerId: thread.photographerId,
      booking: booking,
    );

    if (res != null && mounted) {
      final controller = ref.read(
        chatControllerProvider(widget.chatId).notifier,
      );
      await controller.proposeReschedule(
        bookingId: booking.id,
        day: res.day,
        start: res.start,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentUserId = ref.watch(authStateProvider).value?.uid ?? '';
    final threadAsync = ref.watch(chatThreadProvider(widget.chatId));
    final messagesAsync = ref.watch(chatMessagesProvider(widget.chatId));
    final controllerState = ref.watch(chatControllerProvider(widget.chatId));
    final controller = ref.watch(
      chatControllerProvider(widget.chatId).notifier,
    );
    final bookingFeatures = ref.watch(bookingFeaturesProvider);
    final now = ref.watch(clockProvider)();

    ref.listen(chatControllerProvider(widget.chatId), (prev, next) {
      final code = next.errorCode;
      if (code == null || next.errorSeq == prev?.errorSeq) return;
      if (code == ChatErrorCode.contactLeak && next.rejectedText != null) {
        _restoreDraft(next.rejectedText!);
      }
      if (code == ChatErrorCode.imageContact ||
          code == ChatErrorCode.uploadSuspended) {
        showUploadRejection(
          context,
          ChatException(code, null, next.errorUntil),
        );
        return;
      }
      _showError(code);
    });

    _isGroup = threadAsync.value?.kind == ChatKind.group || _isGroup;
    if (_isGroup) {
      // Removed or left: the next read answers 403 (be#137 D7).
      void onRead(AsyncValue<Object?>? _, AsyncValue<Object?> next) {
        if (next.hasError) _onGroupReadError(next.error);
      }

      ref.listen(chatMembersProvider(widget.chatId), onRead);
      ref.listen(chatThreadProvider(widget.chatId), onRead);
      ref.listen(chatMessagesProvider(widget.chatId), onRead);
      // A member system line changes who the names belong to.
      ref.listen(chatMessagesProvider(widget.chatId), (prev, next) {
        int joins(AsyncValue<List<ChatMessage>> v) => [
          for (final m in v.value ?? const <ChatMessage>[])
            if (m.system?.isGroupEvent == true) m.id,
        ].length;
        if (prev != null && joins(prev) != joins(next)) {
          ref.invalidate(chatMembersProvider(widget.chatId));
        }
      });
    }

    return ScreenCode(
      ScreenCodes.chat,
      child: Scaffold(
        appBar: _buildAppBar(context, threadAsync.value, currentUserId, l10n),
        body: AsyncView<ChatThread?>(
          value: threadAsync,
          skeleton: (_) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s3,
                  vertical: AppSpace.s2,
                ),
                child: BookingCard.skeleton(size: BookingCardSize.compact),
              ),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < 6; i++)
                      ChatBubble.skeleton(mine: i.isOdd),
                  ],
                ),
              ),
            ],
          ),
          data: (context, thread) {
            if (thread == null) {
              return Center(child: Text(l10n.chatNotFound));
            }

            // Sync controller with stream messages
            messagesAsync.whenData((msgs) {
              controller.syncWithStream(msgs);
              ref.read(chatRepositoryProvider).markRead(widget.chatId);
            });

            final bookingAsync = thread.bookingId != null
                ? ref.watch(bookingProvider(thread.bookingId!))
                : const AsyncValue<Booking?>.data(null);
            final booking = bookingAsync.value;

            // Merge stream messages, older loaded messages, and local pending messages
            final streamMsgs = messagesAsync.value ?? [];
            final combinedMap = <String, ChatMessage>{};
            for (final m in _olderMessages) {
              combinedMap[m.id] = m;
            }
            for (final m in streamMsgs) {
              combinedMap[m.id] = m;
            }
            for (final m in controllerState.pendingMessages) {
              combinedMap[m.id] = m;
            }

            final allMessages = combinedMap.values.toList();
            // Sort ascending by createdAt
            allMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));

            // Reverse for reverse ListView: newest is at index 0 (bottom)
            final reversedMessages = allMessages.reversed.toList();

            final isGroup = thread.kind == ChatKind.group;
            final membersById = {
              for (final m
                  in (isGroup
                          ? ref.watch(chatMembersProvider(widget.chatId))
                          : const AsyncValue<List<ChatMember>>.data([]))
                      .value ??
                      const <ChatMember>[])
                m.userId: m,
            };
            final counterpartId = isGroup
                ? ''
                : thread.counterpartIdOf(currentUserId);
            final counterpartProfile = isGroup
                ? null
                : ref.watch(partyProfileProvider(counterpartId)).value;
            final counterpartName =
                counterpartProfile?.displayName ??
                (thread.kind == ChatKind.collab
                    ? l10n.chatKindCollab
                    : currentUserId == thread.customerId
                    ? l10n.profileRolePhotographer
                    : l10n.profileRoleCustomer);

            // Has pending proposal?
            final hasPendingProposal = allMessages.any(
              (m) =>
                  m.system?.kind == 'reschedule_proposal' &&
                  m.system?.answer == null,
            );

            // Read only?
            final isReadOnly =
                thread.readOnlyAt != null && now.isAfter(thread.readOnlyAt!);

            final isBlocked = thread.blockedAt != null;
            final blockIndex = ref.watch(blockIndexProvider).value;
            final blockedByMe = blockIndex?.blockedByMe(counterpartId) ?? false;

            // Closed inquiry?
            final isClosedInquiry = thread.isClosedInquiryAt(now);

            // Inquiry 3-message limit reached?
            final isCustomer = currentUserId == thread.customerId;
            final inquiryLimitReached =
                thread.kind == ChatKind.inquiry &&
                isCustomer &&
                thread.photographerRepliedAt == null &&
                thread.customerMessagesBeforeReply >= 3;

            String? disabledReason;
            if (isBlocked) {
              disabledReason = blockedByMe
                  ? l10n.chatBlockedByMe(counterpartName)
                  : l10n.chatBlocked;
            } else if (inquiryLimitReached) {
              disabledReason = l10n.chatInquiryCap(counterpartName);
            }

            return SafeArea(
              child: Column(
                children: [
                  if (!isGroup)
                    ChatContextCard(
                      thread: thread,
                      serviceId: widget.serviceId,
                    ),
                  if (!(isGroup && isReadOnly))
                  QuickActionsRow(
                    thread: thread,
                    booking: booking,
                    rescheduleEnabled: bookingFeatures.reschedule,
                    hasPendingProposal: hasPendingProposal,
                    onSendLocation: () async {
                      final sent = await controller.sendLocation();
                      if (!sent && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.chatLocationDenied)),
                        );
                      }
                    },
                    onSendRefImage: () => controller.pickAndSendImage(),
                    onReschedule: () => _handleOpenReschedule(),
                    onConfirmPlace: (place) {
                      controller.sendText(l10n.chatConfirmPlaceText(place));
                    },
                  ),
                  Expanded(
                    child: AsyncView<List<ChatMessage>>(
                      value: messagesAsync,
                      skeleton: (_) => Column(
                        children: [
                          for (var i = 0; i < 6; i++)
                            ChatBubble.skeleton(mine: i.isOdd),
                        ],
                      ),
                      data: (context, _) {
                        return ListView.builder(
                          controller: _scrollController,
                          reverse: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s3,
                            vertical: AppSpace.s2,
                          ),
                          itemCount:
                              reversedMessages.length +
                              (_isLoadingOlder ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_isLoadingOlder &&
                                index == reversedMessages.length) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(AppSpace.s2),
                                  child: SignatureLoader(
                                    size: LoaderSize.inline,
                                  ),
                                ),
                              );
                            }

                            final msg = reversedMessages[index];
                            final isMine = msg.senderId == currentUserId;
                            final senderName = isMine
                                ? (ref
                                          .watch(authStateProvider)
                                          .value
                                          ?.displayName ??
                                      l10n.chatMe)
                                : isGroup
                                ? (membersById[msg.senderId]?.displayName ??
                                      msg.senderName ??
                                      '')
                                : _senderName(
                                    msg.senderId,
                                    thread,
                                    counterpartId,
                                    counterpartName,
                                    l10n,
                                  );

                            final systemActions = _buildSystemActions(
                              context,
                              msg,
                              currentUserId,
                              thread,
                              controller,
                              l10n,
                            );

                            // A photo of mine sent from this screen keeps its
                            // local file, so it does not flash empty while the
                            // download URL resolves; any other photo shows its
                            // resolved URL (the stored value is only a path), unless
                            // the message already carries it (HTTP).
                            final isImage = msg.type == MessageType.image;
                            final localPath = !isImage
                                ? null
                                : msg.sendState != MessageSendState.sent
                                ? msg.imagePath
                                : controller.localFileFor(msg.id);
                            final imageUrl = isImage && localPath == null
                                ? (msg.imageUrl ??
                                      (msg.imagePath == null
                                          ? null
                                          : ref
                                                .watch(
                                                  chatImageUrlProvider(
                                                    msg.imagePath!,
                                                  ),
                                                )
                                                .value))
                                : null;

                            final content = bubbleContentOf(
                              msg,
                              imageUrl: imageUrl,
                              localPath: localPath,
                              l: l10n,
                              senderName: senderName,
                              currentUserId: currentUserId,
                              memberNames: {
                                for (final e in membersById.entries)
                                  e.key: e.value.displayName,
                              },
                              systemActions: systemActions,
                            );

                            final bubble = ChatBubble(
                              content: content,
                              mine: isMine,
                              state: sendStateOf(msg.sendState),
                              senderName: isMine || isGroup ? null : senderName,
                              onRetry: () => controller.retryMessage(msg),
                            );
                            // index + 1 is the message before this one.
                            final before = index + 1 < reversedMessages.length
                                ? reversedMessages[index + 1]
                                : null;
                            final startsRun =
                                before == null ||
                                before.type == MessageType.system ||
                                before.senderId != msg.senderId;
                            final bubbleWidget = Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpace.s1,
                              ),
                              child:
                                  isGroup &&
                                      !isMine &&
                                      msg.type != MessageType.system
                                  ? _GroupBubble(
                                      bubble: bubble,
                                      member: membersById[msg.senderId],
                                      name: senderName,
                                      startsRun: startsRun,
                                    )
                                  : bubble,
                            );

                            if (isMine || msg.type == MessageType.system || msg.deletedAt != null || msg.senderId == null) {
                              return bubbleWidget;
                            }

                            return GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onLongPress: () {
                                showReportSheet(
                                  context,
                                  target: ReportTarget.message(
                                    messageId: msg.id,
                                    chatId: widget.chatId,
                                    senderId: msg.senderId!,
                                    senderName: senderName,
                                    text: msg.body ?? (msg.type == MessageType.image ? l10n.chatPhoto : ''),
                                  ),
                                );
                              },
                              child: bubbleWidget,
                            );
                          },
                        );
                      },
                    ),
                  ),
                  // be#18: a 1-1 inquiry/booking chat whose pair has not paid is
                  // locked too, the same banner with 1-1 copy (S07.01-locked).
                  if (!isReadOnly && thread.contactLocked == true)
                    _ContactLockBanner(isGroup: isGroup),
                  if (isReadOnly)
                    Padding(
                      padding: const EdgeInsets.all(AppSpace.s3),
                      child: Text(
                        isGroup ? l10n.chatGroupClosed : l10n.chatReadOnly,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else if (isBlocked) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s3,
                        vertical: AppSpace.s2,
                      ),
                      child: Row(
                        children: [
                          const AppIcon(AppIcons.block, size: 16),
                          const SizedBox(width: AppSpace.s2),
                          Expanded(
                            child: Text(
                              disabledReason ?? '',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          if (blockedByMe) ...[
                            const SizedBox(width: AppSpace.s2),
                            TextButton(
                              onPressed: () => confirmUnblock(
                                context,
                                ref,
                                userId: counterpartId,
                                name: counterpartName,
                              ),
                              child: Text(l10n.blockedUnblock),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ] else ...[
                    if (isClosedInquiry)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s3,
                          vertical: AppSpace.s1,
                        ),
                        child: Text(
                          l10n.chatClosed,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ),
                    ChatComposer(
                      controller: _draft,
                      enabled: disabledReason == null,
                      disabledReason: disabledReason,
                      busy: controllerState.isUploadingImage,
                      onSend: (text) => controller.sendText(text),
                      onPickImage: () => controller.pickAndSendImage(),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    ChatThread? thread,
    String currentUserId,
    AppLocalizations l10n,
  ) {
    if (thread == null) {
      return AppBar();
    }
    if (thread.kind == ChatKind.group) {
      return _buildGroupAppBar(context, thread, l10n);
    }

    final counterpartId = thread.counterpartIdOf(currentUserId);
    final counterpartProfile = ref
        .watch(partyProfileProvider(counterpartId))
        .value;
    final counterpartName =
        counterpartProfile?.displayName ??
        (thread.kind == ChatKind.collab
            ? l10n.chatKindCollab
            : currentUserId == thread.customerId
            ? l10n.profileRolePhotographer
            : l10n.profileRoleCustomer);
    final avatarUrl = counterpartProfile?.avatarUrl;
    final canViewProfile =
        thread.kind == ChatKind.inquiry && currentUserId == thread.customerId;

    return AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppAvatar(
            url: avatarUrl,
            name: counterpartName,
            size: AppAvatarSize.xs,
          ),
          const SizedBox(width: AppSpace.s2),
          Flexible(
            child: Text(counterpartName, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          key: const Key('chat-more'),
          tooltip: l10n.photoMoreOptions,
          icon: const AppIcon(AppIcons.more),
          onSelected: (val) async {
            switch (val) {
              case 'view_booking':
                if (thread.bookingId != null) {
                  context.push('/b/${thread.bookingId}');
                }
              case 'view_profile':
                context.push('/u/${thread.photographerId}');
              case 'report':
                showReportSheet(
                  context,
                  target: ReportTarget.user(
                    uid: counterpartId,
                    name: counterpartName,
                    avatarUrl: avatarUrl,
                  ),
                );
              case 'block':
                await confirmBlock(
                  context,
                  ref,
                  userId: counterpartId,
                  name: counterpartName,
                );
              case 'unblock':
                await confirmUnblock(
                  context,
                  ref,
                  userId: counterpartId,
                  name: counterpartName,
                );
            }
          },
          itemBuilder: (_) {
            final blockIndex =
                ref.read(blockIndexProvider).value ?? const BlockIndex();
            final isBlockedByMe = blockIndex.blockedByMe(counterpartId);

            return [
              if (thread.bookingId != null)
                PopupMenuItem(
                  value: 'view_booking',
                  child: Text(l10n.chatViewBooking),
                ),
              if (canViewProfile)
                PopupMenuItem(
                  value: 'view_profile',
                  child: Text(l10n.chatViewProfile),
                ),
              PopupMenuItem(
                value: 'report',
                child: Text(l10n.safetyReport),
              ),
              if (counterpartId.isNotEmpty && counterpartId != currentUserId)
                PopupMenuItem(
                  value: isBlockedByMe ? 'unblock' : 'block',
                  child: Text(
                    isBlockedByMe
                        ? l10n.safetyUnblock(counterpartName)
                        : l10n.safetyBlock(counterpartName),
                    style: TextStyle(
                      color: isBlockedByMe ? null : AppColors.error,
                    ),
                  ),
                ),
            ];
          },
        ),
      ],
    );
  }

  /// S07.01 group variant: the title and member count open S07.03.
  PreferredSizeWidget _buildGroupAppBar(
    BuildContext context,
    ChatThread thread,
    AppLocalizations l10n,
  ) {
    final title = thread.title ?? '';
    final count = thread.memberCount ?? 0;
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    return AppBar(
      title: InkWell(
        key: const Key('group-title'),
        onTap: _openMembers,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppAvatar(name: title, size: AppAvatarSize.xs, decorative: true),
            const SizedBox(width: AppSpace.s2),
            Flexible(
              child: Text(title, overflow: TextOverflow.ellipsis),
            ),
            if (count > 0) ...[
              const SizedBox(width: AppSpace.s2),
              Text(
                l10n.chatGroupPeople(count),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: secondary,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        PopupMenuButton<String>(
          key: const Key('chat-more'),
          tooltip: l10n.photoMoreOptions,
          icon: const AppIcon(AppIcons.more),
          onSelected: (_) => _openMembers(),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'members',
              child: Text(l10n.chatGroupMembersTitle(count)),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openMembers() async {
    final left = await showGroupMembersSheet(
      context,
      chatId: widget.chatId,
    );
    if (left) _leaveScreen();
  }

  /// Back to S07.02: pops when the list is below, else opens it.
  void _leaveScreen() {
    if (!mounted) return;
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/chats');
    }
  }

  void _onGroupReadError(Object? error) {
    if (_leaving ||
        error is! ChatException ||
        error.code != ChatErrorCode.permissionDenied) {
      return;
    }
    _leaving = true;
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).chatGroupRemoved)),
      );
    _leaveScreen();
  }

  /// Puts a refused message back in the composer unless the user already
  /// typed something new.
  void _restoreDraft(String text) {
    if (_draft.text.isNotEmpty) return;
    _draft.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// The snackbar for a refusal reported by the controller.
  void _showError(ChatErrorCode code) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final thread = ref.read(chatThreadProvider(widget.chatId)).value;
    final now = ref.read(clockProvider)();
    final message = switch (code) {
      ChatErrorCode.blocked => l10n.chatErrBlocked,
      ChatErrorCode.contactLeak => l10n.chatErrContactLocked,
      ChatErrorCode.notEligible
          when thread != null && thread.isClosedInquiryAt(now) =>
        l10n.chatInquiriesOff,
      ChatErrorCode.limitExceeded when thread != null => l10n.chatInquiryCap(
        _counterpartName(thread, l10n),
      ),
      _ => l10n.chatActionFailed,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _counterpartName(ChatThread thread, AppLocalizations l10n) {
    final uid = ref.read(authStateProvider).value?.uid ?? '';
    final isCustomer = uid == thread.customerId;
    final id = thread.counterpartIdOf(uid);
    return ref.read(partyProfileProvider(id)).value?.displayName ??
        (isCustomer ? l10n.profileRolePhotographer : l10n.profileRoleCustomer);
  }

  List<Widget> _buildSystemActions(
    BuildContext context,
    ChatMessage msg,
    String currentUserId,
    ChatThread thread,
    ChatController controller,
    AppLocalizations l10n,
  ) {
    final sys = msg.system;
    if (sys == null ||
        sys.kind != 'reschedule_proposal' ||
        sys.answer != null ||
        sys.proposal == null) {
      return const [];
    }

    final byRole = sys.proposal!.byRole;
    // The studio's assignee answers for the photographer side too.
    final myRole = thread.isProviderSide(currentUserId)
        ? 'photographer'
        : 'customer';

    // Proposer cannot accept their own proposal: counterpart answers!
    if (byRole == myRole) {
      return const [];
    }

    return [
      AppButton.primary(
        l10n.chatRescheduleAccept,
        key: Key('accept-reschedule-${msg.id}'),
        onPressed: () async {
          try {
            await controller.answerReschedule(msg.id, accept: true);
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.chatDayTaken)));
            }
          }
        },
      ),
      const SizedBox(width: AppSpace.s2),
      AppButton.outline(
        l10n.chatRescheduleDecline,
        key: Key('decline-reschedule-${msg.id}'),
        onPressed: () async {
          final confirmed = await showConfirmSheet(
            context,
            title: l10n.chatRescheduleDeclineTitle,
            confirmLabel: l10n.chatRescheduleDecline,
            keepLabel: l10n.actionCancel,
            danger: true,
          );
          if (confirmed && context.mounted) {
            await controller.answerReschedule(msg.id, accept: false);
          }
        },
      ),
    ];
  }
}

/// A group bubble of someone else (S07.01 group variant): the avatar and the
/// "name · tag" label sit on the first bubble of each run, later bubbles of
/// the run line up under it.
class _GroupBubble extends StatelessWidget {
  const _GroupBubble({
    required this.bubble,
    required this.member,
    required this.name,
    required this.startsRun,
  });

  final Widget bubble;
  final ChatMember? member;
  final String name;
  final bool startsRun;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final secondary = theme.brightness == Brightness.dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    final m = member;
    final label = name.isEmpty
        ? null
        : m == null
        ? name
        : l10n.chatGroupSender(
            name,
            m.role == ChatMemberRole.owner
                ? l10n.chatGroupRoleOwner
                : m.side == ChatMemberSide.studio
                ? l10n.chatGroupSideStudio
                : l10n.chatGroupRoleCustomer,
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: AppAvatarSize.xs.dimension,
          child: startsRun
              ? AppAvatar(
                  key: const Key('group-sender-avatar'),
                  url: m?.avatarUrl,
                  name: name,
                  size: AppAvatarSize.xs,
                  decorative: true,
                )
              : null,
        ),
        const SizedBox(width: AppSpace.s2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (startsRun && label != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                      fontSize: AppText.xs,
                    ),
                  ),
                ),
              bubble,
            ],
          ),
        ),
      ],
    );
  }
}

/// Phone numbers, e-mail and links are refused while the customer in the
/// group has not paid (be#137 D5), or, in a 1-1 inquiry/booking chat, while
/// the pair has nothing paid that unlocks contact (be#18).
class _ContactLockBanner extends StatelessWidget {
  const _ContactLockBanner({required this.isGroup});

  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.brightness == Brightness.dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    return Padding(
      key: Key(isGroup ? 'group-contact-lock' : 'chat-contact-lock'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s1,
      ),
      child: Row(
        children: [
          AppIcon(AppIcons.lock, size: 16, color: secondary),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              isGroup
                  ? context.l10n.chatGroupContactLocked
                  : context.l10n.chatContactLocked,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ),
        ],
      ),
    );
  }
}
