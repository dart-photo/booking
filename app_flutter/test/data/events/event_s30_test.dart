import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/events/event_detail.dart';
import 'package:photobooking/data/events/event_draft.dart';

void main() {

  group('mapping', () {

    test('EventDraft sends the venue block', () {
      final draft = const EventDraft(title: 'Workshop').copyWith(
        venue: EventVenue(
          kind: VenueKind.publicPlace,
          commitmentAt: DateTime.parse('2026-10-20T00:00:00Z'),
          termsVersion: '2026-10-18',
        ),
      );
      expect(draft.toCallable()['venue'], {
        'kind': 'public',
        'spotId': null,
        'entryFee': {'included': true, 'amountVnd': null},
        'commitmentAt': '2026-10-20T00:00:00.000Z',
        'termsVersion': '2026-10-18',
      });
      final back = EventDraft.fromJson(draft.toJson());
      expect(back.venue, draft.venue);
    });
  });

  group('FirestoreEventRepository', () {

    group('entry registrations by visit day (final fix A-I4)', () {
    });
  });
}
