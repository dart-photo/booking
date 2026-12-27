import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_feed.dart';

const _down = ApiException(0, ApiException.network);

typedef _Answer = FutureOr<StaffPage<int>> Function(String? after);

/// Numbers from as many lists as there are [answers].
class _Numbers extends StaffFeedNotifier<int> {
  _Numbers(this.answers);

  final List<_Answer> answers;
  static final asked = <String?>[];

  @override
  List<StaffPageLoader<int>> get loaders => [
    for (final answer in answers)
      (after) async {
        asked.add(after);
        return answer(after);
      },
  ];

  @override
  String idOf(int item) => '$item';

  @override
  Comparator<int>? get order =>
      answers.length == 1 ? null : (a, b) => a.compareTo(b);
}

void main() {
  setUp(_Numbers.asked.clear);

  (ProviderContainer, AsyncNotifierProvider<_Numbers, StaffFeed<int>>) make(
    List<_Answer> answers,
  ) {
    final provider = AsyncNotifierProvider<_Numbers, StaffFeed<int>>(
      () => _Numbers(answers),
      retry: (_, _) => null,
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    return (container, provider);
  }

  StaffPage<int> page(List<int> items, [String? next]) =>
      StaffPage(items: items, next: next);

  test('one list keeps the order of the server, page after page', () async {
    final (c, p) = make([
      (after) => after == null ? page([3, 1], 'x') : page([1, 2]),
    ]);
    expect((await c.read(p.future)).items, [3, 1]);
    expect(c.read(p).value!.hasMore, isTrue);
    await c.read(p.notifier).loadMore();
    final feed = c.read(p).value!;
    expect(feed.items, [3, 1, 2], reason: 'an item seen twice shows once');
    expect(feed.hasMore, isFalse);
    expect(_Numbers.asked, [null, 'x']);
    await c.read(p.notifier).loadMore();
    expect(_Numbers.asked, hasLength(2));
  });

  test('two lists join in order, each with its own cursor', () async {
    final (c, p) = make([
      (after) => after == null ? page([1, 5], 'a2') : page([7]),
      (after) => page([2, 6]),
    ]);
    expect((await c.read(p.future)).items, [1, 2, 5, 6]);
    _Numbers.asked.clear();
    await c.read(p.notifier).loadMore();
    expect(_Numbers.asked, ['a2'], reason: 'the second list has ended');
    expect(c.read(p).value!.items, [1, 2, 5, 6, 7]);
  });

  test('a list that fails leaves the other, and is asked again', () async {
    var down = true;
    final (c, p) = make([
      (_) => down ? throw _down : page([1]),
      (_) => page([2]),
    ]);
    var feed = await c.read(p.future);
    expect(feed.items, [2]);
    expect(feed.error, _down);
    expect(feed.hasMore, isTrue);
    down = false;
    await c.read(p.notifier).loadMore();
    feed = c.read(p).value!;
    expect(feed.items, [1, 2]);
    expect(feed.error, isNull);
    expect(feed.hasMore, isFalse);
  });

  test('all lists failing is an error', () async {
    final (c, p) = make([(_) => throw _down, (_) => throw _down]);
    await expectLater(c.read(p.future), throwsA(_down));
  });

  test('a next page that fails keeps the rows and the cursor', () async {
    var down = true;
    final (c, p) = make([
      (after) => after == null
          ? page([1], 'x')
          : down
          ? throw _down
          : page([2]),
    ]);
    await c.read(p.future);
    await c.read(p.notifier).loadMore();
    expect(c.read(p).value!.items, [1]);
    expect(c.read(p).value!.error, _down);
    down = false;
    await c.read(p.notifier).loadMore();
    expect(c.read(p).value!.items, [1, 2]);
  });

  test('a page asked for before a refresh is dropped', () async {
    final slow = Completer<StaffPage<int>>();
    var first = [1];
    final (c, p) = make([
      (after) => after == null ? page(first, 'x') : slow.future,
    ]);
    await c.read(p.future);
    final more = c.read(p.notifier).loadMore();
    expect(c.read(p).value!.loadingMore, isTrue);
    first = [9];
    c.invalidate(p);
    await c.read(p.future);
    slow.complete(page([2]));
    await more;
    expect(c.read(p).value!.items, [9]);
  });
}
