// lib/data/spots/spot_rules.dart
import 'package:photobooking/core/geo.dart';
import 'package:photobooking/core/text_fold.dart';
import 'package:photobooking/core/widgets/availability_calendar.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/location/fallback_areas.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/spots/spot.dart';

const int spotBookingGapMinutes = 15;

/// Maps an areaId (e.g. `hcm-q1`, `hn-ba-dinh`, `da-lat`, `can-tho-ninh-kieu`)
/// to its region: the province code of the catalogue (`parentCode`), else the
/// legacy `hcm`/`hn`/`dn` prefix rule, else the id itself. Null/empty → 'all'.
String regionOfArea(String? areaId) {
  if (areaId == null || areaId.isEmpty) return 'all';
  for (final a in AppConfig.current.areas) {
    if (a.code == areaId && a.parentCode != null) return a.parentCode!;
  }
  final dashIdx = areaId.indexOf('-');
  if (dashIdx > 0) {
    final prefix = areaId.substring(0, dashIdx);
    if (prefix == 'hcm' || prefix == 'hn' || prefix == 'dn') {
      return prefix;
    }
  }
  return areaId;
}

/// Farthest an area centre may be from a location to give it a region.
const double regionMaxKm = 60;

/// Region for a location: [areaId]'s region if set; else the province of the
/// catalogue (config areas, falling back to [fallbackAreas] when the config
/// has none) whose centre is nearest to [lat]/[lng] within [regionMaxKm]; else
/// null (the caller shows the unfiltered list).
String? regionForLocation({String? areaId, double? lat, double? lng}) {
  if (areaId != null && areaId.isNotEmpty) {
    return regionOfArea(areaId);
  }
  if (lat == null || lng == null) return null;
  final all = AppConfig.current.areas;
  final provinces = all.where((a) => a.level == 'province');
  final rows = (provinces.isNotEmpty ? provinces : all)
      .map((a) => (id: a.code, lat: a.lat, lng: a.lng))
      .toList();
  if (rows.isEmpty) {
    rows.addAll(fallbackAreas.map((a) => (id: a.id, lat: a.lat, lng: a.lng)));
  }
  String? nearest;
  var min = double.infinity;
  for (final r in rows) {
    final d = haversineKm(lat, lng, r.lat, r.lng);
    if (d < min) {
      min = d;
      nearest = r.id;
    }
  }
  if (nearest == null || min > regionMaxKm) return null;
  return regionOfArea(nearest);
}

/// True if [months] is non-empty and contains [month] (1..12).
bool inSeason(List<int> months, int month) {
  return months.isNotEmpty && months.contains(month);
}

/// True if [months] is empty or contains [month].
bool seasonOk(List<int> months, int month) {
  return months.isEmpty || inSeason(months, month);
}

/// Last month of the continuous season run containing [month].
/// Returns null if [month] is not in [months].
/// Wraps 12 → 1.
int? seasonRunEnd(List<int> months, int month) {
  if (!months.contains(month)) return null;

  final set = months.toSet();
  if (set.length == 12) {
    return ((month + 10) % 12) + 1;
  }

  var curr = month;
  while (true) {
    final next = (curr % 12) + 1;
    if (set.contains(next)) {
      curr = next;
    } else {
      break;
    }
  }
  return curr;
}

int minutesOfTime(String t) {
  final parts = t.split(':');
  return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
}

