// test/data/contracts/contract_world.dart
import 'dart:convert';
import 'dart:io';

import 'package:photobooking/data/photographer/photographer_contact.dart';

/// The fixture world shared with booking-be (seeded there by
/// `npm run seed:contract`; snapshot, see README.md next to it). Path is
/// relative to app_flutter/.
const contractWorldPath = 'test/data/contracts/contract-world.json';

typedef WorldBooking = ({
  String id,
  String photographerId,
  String status,
  bool unlocked,
});

class ContactWorld {
  ContactWorld._(
    this.customer,
    this.otherCustomer,
    this.photographers,
    this.bookings,
  );

  static ContactWorld load() {
    final j = jsonDecode(
      File(contractWorldPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    final photographers = {
      for (final MapEntry(:key, :value)
          in (j['photographers'] as Map<String, dynamic>).entries)
        key: (
          numbers: ContactNumbers.fromMap(
            (value as Map<String, dynamic>)['numbers'] as Map<String, dynamic>,
          )!,
          channels: ContactChannels.fromMap(value['channels'])!,
        ),
    };
    final bookings = [
      for (final b in (j['bookings'] as List).cast<Map<String, dynamic>>())
        (
          id: b['id'] as String,
          photographerId: b['photographerId'] as String,
          status: b['status'] as String,
          unlocked: b['unlocked'] as bool,
        ),
    ];
    return ContactWorld._(
      j['customer'] as String,
      j['otherCustomer'] as String,
      photographers,
      bookings,
    );
  }

  final String customer;
  final String otherCustomer;
  final Map<String, ({ContactNumbers numbers, ContactChannels channels})>
  photographers;
  final List<WorldBooking> bookings;
}

/// The delivery cluster of the contract world (`delivery` block of
/// contract-world.json, #55): Lan (`customer`) and An (`provider`) with their
/// delivered, approved, shot-late, disputed and reviewed bookings, two
/// reviews, an open and a resolved dispute and a help thread. The block is
/// seeded in booking-be by `seedContractWorld`; its rows are inserted once, so
/// the cases that change them (a delivery, an approval, a review, a dispute)
/// need the world seeded again before another run.
class DeliveryWorld {
  DeliveryWorld._(this._j);

  factory DeliveryWorld.load() => DeliveryWorld._(
    jsonDecode(File(contractWorldPath).readAsStringSync())
        as Map<String, dynamic>,
  );

  final Map<String, dynamic> _j;

  Map<String, dynamic> get _d => _j['delivery'] as Map<String, dynamic>;
  Map<String, dynamic> _booking(String key) =>
      (_d['bookings'] as Map<String, dynamic>)[key] as Map<String, dynamic>;

  String get customer => _j['customer'] as String;
  String get otherCustomer => _j['otherCustomer'] as String;
  String get provider => _d['photographerId'] as String;
  String get serviceId => _d['serviceId'] as String;
  int get price => _d['price'] as int;

  /// Staged by the case: the world seeds none.
  int get samples => _d['samples'] as int;

  /// `delivered`: round 1 submitted, link locked, not yet approved.
  String get delivered => _booking('delivered')['id'] as String;

  /// `approved`: the customer approved an hour ago; no dispute, no review.
  String get approved => _booking('approved')['id'] as String;

  /// `shot` ten days ago, nothing delivered yet.
  String get shotLate => _booking('shotLate')['id'] as String;

  /// `approved` with the open dispute [openDispute].
  String get disputed => _booking('disputed')['id'] as String;
  String get disputeResolved => _booking('disputeResolved')['id'] as String;

  /// Already reviewed ([reviews] holds its review).
  String get reviewed => _booking('reviewed')['id'] as String;

  /// The world's bookings in the delivery block, id to status code.
  Map<String, String> get statuses => {
    for (final b in (_d['bookings'] as Map<String, dynamic>).values)
      (b as Map<String, dynamic>)['id'] as String: b['status'] as String,
  };

  List<Map<String, dynamic>> get reviews =>
      (_d['reviews'] as List).cast<Map<String, dynamic>>();

  Map<String, dynamic> get openDispute =>
      (_d['disputes'] as Map<String, dynamic>)['open'] as Map<String, dynamic>;
  Map<String, dynamic> get resolvedDispute =>
      (_d['disputes'] as Map<String, dynamic>)['resolved']
          as Map<String, dynamic>;

  Map<String, dynamic> get _help =>
      ((_d['support'] as Map<String, dynamic>)['helpThread']
          as Map<String, dynamic>);

  /// The owner of the seeded help thread `help_<owner>`.
  String get helpOwner => _help['ownerId'] as String;

  /// The seeded help thread's messages, oldest first: id, body, from
  /// (`owner` | `staff`).
  List<({String id, String body, String from})> get helpMessages => [
    for (final m in (_help['messages'] as List).cast<Map<String, dynamic>>())
      (
        id: m['id'] as String,
        body: m['body'] as String,
        from: m['from'] as String,
      ),
  ];
}

/// One event of the `events` block (#56): the fields the world seeds, as the
/// suites and the Fake harness read them.
class WorldEvent {
  WorldEvent._(this._m);
  final Map<String, dynamic> _m;

  String get id => _m['id'] as String;
  String get title => _m['title'] as String;
  String get description => _m['description'] as String;
  String get type => _m['type'] as String;
  String get hashtag => _m['hashtag'] as String;

  /// Whole days from the seed's "now" to the start; null for the past event.
  int? get startsInDays => _m['startsInDays'] as int?;
  int? get startedHoursAgo => _m['startedHoursAgo'] as int?;
  int? get endedHoursAgo => _m['endedHoursAgo'] as int?;

  /// Integer VND; null on the free event.
  int? get price => _m['price'] as int?;
  int? get capacity => _m['capacity'] as int?;

  Map<String, dynamic> get location => _m['location'] as Map<String, dynamic>;
  String get locationName => location['name'] as String;
  double get lat => (location['lat'] as num).toDouble();
  double get lng => (location['lng'] as num).toDouble();

  Map<String, dynamic>? get registration =>
      _m['registration'] as Map<String, dynamic>?;
  Map<String, dynamic>? get held => _m['held'] as Map<String, dynamic>?;
  Map<String, dynamic>? get timeline => _m['timeline'] as Map<String, dynamic>?;
}

/// The events cluster of the contract world (`events` block of
/// contract-world.json, #56): the photographer host `ctr_photographer`, a free
/// open photo walk where the customer holds a paid free ticket and chats, a
/// priced open workshop with another customer's held ticket, a staff draft
/// naming the host (waiting for the host's consent) and a completed workshop
/// whose timeline has two visible posts and one pending. The block is seeded
/// in booking-be by `seedContractWorld`; the cases publish their own events
/// (one per case, on a day of their own) and only add messages, tickets and
/// shares to the seeded ones, so they re-run without a new seed.
class EventWorld {
  EventWorld._(this._j);

  factory EventWorld.load() => EventWorld._(
    jsonDecode(File(contractWorldPath).readAsStringSync())
        as Map<String, dynamic>,
  );

  final Map<String, dynamic> _j;

  Map<String, dynamic> get _e => _j['events'] as Map<String, dynamic>;
  WorldEvent _event(String key) =>
      WorldEvent._(_e[key] as Map<String, dynamic>);

  /// Buys tickets and chats; has a contact, so a paid registration works.
  String get customer => _j['customer'] as String;

  /// Holds a held ticket of the priced event; in no chat; authored the pending
  /// timeline post.
  String get otherCustomer => _j['otherCustomer'] as String;

  /// The photographer who hosts every event of the block.
  String get host => _e['host'] as String;
  String get staff => _e['staff'] as String;

  WorldEvent get open => _event('open');
  WorldEvent get paid => _event('paid');
  WorldEvent get draftInvitation => _event('draftInvitation');
  WorldEvent get completed => _event('completedWithTimeline');

  List<Map<String, dynamic>> _posts(String key) =>
      ((completed.timeline![key]) as List).cast<Map<String, dynamic>>();

  /// The completed event's timeline rows: post ids of the visible and pending.
  List<String> get visiblePostIds => [
    for (final p in _posts('visible')) p['postId'] as String,
  ];
  List<String> get pendingPostIds => [
    for (final p in _posts('pending')) p['postId'] as String,
  ];

  /// The user a timeline row's `author` key names.
  String authorOf(String key) => switch (key) {
    'customer' => customer,
    'host' => host,
    'otherCustomer' => otherCustomer,
    _ => throw ArgumentError.value(key, 'author'),
  };
}

/// The `viewpoints` block of the world (be#77): one spot with two zones, two
/// floors, one path and five viewpoints. The seed has no `shortName`,
/// `pinnedRank` or path `viewpointId` yet (be#81), so those read null.
class ViewpointWorld {
  ViewpointWorld._(
    this.spotId,
    this.creator,
    this.reviewer,
    this.items,
    this.zoneCount,
    this.floorCount,
    this.pathCount,
  );

  static ViewpointWorld load() {
    final j = jsonDecode(
      File(contractWorldPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    final v = j['viewpoints'] as Map<String, dynamic>;
    return ViewpointWorld._(
      v['spotId'] as String,
      v['creator'] as String,
      v['reviewer'] as String,
      {
        for (final i in (v['items'] as List).cast<Map<String, dynamic>>())
          i['id'] as String: i['status'] as String,
      },
      (v['zones'] as List).length,
      (v['floors'] as List).length,
      (v['paths'] as List).length,
    );
  }

  final String spotId;
  final String creator;
  final String reviewer;

  /// Viewpoint id to its status.
  final Map<String, String> items;
  final int zoneCount;
  final int floorCount;
  final int pathCount;

  List<String> idsWith(String status) => [
    for (final e in items.entries)
      if (e.value == status) e.key,
  ];
}
