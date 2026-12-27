// lib/data/staff/staff_award.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/award/award.dart' show AwardResult;
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_json.dart';

/// Where an award is, as staff see it. Not `AwardStatus`: the owner's screens
/// never learn about [withdrawn].
enum StaffAwardStatus {
  pending('pending'),
  needsInfo('needs_info'),
  approved('approved'),
  rejected('rejected'),
  revoked('revoked'),
  withdrawn('withdrawn');

  const StaffAwardStatus(this.code);

  final String code;

  static StaffAwardStatus fromCode(String code) =>
      values.where((s) => s.code == code).firstOrNull ??
      (throw const ApiException(200, ApiException.malformed));
}

/// What the phone may decide. Taking an approval back is dashboard work and
/// has no value here.
enum StaffAwardAction {
  approve('approve', StaffAwardStatus.approved),
  needsInfo('needs_info', StaffAwardStatus.needsInfo),
  reject('reject', StaffAwardStatus.rejected);

  const StaffAwardAction(this.code, this.result);

  final String code;

  /// The status the award has once this went through.
  final StaffAwardStatus result;
}

/// One uploaded proof. The bytes come through `StaffFileRepository`.
@immutable
class StaffAwardFile {
  const StaffAwardFile({required this.id, required this.name});

  final String id;
  final String name;

  /// Whether the phone can show it; anything else is read on the dashboard.
  bool get isImage => const {
    'jpg',
    'jpeg',
    'png',
    'webp',
  }.contains(name.split('.').last.toLowerCase());
}

/// One award with what staff check it against (S23.07).
@immutable
class StaffAward {
  const StaffAward({
    required this.id,
    required this.competition,
    required this.year,
    this.category,
    this.result,
    required this.status,
    this.applicantName,
    required this.individual,
    required this.verified,
    required this.approvedCount,
    this.workTitle,
    this.files = const [],
    this.links = const [],
    this.reviewedBy,
  });

  factory StaffAward.fromJson(Object? json) {
    final j = StaffJson(json);
    final names = j.list('files', _text);
    final ids = j.list('fileIds', _text);
    if (names.length != ids.length) {
      throw const ApiException(200, ApiException.malformed);
    }
    final work = j.optObject('workPost');
    return StaffAward(
      id: j.str('id'),
      competition: j.str('competition'),
      year: j.integer('year'),
      category: j.optStr('category'),
      result: AwardResult.fromCode(j.str('result')),
      status: StaffAwardStatus.fromCode(j.str('status')),
      applicantName: j.optStr('photographerName'),
      individual: j.str('providerType') == 'individual',
      verified: j.boolean('verified'),
      approvedCount: j.integer('approvedCount'),
      workTitle: work?.str('title'),
      files: [
        for (final (i, id) in ids.indexed)
          StaffAwardFile(id: id, name: names[i]),
      ],
      links: j.list('links', _webLink).nonNulls.toList(),
      reviewedBy: j.optStr('reviewedBy'),
    );
  }

  final String id;
  final String competition;
  final int year;
  final String? category;

  /// Null for a code this app does not know.
  final AwardResult? result;
  final StaffAwardStatus status;
  final String? applicantName;

  /// A photographer on their own, who can still reach the artist tier.
  final bool individual;
  final bool verified;

  /// How many other awards of the applicant are approved.
  final int approvedCount;
  final String? workTitle;
  final List<StaffAwardFile> files;

  /// `http` and `https` only; the host is read from the link itself, so what
  /// is shown is what opens.
  final List<Uri> links;

  /// Uid of the staff member who decided last.
  final String? reviewedBy;
}

String _text(Object? json) => json is String
    ? json
    : throw const ApiException(200, ApiException.malformed);

/// Null for anything that is not a web page.
Uri? _webLink(Object? json) {
  final uri = Uri.tryParse(StaffJson(json).str('url'));
  if (uri == null || uri.host.isEmpty) return null;
  return uri.isScheme('https') || uri.isScheme('http') ? uri : null;
}
