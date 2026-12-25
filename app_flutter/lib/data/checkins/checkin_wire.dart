// lib/data/checkins/checkin_wire.dart
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

double _num(Object? v) => v is num ? v.toDouble() : _malformed();
int _int(Object? v) => v is int ? v : _malformed();
String _str(Object? v) => v is String ? v : _malformed();

DensityCell densityCellFromJson(Object? json) {
  final j = _map(json);
  return DensityCell(
    cell: _str(j['cell']),
    lat: _num(j['lat']),
    lng: _num(j['lng']),
    count: _int(j['count']),
  );
}

DensitySpot densitySpotFromJson(Object? json) {
  final j = _map(json);
  return DensitySpot(
    spotId: _str(j['spotId']),
    name: _str(j['name']),
    lat: _num(j['lat']),
    lng: _num(j['lng']),
    count: _int(j['count']),
    coverUrl: j['coverUrl'] as String?,
  );
}

/// `CheckinDensity`; `spots` is absent below zoom 15.
DensityPage checkinDensityFromJson(Object? json) {
  final j = _map(json);
  final precision = j['precision'];
  if (precision != null && precision is! int) _malformed();
  return DensityPage(
    precision: precision as int?,
    cells: listReported(j['items'], densityCellFromJson, list: 'density cells'),
    spots: j['spots'] == null
        ? const []
        : listReported(j['spots'], densitySpotFromJson, list: 'density spots'),
  );
}

CheckinEntry checkinItemFromJson(Object? json) {
  final j = _map(json);
  final post = j['post'];
  if (post != null && post is! Map) _malformed();
  final source = switch (j['source']) {
    'post' => CheckinSource.post,
    'handover' => CheckinSource.handover,
    _ => _malformed(),
  };
  return CheckinEntry(
    id: _str(j['id']),
    spotId: _str(j['spotId']),
    spotName: _str(j['spotName']),
    city: _str(j['city']),
    takenAt: DateTime.tryParse(_str(j['takenAt']))?.toUtc() ?? _malformed(),
    inSeason: j['inSeason'] is bool ? j['inSeason'] as bool : _malformed(),
    source: source,
    month: _str(j['month']),
    postId: post is Map ? _str(post['id']) : null,
    imageUrl: post is Map ? post['imageUrl'] as String? : null,
  );
}

TimelinePage checkinPageFromJson(Object? json) {
  final j = _map(json);
  return TimelinePage(
    items: listReported(j['items'], checkinItemFromJson, list: 'checkins'),
    next: j['next'] as String?,
  );
}

bool checkinSettingsFromJson(Object? json) {
  final v = _map(json)['timelinePublic'];
  return v is bool ? v : _malformed();
}

Map<String, Object?> checkinSettingsBody(bool timelinePublic) => {
  'timelinePublic': timelinePublic,
};
