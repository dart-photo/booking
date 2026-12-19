// lib/data/viewpoints/viewpoint_rules.dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:photobooking/core/core.dart' show findContactLeak;
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// The numbers of S29.09 and be#77 `validateViewpointDraft`.
abstract final class ViewpointLimits {
  static const nameMin = 2;
  static const nameMax = 80;
  static const descriptionMax = 500;
  static const accessNoteMax = 200;
  static const rejectReasonMin = 5;
  static const rejectReasonMax = 300;
  static const photosMin = 1;
  static const photosMax = 6;

  /// A viewpoint may lie this far outside the spot's radius.
  static const spotSlackM = 300;

  /// A fix this accurate (metres) is good.
  static const goodAccuracyM = 15;

  /// An approved viewpoint this close is a likely duplicate.
  static const duplicateM = 30;

  /// A photo whose EXIF position is this far from the pin is asked about.
  static const exifMismatchM = 100;
  static const photoMaxBytes = 12 * 1024 * 1024;
}

/// The spot a viewpoint is collected in.
@immutable
class ViewpointSpotRef {
  const ViewpointSpotRef({
    required this.id,
    required this.name,
    required this.center,
    required this.radiusM,
  });

  final String id;
  final String name;
  final MapPoint center;
  final int radiusM;

  @override
  bool operator ==(Object other) =>
      other is ViewpointSpotRef &&
      other.id == id &&
      other.name == name &&
      other.center == center &&
      other.radiusM == radiusM;

  @override
  int get hashCode => Object.hash(id, name, center, radiusM);
}

enum DraftIssue {
  nameLength,
  descriptionLength,
  accessNoteLength,
  contactInName,
  contactInDescription,
  contactInAccessNote,
  photosMin,
  photosMax,
  outsideSpot,
  floorNotAllowed,
  floorUnknown,
  zoneUnknown,
}

/// Whether [p] lies within the spot's radius plus [ViewpointLimits.spotSlackM].
bool withinSpot(MapPoint p, ViewpointSpotRef s) =>
    distanceM(p, s.center) <= s.radiusM + ViewpointLimits.spotSlackM;

/// The same checks as be#77 `validateViewpointDraft` (trimmed lengths,
/// contact details, radius + 300 m, floors, zones). The name's lower bound
/// and the photo minimum are checked only when [forSubmit]: a "Lưu nháp"
/// without them stays on the device (D10).
List<DraftIssue> validateDraft(
  ViewpointFields f, {
  required ViewpointSpotRef spot,
  required SpotLayout layout,
  required int photoCount,
  required bool forSubmit,
}) {
  final issues = <DraftIssue>[];
  final name = f.name.trim();
  if (name.length > ViewpointLimits.nameMax ||
      (forSubmit && name.length < ViewpointLimits.nameMin)) {
    issues.add(DraftIssue.nameLength);
  }
  final description = f.description?.trim() ?? '';
  if (description.length > ViewpointLimits.descriptionMax) {
    issues.add(DraftIssue.descriptionLength);
  }
  final access = f.accessNote?.trim() ?? '';
  if (access.length > ViewpointLimits.accessNoteMax) {
    issues.add(DraftIssue.accessNoteLength);
  }
  if (findContactLeak(name) != null) issues.add(DraftIssue.contactInName);
  if (findContactLeak(description) != null) {
    issues.add(DraftIssue.contactInDescription);
  }
  if (findContactLeak(access) != null) {
    issues.add(DraftIssue.contactInAccessNote);
  }
  if (forSubmit && photoCount < ViewpointLimits.photosMin) {
    issues.add(DraftIssue.photosMin);
  }
  if (photoCount > ViewpointLimits.photosMax) issues.add(DraftIssue.photosMax);
  if (!withinSpot(f.point, spot)) issues.add(DraftIssue.outsideSpot);
  final floor = f.floorCode;
  if (floor != null) {
    if (layout.floors.isEmpty) {
      issues.add(DraftIssue.floorNotAllowed);
    } else if (!layout.floors.any((x) => x.code == floor)) {
      issues.add(DraftIssue.floorUnknown);
    }
  }
  final zone = f.zoneId;
  if (zone != null && !layout.zones.any((z) => z.id == zone)) {
    issues.add(DraftIssue.zoneUnknown);
  }
  return issues;
}

/// The form problem a server refusal points at; null for anything else.
DraftIssue? issueFromApi(ApiException e) {
  final field = e.field ?? '';
  switch (e.code) {
    case 'outside_spot':
      return DraftIssue.outsideSpot;
    case 'contact_leak':
      return switch (field) {
        'name' => DraftIssue.contactInName,
        'description' => DraftIssue.contactInDescription,
        'accessNote' => DraftIssue.contactInAccessNote,
        _ => null,
      };
    case 'invalid_argument':
      if (field.startsWith('photos')) return DraftIssue.photosMin;
      return switch (field) {
        'name' => DraftIssue.nameLength,
        'description' => DraftIssue.descriptionLength,
        'accessNote' => DraftIssue.accessNoteLength,
        'floorCode' => DraftIssue.floorUnknown,
        'zoneId' => DraftIssue.zoneUnknown,
        _ => null,
      };
  }
  return null;
}

