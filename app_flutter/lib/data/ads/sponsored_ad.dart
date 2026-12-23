// lib/data/ads/sponsored_ad.dart
import 'package:flutter/foundation.dart';

/// Where an internal sponsored placement shows (#431, `SponsoredSlot`).
enum SponsoredSlot { waiting, unlock }

/// What the app counts for a placement (`SponsoredAdEventRequest.kind`).
enum SponsoredEvent { impression, click, completion }

/// What tapping the card opens (`SponsoredAdTarget.kind`).
enum SponsoredTargetKind { profile, url }

@immutable
class SponsoredTarget {
  const SponsoredTarget.profile(String this.userId)
    : kind = SponsoredTargetKind.profile,
      url = null;
  const SponsoredTarget.url(Uri this.url)
    : kind = SponsoredTargetKind.url,
      userId = null;

  final SponsoredTargetKind kind;

  /// The profile opened for [SponsoredTargetKind.profile].
  final String? userId;

  /// The https page opened for [SponsoredTargetKind.url].
  final Uri? url;

  @override
  bool operator ==(Object other) =>
      other is SponsoredTarget &&
      other.kind == kind &&
      other.userId == userId &&
      other.url == url;

  @override
  int get hashCode => Object.hash(kind, userId, url);
}

/// One internal sponsored placement (`SponsoredAdView`): a studio,
/// photographer or vendor staff put on a slot.
@immutable
class SponsoredAd {
  const SponsoredAd({
    required this.id,
    required this.slot,
    required this.sponsorKind,
    required this.sponsorName,
    required this.title,
    required this.body,
    required this.imageUrl,
    required this.ctaLabel,
    required this.target,
  });

  final String id;
  final SponsoredSlot slot;

  /// `studio`, `photographer` or `vendor`; kept as the wire string.
  final String sponsorKind;
  final String sponsorName;
  final String title;
  final String? body;
  final String imageUrl;
  final String ctaLabel;
  final SponsoredTarget target;

  @override
  bool operator ==(Object other) =>
      other is SponsoredAd &&
      other.id == id &&
      other.slot == slot &&
      other.sponsorKind == sponsorKind &&
      other.sponsorName == sponsorName &&
      other.title == title &&
      other.body == body &&
      other.imageUrl == imageUrl &&
      other.ctaLabel == ctaLabel &&
      other.target == target;

  @override
  int get hashCode => Object.hash(
    id,
    slot,
    sponsorKind,
    sponsorName,
    title,
    body,
    imageUrl,
    ctaLabel,
    target,
  );
}

/// Reads a `SponsoredAdView`; null when it is not one (a missing field, an
/// unknown slot or target, or a target URL that is not https), so a bad
/// placement shows nothing instead of failing the screen.
SponsoredAd? sponsoredAdFromJson(Object? json) {
  if (json is! Map) return null;
  if (json case {
    'id': final String id,
    'slot': final String slotName,
    'sponsorKind': final String sponsorKind,
    'sponsorName': final String sponsorName,
    'title': final String title,
    'imageUrl': final String imageUrl,
    'ctaLabel': final String ctaLabel,
    'target': final Map<Object?, Object?> target,
  }) {
    final slot = SponsoredSlot.values.asNameMap()[slotName];
    final body = json['body'];
    final t = _targetFromJson(target);
    if (slot == null || t == null || (body != null && body is! String)) {
      return null;
    }
    return SponsoredAd(
      id: id,
      slot: slot,
      sponsorKind: sponsorKind,
      sponsorName: sponsorName,
      title: title,
      body: body as String?,
      imageUrl: imageUrl,
      ctaLabel: ctaLabel,
      target: t,
    );
  }
  return null;
}

SponsoredTarget? _targetFromJson(Map<Object?, Object?> json) => switch (json) {
  {'kind': 'profile', 'userId': final String id} when id.isNotEmpty =>
    SponsoredTarget.profile(id),
  {'kind': 'url', 'url': final String raw} => switch (Uri.tryParse(raw)) {
    final Uri u when u.scheme == 'https' && u.host.isNotEmpty =>
      SponsoredTarget.url(u),
    _ => null,
  },
  _ => null,
};
