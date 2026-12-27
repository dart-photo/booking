// test/support/staff_world.dart
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';

import '../data/http/mock_api.dart';

class FakeSecureScreen implements SecureScreen {
  int holders = 0;

  @override
  Future<void> acquire() async => holders++;
  @override
  Future<void> release() async => holders--;
}

/// The API as a staff member's phone sees it (S23): role, session and queue
/// cards, over the real HTTP repositories, so [api] tells which calls a screen
/// makes. Other S23 screens add their routes to [api].
class FakeStaffWorld {
  FakeStaffWorld({this.role = 'support', this.uid = 'u1'}) {
    api.routes.addAll({
      'GET /v1/me/staff-role': (_) =>
          (200, {'role': role, 'mfaEnrolled': true, 'stepUpRequired': stepUp}),
      'GET /v1/staff/me': (_) => (
        200,
        {
          'uid': uid,
          'displayName': 'Ngọc Anh',
          'role': role,
          'authTime': signedInAt.toIso8601String(),
        },
      ),
      queuesCall: (_) => (200, {'items': cards}),
    });
  }

  final String uid;
  static const queuesCall = 'GET /v1/staff/overview/queues';

  /// Null for a customer.
  String? role;

  /// The server wants the second factor again.
  bool stepUp = false;
  final DateTime signedInAt = DateTime.utc(2026, 12, 27, 6, 5);

  /// 14:05 in Vietnam; the sign-in still counts for 11 hours.
  DateTime now = DateTime.utc(2026, 12, 27, 7, 5);
  List<Map<String, Object?>> cards = [];

  final api = MockApi();
  late final auth = FakeAuthRepository(initialUser: AuthUser(uid: uid));
  final shield = FakeSecureScreen();

  int get queueReads => api.calls.where((c) => c == queuesCall).length;
  Iterable<String> get staffCalls =>
      api.calls.where((c) => c.contains('/v1/staff/'));

  /// A card as the server sends it; its oldest item is [waited] old.
  Map<String, Object?> card(
    String id, {
    int open = 0,
    int late = 0,
    Duration? waited,
    bool error = false,
  }) => {
    'id': id,
    'title': 'Tên trên web',
    'icon': 'x',
    'href': '/staff/x',
    'open': open,
    'late': late,
    'oldestAt': waited == null ? null : now.subtract(waited).toIso8601String(),
    'error': error,
  };

  /// For a host with its own signed-in user, who must be [uid].
  List<Override> get apiOverrides => [
    apiClientProvider.overrideWithValue(api.api()),
    clockProvider.overrideWithValue(() => now),
  ];

  List<Override> get overrides => [
    ...apiOverrides,
    authRepositoryProvider.overrideWithValue(auth),
    secureScreenProvider.overrideWithValue(shield),
  ];

  /// Lets [time] pass for the timers and for the clock.
  Future<void> pass(WidgetTester tester, Duration time) async {
    now = now.add(time);
    await tester.pump(time);
    await settle(tester);
  }

  /// Loaders repeat, so a bounded number of frames.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}