/// The trimmed reject reason; [ArgumentError] unless it has 5 to 300
/// characters.
String validateRejectReason(String raw) {
  final reason = raw.trim();
  if (reason.length < ViewpointLimits.rejectReasonMin ||
      reason.length > ViewpointLimits.rejectReasonMax) {
    throw ArgumentError.value(
      raw,
      'reason',
      'must have ${ViewpointLimits.rejectReasonMin} to '
          '${ViewpointLimits.rejectReasonMax} characters',
    );
  }
  return reason;
}

enum FixQuality { none, weak, good }

const _fixWindow = Duration(seconds: 10);
const _fixUsableM = 200.0;

double _median(List<double> v) {
  final s = [...v]..sort();
  final m = s.length ~/ 2;
  return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
}

/// The fix to pin the viewpoint with: of the fixes of the last 10 s that are
/// at most 200 m accurate, drops one that jumped away from the others (farther
/// than `max(3 x its accuracy, 50 m)` from their median, when at least three
/// are left), then takes the most accurate, the newest on ties.
({LocationFix? fix, FixQuality quality}) chooseFix(
  List<LocationFix> recent,
  DateTime now,
) {
  var kept = [
    for (final f in recent)
      if (f.accuracyM <= _fixUsableM &&
          (f.at == null || now.difference(f.at!) <= _fixWindow))
        f,
  ];
  if (kept.length >= 3) {
    LocationFix? worst;
    var worstDistance = 0.0;
    for (final f in kept) {
      final others = [
        for (final o in kept)
          if (!identical(o, f)) o,
      ];
      final centre = MapPoint(
        lat: _median([for (final o in others) o.lat]),
        lng: _median([for (final o in others) o.lng]),
      );
      final d = distanceM(MapPoint(lat: f.lat, lng: f.lng), centre);
      if (d > math.max(3 * f.accuracyM, 50) && d > worstDistance) {
        worst = f;
        worstDistance = d;
      }
    }
    if (worst != null) kept = [...kept]..remove(worst);
  }
  if (kept.isEmpty) return (fix: null, quality: FixQuality.none);
  var best = kept.first;
  for (final f in kept.skip(1)) {
    final newer =
        (f.at ?? now).isAfter(best.at ?? now) ||
        (f.at ?? now).isAtSameMomentAs(best.at ?? now);
    if (f.accuracyM < best.accuracyM ||
        (f.accuracyM == best.accuracyM && newer)) {
      best = f;
    }
  }
  return (
    fix: best,
    quality: best.accuracyM <= ViewpointLimits.goodAccuracyM
        ? FixQuality.good
        : FixQuality.weak,
  );
}

// Metres per degree at [lat], for the small distances of one spot.
({double x, double y}) _flat(MapPoint p, double lat0) => (
  x: p.lng * GeoBounds.metersPerDegree * math.cos(lat0 * math.pi / 180),
  y: p.lat * GeoBounds.metersPerDegree,
);

bool _inside(MapPoint p, List<MapPoint> ring) {
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final a = ring[i], b = ring[j];
    if ((a.lat > p.lat) != (b.lat > p.lat) &&
        p.lng < (b.lng - a.lng) * (p.lat - a.lat) / (b.lat - a.lat) + a.lng) {
      inside = !inside;
    }
  }
  return inside;
}

double _edgeDistance(MapPoint p, List<MapPoint> ring) {
  final q = _flat(p, p.lat);
  var best = double.infinity;
  for (var i = 0; i < ring.length; i++) {
    final a = _flat(ring[i], p.lat);
    final b = _flat(ring[(i + 1) % ring.length], p.lat);
    final dx = b.x - a.x, dy = b.y - a.y;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0
        ? 0.0
        : (((q.x - a.x) * dx + (q.y - a.y) * dy) / len2).clamp(0.0, 1.0);
    final cx = a.x + t * dx, cy = a.y + t * dy;
    best = math.min(
      best,
      math.sqrt(math.pow(q.x - cx, 2) + math.pow(q.y - cy, 2)),
    );
  }
  return best;
}

/// The zone whose area contains [p], else the one with the nearest edge; null
/// when no zone has an area.
SpotZone? suggestZone(MapPoint p, List<SpotZone> zones) {
  SpotZone? nearest;
  var nearestM = double.infinity;
  for (final z in zones) {
    if (z.area.length < 3) continue;
    if (_inside(p, z.area)) return z;
    final d = _edgeDistance(p, z.area);
    if (d < nearestM) {
      nearestM = d;
      nearest = z;
    }
  }
  return nearest;
}

/// The nearest approved viewpoint of [approved] within 30 m of [p], else null.
({String id, String name, double meters})? nearestApproved(
  MapPoint p,
  Iterable<({String id, String name, MapPoint point})> approved,
) {
  ({String id, String name, double meters})? best;
  for (final a in approved) {
    final d = distanceM(p, a.point);
    if (d <= ViewpointLimits.duplicateM && (best == null || d < best.meters)) {
      best = (id: a.id, name: a.name, meters: d);
    }
  }
  return best;
}
