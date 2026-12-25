// test/data/contracts/event_timeline_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/events/event_timeline_repository.dart';
import 'package:photobooking/data/media/image_picker_port.dart';

import 'contract_world.dart';

/// [timeline] and [events] give the repositories acting as one user; [image]
/// is a real photo for the stack.
class EventTimelineHarness {
  const EventTimelineHarness({
    required this.timeline,
    required this.events,
    required this.image,
  });
  final EventTimelineRepository Function(String uid) timeline;
  final EventRepository Function(String uid) events;
  final PickedImage image;
}

Future<List<TimelineItem>> _allVisible(
  EventTimelineRepository repo,
  String eventId,
) async {
  final items = <TimelineItem>[];
  String? cursor;
  var pages = 0;
  do {
    final page = await repo.page(eventId, cursor: cursor, limit: 50);
    items.addAll(page.items);
    cursor = page.cursor;
  } while (cursor != null && ++pages < 40);
  return items;
}

/// Reads and shares to the seeded completed event, which has two visible posts
/// and one pending. A share adds a post (newest first, so a re-run still sees
/// the seeded ones when it pages on): no new seed before another run.
void eventTimelineRepositoryContract(
  String name,
  Future<EventTimelineHarness> Function(EventWorld world) make,
) {
  group('$name EventTimelineRepository contract', () {
    final world = EventWorld.load();

    test("an attendee's share is visible and counted; a stranger sees only visible rows", () async {
      final h = await make(world);
      final eventId = world.completed.id;
      final attendee = h.timeline(world.customer);
      final before = (await h.events(world.customer).watchEvent(eventId).first)!
          .postCount;

      final postId = await attendee.share(
        eventId,
        images: [h.image],
        caption: 'Kỷ niệm đẹp #${world.completed.hashtag}',
      );

      final rows = await _allVisible(h.timeline(world.otherCustomer), eventId);
      final ids = [for (final r in rows) r.postId];
      expect(ids, contains(postId));
      expect(ids, containsAll(world.visiblePostIds));
      for (final pending in world.pendingPostIds) {
        expect(ids, isNot(contains(pending)));
      }
      expect({for (final r in rows) r.status}, {TimelineStatus.visible});
      final shared = rows.singleWhere((r) => r.postId == postId);
      expect(shared.authorId, world.customer);

      final after = (await h.events(world.otherCustomer).watchEvent(eventId).first)!
          .postCount;
      expect(after, before + 1);
    });
  });
}
