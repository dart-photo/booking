// lib/data/ads/http_sponsored_ad_repository.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/data/ads/sponsored_ad_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// [SponsoredAdRepository] over `GET /v1/ads/sponsored` and
/// `POST /v1/ads/sponsored/{adId}/events` (#431). Ads never block the user:
/// any failure of [pick] reads as no sponsor, and [record] swallows every
/// error, a 429 from the rate limiter included.
class HttpSponsoredAdRepository implements SponsoredAdRepository {
  HttpSponsoredAdRepository(this.api);

  final ApiClient api;

  @override
  Future<SponsoredAd?> pick(SponsoredSlot slot, {String? geohash5}) async {
    try {
      final json = await api.get(
        ApiPaths.sponsoredAd,
        query: {'slot': slot.name, 'geohash5': ?geohash5},
      );
      return json is Map ? sponsoredAdFromJson(json['item']) : null;
    } catch (e) {
      debugPrint('sponsored ad pick failed: $e');
      return null;
    }
  }

  @override
  Future<void> record(String adId, SponsoredEvent kind) async {
    try {
      await api.post(ApiPaths.sponsoredAdEvents(adId), {'kind': kind.name});
    } catch (_) {
      // Fire-and-forget: a lost count never reaches the user.
    }
  }
}
