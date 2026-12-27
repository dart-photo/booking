// lib/features/viewpoints/viewpoint_format.dart
import 'dart:ui' show Color;

import 'package:intl/intl.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// `1.411 m`.
String formatMeters(num m) => '${NumberFormat('#,##0', 'vi').format(m)} m';

/// The way left to walk: `240 m` (to 10 m from 100 m up), `1,2 km`, `18 km`.
String navDistance(double m) =>
    m < 995 ? '${_navMetres(m)} m' : '${_navKm(m)} km';

/// [navDistance] with its unit written out, for a screen reader.
String navDistanceSpoken(AppLocalizations l, double m) => m < 995
    ? l.s2907_metres('${_navMetres(m)}')
    : l.s2907_kilometres(_navKm(m));

int _navMetres(double m) => m < 100 ? m.round() : (m / 10).round() * 10;

String _navKm(double m) =>
    NumberFormat(m < 9950 ? '#,##0.0' : '#,##0', 'vi').format(m / 1000);

String bestTimeLabel(AppLocalizations l, BestTime t) => switch (t) {
  BestTime.sunrise => l.vpBestTime_sunrise,
  BestTime.morning => l.vpBestTime_morning,
  BestTime.noon => l.vpBestTime_noon,
  BestTime.afternoon => l.vpBestTime_afternoon,
  BestTime.sunset => l.vpBestTime_sunset,
  BestTime.night => l.vpBestTime_night,
};

/// One of 8 directions of 45 degrees, centred on north (D16).
String headingLabel(AppLocalizations l, int deg) {
  final i = ((deg % 360 + 360) % 360 + 22.5) ~/ 45 % 8;
  return [
    l.vpHeading_n,
    l.vpHeading_ne,
    l.vpHeading_e,
    l.vpHeading_se,
    l.vpHeading_s,
    l.vpHeading_sw,
    l.vpHeading_w,
    l.vpHeading_nw,
  ][i];
}

/// `Tháng 1–4`, `Tháng 11–2` (wrapping the year), `Tháng 1, 3, 5`; null when
/// empty (D16).
String? monthsLabel(AppLocalizations l, List<int> months) {
  final set = ({...months}.toList()..sort());
  if (set.isEmpty) return null;
  // A run is contiguous when the circle of months has at most one gap.
  final gaps = <int>[
    for (var i = 0; i < set.length; i++)
      if (set[(i + 1) % set.length] != set[i] % 12 + 1) i,
  ];
  if (gaps.length > 1 || (gaps.isEmpty && set.length != 12)) {
    return l.vpMonths(set.join(', '));
  }
  if (set.length == 1) return l.vpMonths('${set.first}');
  final end = gaps.isEmpty ? set.last : set[gaps.first];
  final start = gaps.isEmpty ? set.first : set[(gaps.first + 1) % set.length];
  return l.vpMonths('$start–$end');
}

/// Whether one of [times] is the best time at [nowUtc], read in Vietnam time
/// (D16).
bool bestNow(List<BestTime> times, DateTime nowUtc) {
  final h = toVn(nowUtc).hour;
  bool inWindow(BestTime t) => switch (t) {
    BestTime.sunrise => h >= 5 && h < 7,
    BestTime.morning => h >= 7 && h < 10,
    BestTime.noon => h >= 10 && h < 14,
    BestTime.afternoon => h >= 14 && h < 17,
    BestTime.sunset => h >= 17 && h < 19,
    BestTime.night => h >= 19 || h < 5,
  };
  return times.any(inWindow);
}

/// D13: pinned first by `pinnedRank` then id, then the rest by elevation
/// descending (null last) outdoors, or by floor position then name on a
/// floored spot. [pinnedFirst] false ignores the pins ("Cao nhất").
List<PublicViewpoint> orderViewpoints(
  List<PublicViewpoint> vps,
  List<SpotFloor> floors, {
  bool pinnedFirst = true,
}) {
  final pinned = <PublicViewpoint>[
    if (pinnedFirst) ...vps.where((v) => v.pinnedRank != null),
  ]..sort((a, b) {
      final c = a.pinnedRank!.compareTo(b.pinnedRank!);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final rest = [
    for (final v in vps)
      if (!pinnedFirst || v.pinnedRank == null) v,
  ];
  int floorPos(PublicViewpoint v) {
    final i = floors.indexOfCode(v.floorCode);
    return i < 0 ? floors.length : i;
  }

  rest.sort((a, b) {
    if (floors.isNotEmpty) {
      final c = floorPos(a).compareTo(floorPos(b));
      if (c != 0) return c;
      return a.name.compareTo(b.name);
    }
    final ea = a.elevationM, eb = b.elevationM;
    if (ea != eb) {
      if (ea == null) return 1;
      if (eb == null) return -1;
      return eb.compareTo(ea);
    }
    return a.name.compareTo(b.name);
  });
  return [...pinned, ...rest];
}

extension on List<SpotFloor> {
  int indexOfCode(String? code) =>
      code == null ? -1 : indexWhere((f) => f.code == code);
}

/// D14: `shortName` when set, else `name`.
String vpLabel(PublicViewpoint v) => v.shortName ?? v.name;

String staffVpLabel(StaffViewpoint v) => v.shortName ?? v.name;

/// D14: `{m} · {label}` outdoors, `{floorCode} · {label}` on the selected
/// floor and `{floorCode}` on the others.
String pinLabel(
  PublicViewpoint v, {
  SpotFloor? floor,
  bool selectedFloor = true,
}) {
  final code = floor?.code ?? v.floorCode;
  if (code != null) return selectedFloor ? '$code · ${vpLabel(v)}' : code;
  final e = v.elevationM;
  return e == null ? vpLabel(v) : '${formatMeters(e)} · ${vpLabel(v)}';
}

/// The zone's colour, else the brand colour.
Color zoneColor(SpotViewpoints s, String? zoneId) {
  for (final z in s.layout.zones) {
    if (z.id == zoneId) return z.color;
  }
  return AppColors.primary;
}
