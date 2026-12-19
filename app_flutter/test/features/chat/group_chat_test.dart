import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_providers.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/booking/booking_parties.dart';

import '../../support/booking_world.dart';
import '../../support/fake_chat_repository.dart';

const _groupId = 'group_1';

ChatThread _group({
  bool? contactLocked = true,
  DateTime? readOnlyAt,
  int memberCount = 4,
}) => ChatThread(
  id: _groupId,
  kind: ChatKind.group,
  customerId: '',
  photographerId: 'p1',
  title: 'Cưới Thu & Minh',
  memberCount: memberCount,
  contactLocked: contactLocked,
  readOnlyAt: readOnlyAt,
);

ChatMessage _text(String id, String sender, String body, int minute) =>
    ChatMessage(
      id: id,
      senderId: sender,
      type: MessageType.text,
      body: body,
      createdAt: DateTime.utc(2026, 10, 5, 9, minute),
    );

final _joined = DateTime.utc(2026, 10, 1);
final _members = [
  ChatMember(
    userId: 'p1',
    displayName: 'Studio Mây',
    role: ChatMemberRole.owner,
    side: ChatMemberSide.studio,
    joinedAt: _joined,
  ),
  ChatMember(
    userId: 'm1',
    displayName: 'Hạnh',
    role: ChatMemberRole.member,
    side: ChatMemberSide.studio,
    joinedAt: _joined,
  ),
  ChatMember(
    userId: 'c1',
    displayName: 'Thu',
    role: ChatMemberRole.member,
    side: ChatMemberSide.customer,
    joinedAt: _joined,
  ),
];

