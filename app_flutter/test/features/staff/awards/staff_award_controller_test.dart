import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/staff/staff_award.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/features/staff/awards/staff_award_controller.dart';

import '../../../support/staff_award_world.dart';
import '../../../support/staff_world.dart';

const _approve = StaffAwardAction.approve;

void main() {
  late FakeStaffWorld w;
  late FakeAwardDesk desk;
  late ProviderContainer container;
  final provider = staffAwardReviewProvider('u1');

  StaffAwardReviewState state() => container.read(provider);
  StaffAwardController walk() => container.read(provider.notifier);

  setUp(() {
    w = FakeStaffWorld();
    desk = FakeAwardDesk(w);
    for (final id in ['a1', 'a2', 'a3']) {
      desk.add(awardJson(id));
    }
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: w.overrides,
    );
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
  });

  test('goes from the oldest to the last without the list', () async {
    await walk().load();
    expect(state().queue, ['a1', 'a2', 'a3']);
    expect((state().index, state().award?.id), (0, 'a1'));

    final first = await walk().decide(_approve);
    expect(first?.outcome, StaffAwardOutcome.done);
    await pumpEventQueue();
    expect((state().index, state().award?.id), (1, 'a2'));

    await walk().decide(StaffAwardAction.reject, note: 'Không khớp');
    await pumpEventQueue();
    await walk().decide(StaffAwardAction.needsInfo, note: 'Thiếu ảnh');
    await pumpEventQueue();
    expect(state().finished, isTrue);
    expect(
      [for (final r in desk.reviews) FakeAwardDesk.bodyOf(r)],
      [
        {'action': 'approve'},
        {'action': 'reject', 'note': 'Không khớp'},
        {'action': 'needs_info', 'note': 'Thiếu ảnh'},
      ],
    );
    // The list was read once.
    expect(w.api.calls.where((c) => c == 'GET /v1/staff/awards').length, 1);
  });

  test('two taps send one review', () async {
    await walk().load();
    final both = await Future.wait([
      walk().decide(_approve),
      walk().decide(_approve),
    ]);
    expect(both.nonNulls, hasLength(1));
    expect(desk.reviews, hasLength(1));
  });

  test('409: a colleague was first, on to the next', () async {
    await walk().load();
    desk.awards['a1'] = awardJson('a1', status: 'rejected', reviewedBy: 'u9');
    final answer = await walk().decide(_approve);
    expect(answer?.outcome, StaffAwardOutcome.handledElsewhere);
    await pumpEventQueue();
    expect(state().award?.id, 'a2');
  });

  test('an own award is skipped', () async {
    await walk().load();
    desk.refuse = (403, 'permission_denied');
    final answer = await walk().decide(_approve);
    expect(answer?.outcome, StaffAwardOutcome.own);
    await pumpEventQueue();
    expect(state().award?.id, 'a2');
  });

  test('too many requests: stays on the award', () async {
    await walk().load();
    desk.refuse = (429, 'resource_exhausted');
    final answer = await walk().decide(_approve);
    expect(answer?.outcome, StaffAwardOutcome.failed);
    expect(staffFailureOf(answer!.error!), StaffFailure.busy);
    expect(state().award?.id, 'a1');
    expect(state().busy, isFalse);
  });

  test('an award that is gone is passed over', () async {
    await walk().load();
    desk.awards.remove('a2');
    await walk().decide(_approve);
    await pumpEventQueue();
    expect((state().index, state().award?.id), (2, 'a3'));
  });

  group('the answer to a review is lost', () {
    test('it went through: done, never sent twice', () async {
      await walk().load();
      desk.loseAnswer = true;
      final answer = await walk().decide(_approve);
      expect(answer?.outcome, StaffAwardOutcome.done);
      expect(desk.reviews, hasLength(1));
      await pumpEventQueue();
      expect(state().award?.id, 'a2');
      expect(state().error, isNull);
    });

    test('it did not: says so, and only a new tap sends it', () async {
      await walk().load();
      desk.loseRequest = true;
      final answer = await walk().decide(_approve);
      expect(answer?.outcome, StaffAwardOutcome.notSent);
      expect(desk.reviews, hasLength(1));
      expect(state().award?.id, 'a1');
      expect(state().unconfirmed, isNull);

      final again = await walk().decide(_approve);
      expect(again?.outcome, StaffAwardOutcome.done);
      expect(desk.reviews, hasLength(2));
    });

    test('a gateway that fails is looked up too', () async {
      await walk().load();
      desk.refuse = (502, 'internal');
      final answer = await walk().decide(_approve);
      expect(answer?.outcome, StaffAwardOutcome.notSent);
      expect(desk.reviews, hasLength(1));
      expect(state().award?.id, 'a1');
    });

    test('a colleague decided it the same way: not ours', () async {
      await walk().load();
      desk.loseRequest = true;
      desk.awards['a1'] = awardJson('a1', status: 'approved', reviewedBy: 'u9');
      final answer = await walk().decide(_approve);
      expect(answer?.outcome, StaffAwardOutcome.handledElsewhere);
      await pumpEventQueue();
      expect(state().award?.id, 'a2');
    });

    for (final wentThrough in [true, false]) {
      test('still offline: the next tap reads first '
          '(${wentThrough ? 'done' : 'pending'})', () async {
        await walk().load();
        desk
          ..thenOffline = true
          ..loseAnswer = wentThrough
          ..loseRequest = !wentThrough;
        final answer = await walk().decide(_approve);
        expect(answer?.outcome, StaffAwardOutcome.unconfirmed);
        expect(state().unconfirmed, _approve);
        expect(staffFailureOf(state().error!), StaffFailure.offline);

        // Still nothing: no second review leaves the phone.
        await walk().decide(_approve);
        expect(desk.reviews, hasLength(1));

        desk.offline = false;
        final later = await walk().decide(
          StaffAwardAction.reject,
          note: 'Không khớp',
        );
        expect(later?.outcome, StaffAwardOutcome.done);
        // What went through is the first decision, not the second tap.
        expect(later?.action, wentThrough ? _approve : StaffAwardAction.reject);
        expect(desk.reviews, hasLength(wentThrough ? 1 : 2));
      });
    }
  });

  test('a list that did not load is read again', () async {
    desk.offline = true;
    await walk().load();
    expect(state().queue, isNull);
    expect(state().error, isNotNull);
    desk.offline = false;
    await walk().load();
    expect(state().award?.id, 'a1');
    expect(state().error, isNull);
  });
}