String timeOfMinutes(int minutes) {
  final hh = (minutes ~/ 60).toString().padLeft(2, '0');
  final mm = (minutes % 60).toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Returns slots [start, start + slotMinutes] every slotMinutes + gapMinutes
/// from window.start while slot ends <= window.end.
List<({String start, String end})> slotsFor(
  SpotWindow window,
  int slotMinutes,
  int gapMinutes,
) {
  final wStart = minutesOfTime(window.start);
  final wEnd = minutesOfTime(window.end);
  final slots = <({String start, String end})>[];

  var cursor = wStart;
  while (cursor + slotMinutes <= wEnd) {
    slots.add((
      start: timeOfMinutes(cursor),
      end: timeOfMinutes(cursor + slotMinutes),
    ));
    cursor += slotMinutes + gapMinutes;
  }
  return slots;
}

int requiredGap(SpotInterval a, SpotInterval b) {
  if (a.offerId != null && a.offerId == b.offerId) {
    return 0;
  }
  return spotBookingGapMinutes;
}

bool clashes(SpotInterval c, List<SpotInterval> taken) {
  final cStart = minutesOfTime(c.start);
  final cEnd = minutesOfTime(c.end);

  for (final t in taken) {
    final tStart = minutesOfTime(t.start);
    final tEnd = minutesOfTime(t.end);
    final gap = requiredGap(c, t);

    if (cEnd <= tStart) {
      if (tStart - cEnd < gap) return true;
    } else if (tEnd <= cStart) {
      if (cStart - tEnd < gap) return true;
    } else {
      return true;
    }
  }
  return false;
}

/// Candidate start times for a package booking within window, avoiding taken intervals.
List<String> freeStartTimes(
  SpotWindow window,
  int durationMinutes,
  List<SpotInterval> taken, {
  int step = 30,
}) {
  final wStart = minutesOfTime(window.start);
  final wEnd = minutesOfTime(window.end);
  final result = <String>[];

  for (var cursor = wStart; cursor + durationMinutes <= wEnd; cursor += step) {
    final startStr = timeOfMinutes(cursor);
    final endStr = timeOfMinutes(cursor + durationMinutes);
    final candidate = SpotInterval(start: startStr, end: endStr);
    if (!clashes(candidate, taken)) {
      result.add(startStr);
    }
  }
  return result;
}

/// Returns slot offers with their free/taken status.
List<({String start, String end, bool free})> freeSlots(
  SpotWindow window,
  SlotOffer offer,
  List<SpotInterval> taken,
) {
  final slots = slotsFor(window, offer.slotMinutes, offer.gapMinutes);
  return slots.map((s) {
    final iv = SpotInterval(start: s.start, end: s.end, offerId: offer.id);
    return (start: s.start, end: s.end, free: !clashes(iv, taken));
  }).toList();
}

/// Orders spots: pinned first, then hot in season by score, then the rest by distance from origin.
List<SpotEntry> orderSpots(
  List<SpotEntry> all, {
  required int month,
  double? lat,
  double? lng,
}) {
  final pinned = all.where((s) => !s.hidden && s.pinned).toList();

  final hot =
      all.where((s) {
        if (s.hidden || s.pinned || s.hotScore <= 0) return false;
        return s.seasonMonths.isEmpty || inSeason(s.seasonMonths, month);
      }).toList()..sort((a, b) {
        final scoreCmp = b.hotScore.compareTo(a.hotScore);
        if (scoreCmp != 0) return scoreCmp;
        return a.name.compareTo(b.name);
      });

  final pinnedOrHotIds = <String>{
    ...pinned.map((s) => s.spotId),
    ...hot.map((s) => s.spotId),
  };

  final rest = all.where((s) => !pinnedOrHotIds.contains(s.spotId)).toList();
  if (lat != null && lng != null) {
    rest.sort((a, b) {
      final distA = haversineKm(lat, lng, a.lat, a.lng);
      final distB = haversineKm(lat, lng, b.lat, b.lng);
      final cmp = distA.compareTo(distB);
      if (cmp != 0) return cmp;
      return a.name.compareTo(b.name);
    });
  } else {
    rest.sort((a, b) => a.name.compareTo(b.name));
  }

  return [...pinned, ...hot, ...rest];
}

/// Expands weekly repetition: dates from [from] to [to] (inclusive) where weekday is in [weekdays].
List<String> expandWeekly(Set<int> weekdays, String from, String to) {
  final fromParts = from.split('-').map(int.parse).toList();
  final toParts = to.split('-').map(int.parse).toList();
  var curr = DateTime.utc(fromParts[0], fromParts[1], fromParts[2]);
  final end = DateTime.utc(toParts[0], toParts[1], toParts[2]);

  final result = <String>[];
  while (!curr.isAfter(end)) {
    if (weekdays.contains(curr.weekday)) {
      final y = curr.year.toString().padLeft(4, '0');
      final m = curr.month.toString().padLeft(2, '0');
      final d = curr.day.toString().padLeft(2, '0');
      result.add('$y-$m-$d');
    }
    curr = DateTime.utc(curr.year, curr.month, curr.day + 1);
  }
  return result;
}

enum SpotDayConflictReason { booked, pending, off, spot, full }

/// Reports conflicts for a list of days against own availability.
///
/// [scheduleId] is the schedule being edited: its own days are free. A day may
/// hold several schedules (be#175): one of [mySchedules] at another spot than
/// [spotId] leaves the day free. The same spot, a studio's schedule (one spot
/// per member per day) and a schedule not in [mySchedules] take it.
Map<String, SpotDayConflictReason> scheduleConflicts(
  List<String> days,
  Map<DateTime, AvailabilityDay> mine, {
  String? scheduleId,
  String? spotId,
  List<SpotSchedule> mySchedules = const [],
}) {
  final conflicts = <String, SpotDayConflictReason>{};
  final known = {for (final s in mySchedules) s.id: s};
  bool takes(String id) {
    if (id == scheduleId) return false;
    final s = known[id];
    return s == null || s.assigneeId != null || s.spotId == spotId;
  }

  for (final dayStr in days) {
    final parts = dayStr.split('-').map(int.parse).toList();
    final dt = DateTime.utc(parts[0], parts[1], parts[2]);

    final entry = mine[dt];
    if (entry == null) continue;

    final held = entry.heldBy;
    if (held.isNotEmpty || entry.rawState == 'spot') {
      if (held.isEmpty || held.any(takes)) {
        conflicts[dayStr] = SpotDayConflictReason.spot;
      }
    } else {
      switch (entry.state) {
        case DayState.off:
          conflicts[dayStr] = SpotDayConflictReason.off;
        case DayState.pending:
          conflicts[dayStr] = SpotDayConflictReason.pending;
        case DayState.booked:
          conflicts[dayStr] = SpotDayConflictReason.booked;
        case DayState.full:
          conflicts[dayStr] = SpotDayConflictReason.full;
        case DayState.free:
          break;
      }
    }
  }

  return conflicts;
}

/// Domain `SPOT_EVENT_SLACK_M`: an event may sit this far outside a spot's radius.
const int spotEventSlackM = 500;

double _metersBetween(double lat1, double lng1, double lat2, double lng2) =>
    haversineKm(lat1, lng1, lat2, lng2) * 1000;

/// S12.01 "Điểm chụp": the spots to offer, best first. With a point (the
/// event place, or the organizer's device position), spots whose radius plus
/// [spotEventSlackM] reaches it come first, nearest first, then the others by
/// distance; without a point, the hottest first (name as the last tie-break).
List<SpotEntry> spotsForEvent(List<SpotEntry> all, {double? lat, double? lng}) {
  final list = [...all];
  if (lat == null || lng == null) {
    list.sort((a, b) {
      final cmp = b.hotScore.compareTo(a.hotScore);
      return cmp != 0 ? cmp : a.name.compareTo(b.name);
    });
    return list;
  }
  double dist(SpotEntry s) => _metersBetween(lat, lng, s.lat, s.lng);
  bool covers(SpotEntry s) => dist(s) <= s.radiusM + spotEventSlackM;
  list.sort((a, b) {
    final ca = covers(a);
    final cb = covers(b);
    if (ca != cb) return ca ? -1 : 1;
    final cmp = dist(a).compareTo(dist(b));
    return cmp != 0 ? cmp : a.name.compareTo(b.name);
  });
  return list;
}

/// S10.01 "Gắn với {tên điểm}": the spot to suggest for a post. Needs a
/// location text. The spot whose accent-folded name is contained in the text
/// (the longest name wins) or that contains the text wins first; otherwise the
/// nearest spot whose radius holds the device position. Null when none fits.
SpotEntry? suggestSpotForPost({
  required String locationText,
  double? lat,
  double? lng,
  required List<SpotEntry> spots,
}) {
  final text = foldVietnamese(locationText.trim());
  if (text.length < 3) {
    return null;
  }
  SpotEntry? nameInText;
  var nameInTextLen = 0;
  SpotEntry? textInName;
  var textInNameLen = 1 << 30;
  for (final s in spots) {
    final name = foldVietnamese(s.name.trim());
    if (name.isEmpty) continue;
    if (text.contains(name)) {
      if (name.length > nameInTextLen) {
        nameInText = s;
        nameInTextLen = name.length;
      }
    } else if (name.contains(text) && name.length < textInNameLen) {
      textInName = s;
      textInNameLen = name.length;
    }
  }
  final byText = nameInText ?? textInName;
  if (byText != null) {
    return byText;
  }
  if (lat == null || lng == null) {
    return null;
  }
  SpotEntry? best;
  var bestDist = double.infinity;
  for (final s in spots) {
    final d = _metersBetween(lat, lng, s.lat, s.lng);
    if (d <= s.radiusM && d < bestDist) {
      best = s;
      bestDist = d;
    }
  }
  return best;
}

/// Domain limits (`spot_schedule.ts`, spec §5.1).
const int kSpotScheduleMaxDays = 40;
const int kSpotScheduleDaysAhead = 60;
const int kSpotScheduleMaxOpen = 8;
const String kSpotWindowEarliest = '05:00';
const String kSpotWindowLatest = '21:00';
const int kSpotWindowMinMinutes = 60;
const int kSpotWindowMaxMinutes = 720;
const int kSpotWindowStepMinutes = 15;

/// Domain limits (`spot_slots.ts`, spec §5.2).
const int kSlotNameMin = 3;
const int kSlotNameMax = 60;
const int kSlotPriceMin = 10000;
const int kSlotPriceMax = 100000000;
const int kSlotMinutesMin = 15;
const int kSlotMinutesMax = 90;
const int kSlotGapMax = 30;
const int kSlotStepMinutes = 5;
const int kSlotPhotosMax = 500;
const int kSlotDeliveryMax = 30;

/// Whether [window] is on the 15-minute grid, inside 05:00–21:00 and 1–12 h.
bool spotWindowValid(SpotWindow window) {
  final start = minutesOfTime(window.start);
  final end = minutesOfTime(window.end);
  final length = end - start;
  return start % kSpotWindowStepMinutes == 0 &&
      end % kSpotWindowStepMinutes == 0 &&
      start >= minutesOfTime(kSpotWindowEarliest) &&
      end <= minutesOfTime(kSpotWindowLatest) &&
      length >= kSpotWindowMinMinutes &&
      length <= kSpotWindowMaxMinutes;
}

/// Open schedules of the signed-in provider with a day from today: the
/// "{n} / 8" count (`schedule_limit` counts the same).
int openScheduleCount(List<SpotSchedule> schedules, String today) => schedules
    .where((s) => s.open && s.days.any((d) => d.compareTo(today) >= 0))
    .length;
