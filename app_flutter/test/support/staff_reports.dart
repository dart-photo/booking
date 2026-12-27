// test/support/staff_reports.dart

/// Answers of the S23.05 routes, as the contract writes them.
Map<String, Object?> reportRowJson(
  String key, {
  String? owner = 'Quang Studio',
  int reporters = 1,
  String? topReason = 'spam',
  bool priority = false,
  bool overdue = false,
  bool handled = false,
  String? openSince = '2026-12-27T06:25:00.000Z',
  String? name,
  String? excerpt,
  String? imageUrl,
}) => {
  'targetKey': key,
  'targetType': key.split(':').first,
  'targetId': key.split(':').last,
  'chatId': null,
  'ownerId': owner == null ? null : 'o1',
  'ownerName': owner,
  'reporterCount': reporters,
  'reasons': {?topReason: reporters},
  'topReason': topReason,
  'priority': priority,
  'overdue': overdue,
  'status': handled ? 'handled' : 'open',
  'firstAt': '2026-12-26T05:05:00.000Z',
  'lastAt': '2026-12-27T06:25:00.000Z',
  'openSince': handled ? null : openSince,
  'decidedBy': handled ? 's1' : null,
  'decidedAt': handled ? '2026-12-27T03:00:00.000Z' : null,
  'staffNote': handled ? 'Đã nhắc chủ bài.' : null,
  'snapshot': {'name': name, 'excerpt': excerpt, 'imageUrl': imageUrl},
};

Map<String, Object?> reportOwnerJson({
  String status = 'active',
  String? until,
  int ageDays = 3,
}) => {
  'uid': 'o1',
  'name': 'Quang Studio',
  'role': 'provider',
  'providerType': 'studio',
  'createdAt': '2026-12-24T00:00:00.000Z',
  'ageDays': ageDays,
  'verified': false,
  'priorActions': 2,
  'moderation': {'status': status, 'until': until, 'reason': null},
};

Map<String, Object?> reportDetailJson(
  Map<String, Object?> group, {
  Map<String, Object?>? owner,
  Map<String, Object?>? current,
}) => {
  'group': group,
  'current':
      current ??
      <String, Object?>{
        'deleted': false,
        ...group['snapshot']! as Map<String, Object?>,
      },
  'owner': owner,
  'reports': [
    {
      'reportId': 'r1',
      'reporterId': 'c1',
      'reporterName': 'Lê Minh',
      'reporterCreatedAt': '2026-12-25T00:00:00.000Z',
      'newAccount': true,
      'reason': 'scam',
      'text': 'Đòi chuyển khoản trước',
      'at': '2026-12-26T05:05:00.000Z',
      'status': 'open',
    },
    {
      'reportId': 'r2',
      'reporterId': 'c2',
      'reporterName': null,
      'reporterCreatedAt': null,
      'newAccount': false,
      'reason': 'some_new_code',
      'text': null,
      'at': '2026-12-26T06:05:00.000Z',
      'status': 'open',
    },
  ],
};

Map<String, Object?> reportDecisionJson(String key, {bool already = false}) => {
  'targetKey': key,
  'status': 'actioned',
  'note': 'ghi chú',
  'decidedBy': 's1',
  'decidedAt': '2026-12-27T07:05:00.000Z',
  'closedReports': already ? 0 : 1,
  'alreadyDecided': already,
  'suspension': null,
};
