// lib/data/ads/sponsored_ad_repository.dart
import 'package:photobooking/data/ads/sponsored_ad.dart';

/// Internal sponsored placements (#431). Never throws: a failed [pick] reads
/// as no sponsor and [record] is fire-and-forget.
abstract class SponsoredAdRepository {
  /// One live placement for [slot] (in the area of [geohash5] when given), or
  /// null.
  Future<SponsoredAd?> pick(SponsoredSlot slot, {String? geohash5});

  /// Counts an impression, a click or a completion; errors are swallowed.
  Future<void> record(String adId, SponsoredEvent kind);
}

/// In-memory [SponsoredAdRepository] for tests: [pick] answers [next].
class FakeSponsoredAdRepository implements SponsoredAdRepository {
  FakeSponsoredAdRepository({this.next});

  SponsoredAd? next;

  /// Every slot asked for, in order.
  final picks = <SponsoredSlot>[];

  /// Every event recorded, in order.
  final recorded = <(String, SponsoredEvent)>[];

  @override
  Future<SponsoredAd?> pick(SponsoredSlot slot, {String? geohash5}) async {
    picks.add(slot);
    return next;
  }

  @override
  Future<void> record(String adId, SponsoredEvent kind) async {
    recorded.add((adId, kind));
  }
}
