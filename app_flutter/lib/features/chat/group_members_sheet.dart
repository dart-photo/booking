import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_providers.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// The tag under a member's name (S07.03) and after the sender name on a
/// group bubble: owner, studio member or customer.
String groupMemberTag(ChatMember m, AppLocalizations l10n) => switch (m) {
  ChatMember(role: ChatMemberRole.owner) => l10n.chatGroupRoleOwner,
  ChatMember(side: ChatMemberSide.studio) => l10n.chatGroupRoleStudio,
  ChatMember(side: ChatMemberSide.customer) => l10n.chatGroupRoleCustomer,
};

/// S07.03 Thành viên nhóm: opens as a bottom sheet from the S07.01 (group)
/// app bar. Resolves to true when the user left the group; the owner manages
/// members on the web only, so the app offers no other action.
Future<bool> showGroupMembersSheet(
  BuildContext context, {
  required String chatId,
}) async {
  final left = await showAppSheet<bool>(
    context,
    builder: (_) => ScreenCode(
      ScreenCodes.groupMembers,
      child: GroupMembersSheet(chatId: chatId),
    ),
  );
  return left ?? false;
}

class GroupMembersSheet extends ConsumerWidget {
  const GroupMembersSheet({super.key, required this.chatId});

  final String chatId;

  Future<void> _confirmLeave(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final left = await showConfirmSheet(
      context,
      title: l10n.chatGroupLeaveTitle,
      body: l10n.chatGroupLeaveBody,
      confirmLabel: l10n.chatGroupLeave,
      keepLabel: l10n.chatGroupStay,
      onConfirm: () => ref.read(chatRepositoryProvider).leaveGroup(chatId),
    );
    if (left && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final me = ref.watch(authStateProvider).value?.uid;
    final membersAsync = ref.watch(chatMembersProvider(chatId));

    return AsyncView<List<ChatMember>>(
      value: membersAsync,
      loaderSize: LoaderSize.inline,
      skeleton: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < 4; i++) ConversationRow.skeleton()],
      ),
      onRetry: () => ref.invalidate(chatMembersProvider(chatId)),
      data: (context, all) {
        final members = [
          for (final m in all)
            if (!m.isFormer) m,
        ]..sort((a, b) => _rank(a).compareTo(_rank(b)));
        final mine = members.where((m) => m.userId == me).firstOrNull;
        final canLeave = mine != null && mine.role != ChatMemberRole.owner;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s3,
            0,
            AppSpace.s3,
            AppSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.chatGroupMembersTitle(members.length),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpace.s2),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final m in members)
                      _MemberRow(member: m, isMe: m.userId == me),
                  ],
                ),
              ),
              if (canLeave) ...[
                const SizedBox(height: AppSpace.s3),
                AppButton.outline(
                  l10n.chatGroupLeave,
                  onPressed: () => _confirmLeave(context, ref),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  static int _rank(ChatMember m) => switch (m) {
    ChatMember(role: ChatMemberRole.owner) => 0,
    ChatMember(side: ChatMemberSide.studio) => 1,
    _ => 2,
  };
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.isMe});

  final ChatMember member;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    final name = isMe ? l10n.chatGroupYou : member.displayName;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: Row(
        children: [
          AppAvatar(
            url: member.avatarUrl,
            name: member.displayName,
            size: AppAvatarSize.sm,
            decorative: true,
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  groupMemberTag(member, l10n),
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
