import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/data/staff/staff_support_repository.dart';
import 'package:photobooking/data/support/support_thread.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_controller.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_controller.dart';

class _MockRepository extends Mock implements StaffSupportRepository {}

StaffThread _thread(String id, {String? holder}) => StaffThread(
  id: id,
  kind: SupportThreadKind.help,
  open: true,
  awaitingStaff: true,
  assigneeId: holder,
  createdAt: DateTime.utc(2026, 12, 27),
);

void main() {
  late _MockRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = _MockRepository();
    container = ProviderContainer(
      overrides: [staffSupportRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });
  setUpAll(() => registerFallbackValue(StaffInboxFilter.awaiting));

  test('a read that began before the thread was taken does not give it '
      'back', () async {
    final provider = staffThreadProvider((uid: 'me', threadId: 't1'));
    container.listen(provider, (_, _) {});
    final thread = container.read(provider.notifier);
    final free = StaffThreadDetail(thread: _thread('t1'));
    final reads = [
      Completer<StaffThreadDetail>()..complete(free),
      Completer<StaffThreadDetail>(),
      Completer<StaffThreadDetail>(),
    ];
    var read = 0;
    when(() => repo.thread('t1', since: any(named: 'since')))
        .thenAnswer((_) => reads[read++].future);
    when(() => repo.assign('t1', assigneeId: 'me', expected: null))
        .thenAnswer((_) async {});

    await thread.refresh();
    final slow = thread.refresh();
    expect(await thread.claim('Tôi'), isNull);
    StaffThreadMode? mode() => container.read(provider).modeFor('me');
    expect(mode(), StaffThreadMode.mine);

    reads[1].complete(free);
    await pumpEventQueue();
    expect(mode(), StaffThreadMode.mine);
    expect(read, 3, reason: 'read again instead');
    reads[2].complete(StaffThreadDetail(thread: _thread('t1', holder: 'me')));
    await slow;
    expect(mode(), StaffThreadMode.mine);
  });

  test('the answer of the tab that was left is dropped', () async {
    final provider = staffInboxProvider((uid: 'me', helpOnly: false));
    container.listen(provider, (_, _) {});
    final slow = Completer<StaffThreadPage>();
    when(repo.counts).thenAnswer(
      (_) async => const StaffSupportCounts(awaiting: 1, overdue: 0, mine: 1),
    );
    when(() => repo.threads(any())).thenAnswer(
      (call) => call.positionalArguments.single == StaffInboxFilter.awaiting
          ? slow.future
          : Future.value(StaffThreadPage(items: [_thread('mine')])),
    );
    unawaited(container.read(provider.notifier).refresh());
    container.read(provider.notifier).show(StaffInboxFilter.mine);
    await pumpEventQueue();
    List<String>? ids() =>
        container.read(provider).rows?.map((t) => t.id).toList();
    expect(ids(), ['mine']);
    slow.complete(StaffThreadPage(items: [_thread('waiting')]));
    await pumpEventQueue();
    expect(ids(), ['mine']);
  });
}
