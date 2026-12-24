// S13.09: the caller's side of the meeting map. Their own position is read
// while the screen is open; it leaves the device only after "Chia sẻ vị trí
// của tôi", at most every [kMeetSendEvery], and is deleted from the server on
// stop, in the background and when the screen closes.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/instant/instant_repository.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/meet.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart' show SpotFloor;
import 'package:photobooking/features/explore/location_controller.dart';

/// The server refuses a point within 4 s of the last one.
const kMeetSendEvery = Duration(seconds: 5);

@immutable
class MeetUi {
  const MeetUi({this.me, this.sharing = false, this.floor, this.permission});

  /// Where the caller stands, shared or not; null until the first fix.
  final MeetPerson? me;
  final bool sharing;

  /// The floor the caller says they are on (GPS cannot tell).
  final SpotFloor? floor;

  /// Set once asked for; anything but granted shows why nothing is shared.
  final LocationPermissionStatus? permission;
}

final meetControllerProvider = NotifierProvider.autoDispose
    .family<MeetController, MeetUi, String>(MeetController.new);

class MeetController extends Notifier<MeetUi> {
  MeetController(this.requestId);

  final String requestId;

  late InstantRepository _repo;
  StreamSubscription<LocationFix>? _fixes;
  DateTime? _sentAt;

  /// The writes in order, so a stop never overtakes the point before it.
  Future<void> _writes = Future.value();
  bool _onServer = false;
  bool _foreground = true;

  LocationRepository get _location => ref.read(locationRepositoryProvider);

  @override
  MeetUi build() {
    _repo = ref.read(instantRepositoryProvider);
    ref.onDispose(_halt);
    unawaited(_open());
    return const MeetUi();
  }

  /// Shows the caller to themself when the OS already allows it; asking waits
  /// for the button.
  Future<void> _open() async {
    final status = await _location.permissionStatus();
    if (!ref.mounted || status != LocationPermissionStatus.granted) return;
    // Allowed since, in the system settings: the button shares again.
    if (state.permission != null && !state.sharing) {
      state = MeetUi(me: state.me, floor: state.floor);
    }
    _listen();
  }

  void _listen() {
    if (!_foreground || _fixes != null) return;
    _fixes = _location.watchFixes().listen(_onFix, onError: (Object _) {});
  }

  void _set({MeetPerson? me, bool? sharing, SpotFloor? floor}) =>
      state = MeetUi(
        me: me ?? state.me,
        sharing: sharing ?? state.sharing,
        floor: floor ?? state.floor,
        permission: state.permission,
      );

  void _onFix(LocationFix fix) {
    if (!ref.mounted) return;
    _set(
      me: MeetPerson(
        at: MapPoint(lat: fix.lat, lng: fix.lng),
        accuracyM: fix.accuracyM,
        seenAt: ref.read(clockProvider)(),
        heightM: state.floor?.heightM,
      ),
    );
    _send();
  }

  /// Sends the caller's point when one is due.
  void _send() {
    final me = state.me;
    final sentAt = _sentAt;
    if (!state.sharing || !_foreground || me == null) return;
    final now = ref.read(clockProvider)();
    if (sentAt != null && now.difference(sentAt) < kMeetSendEvery) return;
    _sentAt = now;
    _onServer = true;
    _write(() => _repo.shareMeetPoint(requestId, me));
  }

  void _write(Future<void> Function() call) {
    _writes = _writes.then((_) async {
      try {
        await call();
      } on Object catch (e) {
        // Offline or refused: the next fix tries again, and the server drops
        // a point nobody refreshes.
        debugPrint('instant meet point failed: ${instantErrorCodeOf(e)}');
      }
    });
  }

  /// Reads no more positions and deletes the shared one.
  void _halt() {
    unawaited(_fixes?.cancel());
    _fixes = null;
    _unshare();
  }

  void _unshare() {
    _sentAt = null;
    if (!_onServer) return;
    _onServer = false;
    final repo = _repo;
    _write(() => repo.stopMeetPoint(requestId));
  }

  /// "Chia sẻ vị trí của tôi": asks the OS when needed, then starts sending.
  Future<void> share() async {
    var status = await _location.permissionStatus();
    if (status == LocationPermissionStatus.notAsked ||
        status == LocationPermissionStatus.denied) {
      try {
        status = await _location.request();
      } on Object catch (e) {
        debugPrint('instant meet location failed: ${e.runtimeType}');
      }
    }
    if (!ref.mounted) return;
    final granted = status == LocationPermissionStatus.granted;
    state = MeetUi(
      me: state.me,
      floor: state.floor,
      sharing: granted,
      permission: status,
    );
    if (!granted) return;
    // A position known to a kilometre finds nobody.
    await _location.ensurePreciseAccuracy();
    if (!ref.mounted) return;
    _listen();
    _send();
  }

  void stop() {
    _set(sharing: false);
    _unshare();
  }

  /// The other person sees the new floor with the next point.
  void setFloor(SpotFloor floor) {
    final me = state.me;
    _set(
      floor: floor,
      me: me == null
          ? null
          : MeetPerson(
              at: me.at,
              accuracyM: me.accuracyM,
              seenAt: me.seenAt,
              heightM: floor.heightM,
            ),
    );
  }

  Future<void> openSettings() =>
      state.permission == LocationPermissionStatus.serviceOff
      ? _location.openLocationSettings()
      : _location.openSettings();

  /// Foreground only: nobody is followed with the app away.
  void setForeground(bool foreground) {
    if (foreground == _foreground) return;
    _foreground = foreground;
    if (!foreground) {
      _halt();
    } else if (state.sharing) {
      _listen();
    } else {
      unawaited(_open());
    }
  }
}