void main() {
  late FakeChatRepository fakeChat;

  setUp(() {
    fakeChat = FakeChatRepository(currentUserId: 'c1');
    fakeChat.groupMembers[_groupId] = _members;
  });

  Future<void> pump(
    WidgetTester tester, {
    String uid = 'c1',
  }) async {
    fakeChat.currentUserId = uid;
    await pumpBookingRoute(
      tester,
      path: '/chat/$_groupId',
      signedInUid: uid,
      extraOverrides: [
        mediaUrlResolverProvider.overrideWithValue(FakeMediaUrlResolver()),
        chatRepositoryProvider.overrideWithValue(fakeChat),
        partyProfileProvider.overrideWith(
          (ref, id) async* {
          yield UserProfile(
            uid: id,
            displayName: 'Hồ sơ $id',
            role: UserRole.photographer,
          );
        },
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  void seed({bool? contactLocked = true, DateTime? readOnlyAt}) {
    fakeChat.seedThread(_group(contactLocked: contactLocked, readOnlyAt: readOnlyAt));
    fakeChat.seedMessages(_groupId, [
      _text('a', 'm1', 'Em gửi lịch quay thử', 1),
      _text('b', 'm1', 'Chị xem giúp em', 2),
      _text('c', 'p1', 'Xác nhận 15:00 nhé', 3),
      _text('d', 'c1', '15:00 được ạ', 4),
    ]);
  }

  testWidgets('S07.01 group: title in the bar, sender name once per run, no booking card',
      (tester) async {
    seed();
    await pump(tester);

    expect(find.text('Cưới Thu & Minh'), findsOneWidget);
    expect(find.text('4 người'), findsOneWidget);
    // Hạnh wrote two in a row: one name label and one avatar for the run.
    expect(find.text('Hạnh · Studio'), findsOneWidget);
    expect(find.text('Studio Mây · Chủ studio'), findsOneWidget);
    expect(find.byKey(const Key('group-sender-avatar')), findsNWidgets(2));
    expect(find.byType(BookingCard), findsNothing);
    expect(find.byType(ContactDial), findsNothing);
    expect(find.byKey(const Key('chat-more')), findsOneWidget);
  });

  testWidgets('S07.01 group: system lines resolve names from the members',
      (tester) async {
    seed();
    ChatMessage sys(String id, String kind, int min,
            {String? userId, String? name}) =>
        ChatMessage(
          id: id,
          senderId: 'p1', // the owner acts
          type: MessageType.system,
          system: SystemPayload(kind: kind, userId: userId, name: name),
          createdAt: DateTime.utc(2026, 10, 5, 8, min),
        );
    fakeChat.groupMembers[_groupId] = [
      ..._members,
      ChatMember(
        userId: 'q1',
        displayName: 'Quân',
        role: ChatMemberRole.member,
        side: ChatMemberSide.studio,
        joinedAt: _joined,
        removedAt: DateTime.utc(2026, 10, 3),
      ),
    ];
    fakeChat.seedMessages(_groupId, [
      sys('s1', 'group_created', 0, name: 'Cưới Thu & Minh'),
      sys('s2', 'member_joined', 1, userId: 'm1'),
      sys('s3', 'member_joined', 2, userId: 'c1'),
      sys('s4', 'member_left', 3, userId: 'q1'),
      sys('s5', 'member_removed', 4, userId: 'zz'),
      sys('s6', 'group_renamed', 5, name: 'Tên mới'),
      sys('s7', 'group_closed', 6),
      _text('a', 'm1', 'Em gửi lịch quay thử', 10),
    ]);
    await pump(tester);
    expect(find.text('Studio Mây đã tạo nhóm «Cưới Thu & Minh»'), findsOneWidget);
    expect(find.text('Hạnh đã vào nhóm'), findsOneWidget);
    expect(find.text('Bạn đã vào nhóm'), findsOneWidget);
    expect(find.text('Quân đã rời nhóm'), findsOneWidget);
    expect(find.text('Thành viên đã bị xoá khỏi nhóm'), findsOneWidget);
    expect(find.text('Studio Mây đã đổi tên nhóm thành «Tên mới»'),
        findsOneWidget);
    expect(find.text('Nhóm đã đóng'), findsOneWidget);
  });

  testWidgets('contact-lock banner only while contactLocked is true',
      (tester) async {
    seed();
    await pump(tester);
    expect(find.byKey(const Key('group-contact-lock')), findsOneWidget);
    expect(
      find.textContaining('Số điện thoại, email và link chưa gửi được'),
      findsOneWidget,
    );
  });

  testWidgets('no banner when the group is not locked', (tester) async {
    seed(contactLocked: false);
    await pump(tester);
    expect(find.byKey(const Key('group-contact-lock')), findsNothing);
  });

  testWidgets('closed group replaces the composer with the read-only line',
      (tester) async {
    seed(readOnlyAt: DateTime.utc(2020));
    await pump(tester);
    expect(find.text('Nhóm đã đóng, chỉ để đọc.'), findsOneWidget);
    expect(find.byType(ChatComposer), findsNothing);
  });

  testWidgets('contact_leak shows the snackbar and keeps the draft',
      (tester) async {
    seed();
    await pump(tester);

    fakeChat.failNext = ChatErrorCode.contactLeak;
    await tester.enterText(find.byType(TextField), 'Gọi 0903123456 nhé');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Gửi tin nhắn'));
    await tester.pumpAndSettle();

    expect(
      find.text('Chưa gửi được tin này: liên hệ chỉ mở sau khi thanh toán.'),
      findsOneWidget,
    );
    expect(find.text('Gọi 0903123456 nhé'), findsOneWidget); // in the field
    expect(find.text('Gửi lại'), findsNothing);
    expect(fakeChat.messages[_groupId]!.length, 4);
  });

  testWidgets('title opens S07.03 with own row "Bạn", tags and Rời nhóm',
      (tester) async {
    seed();
    await pump(tester);

    await tester.tap(find.text('Cưới Thu & Minh'));
    await tester.pumpAndSettle();

    expect(find.byWidgetPredicate(
      (w) => w is ScreenCode && w.code == ScreenCodes.groupMembers,
    ), findsOneWidget);
    expect(find.text('Thành viên · 3'), findsOneWidget);
    expect(find.text('Studio Mây'), findsOneWidget);
    expect(find.text('Chủ studio'), findsOneWidget);
    expect(find.text('Hạnh'), findsWidgets);
    expect(find.text('Thành viên studio'), findsOneWidget);
    expect(find.text('Bạn'), findsOneWidget);
    expect(find.text('Khách'), findsOneWidget);
    expect(find.text('Thu'), findsNothing); // own row says Bạn
    expect(find.text('Rời nhóm'), findsOneWidget);
  });

  testWidgets('leaving asks first, red button leaves and returns to S07.02',
      (tester) async {
    seed();
    await pump(tester);
    await tester.tap(find.text('Cưới Thu & Minh'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rời nhóm'));
    await tester.pumpAndSettle();
    expect(find.text('Rời nhóm?'), findsOneWidget);
    expect(fakeChat.leftGroups, isEmpty);

    // "Ở lại" keeps everything.
    await tester.tap(find.text('Ở lại'));
    await tester.pumpAndSettle();
    expect(fakeChat.leftGroups, isEmpty);

    await tester.tap(find.text('Rời nhóm'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Rời nhóm').last);
    await tester.pumpAndSettle();

    expect(fakeChat.leftGroups, [_groupId]);
    expect(find.byWidgetPredicate(
      (w) => w is ScreenCode && w.code == ScreenCodes.chats,
    ), findsOneWidget);
  });

  testWidgets('the owner sees the members but no leave action', (tester) async {
    seed();
    await pump(tester, uid: 'p1');
    await tester.tap(find.text('Cưới Thu & Minh'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn'), findsOneWidget);
    expect(find.text('Rời nhóm'), findsNothing);
  });

  testWidgets('403 after removal: message, then back to S07.02', (tester) async {
    seed();
    fakeChat.failNext = ChatErrorCode.permissionDenied;
    await pump(tester);

    expect(find.text('Bạn không còn trong nhóm này'), findsOneWidget);
    expect(find.byWidgetPredicate(
      (w) => w is ScreenCode && w.code == ScreenCodes.chats,
    ), findsOneWidget);
  });
}
