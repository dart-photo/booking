// S13.09: the caller's side of the meeting map. Their own position is read
// while the screen is open; it leaves the device only after "Chia sẻ vị trí
// của tôi", at most every [kMeetSendEvery], and is deleted from the server on
// stop, in the background and when the screen closes. Apart from sharing, the
// walk collector keeps the same fixes when the user agreed to that (be#226).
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
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart' show SpotFloor;
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/instant/meet_avatar.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';

/// The server refuses a point within 4 s of the last one.
const kMeetSendEvery = Duration(seconds: 5);

/// How often a delete that failed is tried again; after [kMeetExpires] the
/// server no longer shows the point anyway.
const kMeetRetryEvery = Duration(seconds: 5);

@immutable
class MeetUi {
  const MeetUi({
    this.me,
    this.sharing = false,
    this.floor,
    this.permission,
    this.coarse = false,
    this.removing = false,
  });

  /// Where the caller stands, shared or not; null until the first usable fix.
  final MeetPerson? me;
  final bool sharing;

  /// The floor the caller says they are on (GPS cannot tell).
  final SpotFloor? floor;

  /// Set once asked for; anything but granted shows why nothing is shared.
  final LocationPermissionStatus? permission;

  /// Only approximate location is allowed: too vague to share.
  final bool coarse;

  /// Stopped, but the server has not confirmed the delete yet.
  final bool removing;
}

final meetControllerProvider = NotifierProvider.autoDispose
    .family<MeetController, MeetUi, String>(MeetController.new);

class MeetController extends Notifier<MeetUi> {
  MeetController(this.requestId);

  final String requestId;

  late InstantRepository _repo;
  StreamSubscription<LocationFix>? _fixes;
  Timer? _relisten;
  DateTime? _sentAt;

  /// The writes in order, so a stop never overtakes the point before it.
  Future<void> _writes = Future.value();

  /// The server may hold a point: from the first send to a confirmed delete.
  bool _onServer = false;

  /// Names the running delete; a newer stop or a new point ends its retries.
  int _removal = 0;
  Timer? _retry;
  bool _foreground = true;
  bool _asking = false;
  bool _closed = false;

  /// Takes the fixes shown here, shared or not.
  WalkFeed? _walk;

  LocationRepository get _location => ref.read(locationRepositoryProvider);

  @override
  MeetUi build() {
    _repo = ref.read(instantRepositoryProvider);
    // Agreed, or agreed again, with the map open.
    ref.listen(walkCollectAllowedProvider, (_, _) {
      if (_walk != null) _openWalk();
    });
    ref.onDispose(() {
      _closed = true;
      _halt();
      _closeWalk();
    });
    unawaited(_open());
    return const MeetUi();
  }

  /// Shows the caller to themself when the OS already allows it; asking waits
  /// for the button.
  Future<void> _open() async {
    final status = await _location.permissionStatus();
    if (_closed || status != LocationPermissionStatus.granted) return;
    // Allowed since, in the system settings: the button shares again.
    if (!state.sharing && !_asking) {
      state = MeetUi(
        me: state.me,
        floor: state.floor,
        removing: state.removing,
      );
    }
    _listen();
  }

  /// Opened before the last one closes, so both are one walk; S14.03 under
  /// this screen shares it.
  void _openWalk() {
    final before = _walk;
    _walk = ref
        .read(walkCollectorProvider.notifier)
        .open('instant:$requestId', WalkSource.meetMap);
    unawaited(before?.close());
  }

  void _closeWalk() {
    unawaited(_walk?.close());
    _walk = null;
  }

  void _listen() {
    if (_closed || !_foreground || _fixes != null) return;
    if (_walk == null) _openWalk();
    _fixes = _location.watchFixes().listen(
      _onFix,
      onError: (Object _) => unawaited(_lost()),
      onDone: () => unawaited(_lost()),
    );
  }

  /// The positions stopped coming (location switched off, permission taken
  /// away): says so instead of looking as if it still shared. When the OS still
  /// allows it, listens again.
  Future<void> _lost() async {
    if (_fixes == null) return;
    unawaited(_fixes?.cancel());
    _fixes = null;
    _walk?.pause();
    final status = await _location.permissionStatus();
    if (_closed) return;
    if (status == LocationPermissionStatus.granted) {
      _relisten?.cancel();
      _relisten = Timer(kMeetRetryEvery, _listen);
      return;
    }
    _closeWalk();
    _set(sharing: false, permission: status);
    _unshare();
  }

  void _set({
    MeetPerson? me,
    bool? sharing,
    SpotFloor? floor,
    LocationPermissionStatus? permission,
    bool? coarse,
    bool? removing,
  }) => state = MeetUi(
    me: me ?? state.me,
    sharing: sharing ?? state.sharing,
    floor: floor ?? state.floor,
    permission: permission ?? state.permission,
    coarse: coarse ?? state.coarse,
    removing: removing ?? state.removing,
  );

  void _onFix(LocationFix fix) {
    if (_closed || fix.accuracyM > kMeetUsableM) return;
    _walk?.add(fix);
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
    _removal++;
    _retry?.cancel();
    if (state.removing) _set(removing: false);
    final shown = me.drawnAs(ref.read(meetAvatarProvider));
    _write(() async {
      try {
        await _repo.shareMeetPoint(requestId, shown);
      } on Object catch (e) {
        // Offline or refused: the next fix tries again, and the server drops
        // a point nobody refreshes.
        debugPrint('instant meet point failed: ${instantErrorCodeOf(e)}');
      }
    });
  }

  void _write(Future<void> Function() call) =>
      _writes = _writes.then((_) => call());

  /// Reads no more positions and deletes the shared one.
  void _halt() {
    _relisten?.cancel();
    unawaited(_fixes?.cancel());
    _fixes = null;
    _walk?.pause();
    _unshare();
  }

  void _unshare() {
    _sentAt = null;
    if (!_onServer) return;
    _retry?.cancel();
    if (!_closed) _set(removing: true);
    _remove(++_removal, kMeetExpires.inSeconds ~/ kMeetRetryEvery.inSeconds);
  }

  /// Deletes the point, trying [again] more times; goes on after the screen
  /// closed.
  void _remove(int removal, int again) => _write(() async {
    if (removal != _removal) return;
    try {
      await _repo.stopMeetPoint(requestId);
    } on Object catch (e) {
      final code = instantErrorCodeOf(e);
      debugPrint('instant meet stop failed: $code');
      if (removal != _removal) return;
      // `not_found`: no longer the caller's request, so nothing to delete.
      if (code != 'not_found' && again > 0) {
        _retry = Timer(kMeetRetryEvery, () => _remove(removal, again - 1));
        return;
      }
    }
    if (removal != _removal) return;
    _onServer = false;
    if (!_closed) _set(removing: false);
  });

  /// "Chia sẻ vị trí của tôi": asks the OS when needed, then starts sending.
  Future<void> share() async {
    if (_asking) return;
    _asking = true;
    try {
      await _share();
    } finally {
      _asking = false;
    }
  }

  Future<void> _share() async {
    var status = await _location.permissionStatus();
    if (status == LocationPermissionStatus.notAsked ||
        status == LocationPermissionStatus.denied) {
      try {
        status = await _location.request();
      } on Object catch (e) {
        debugPrint('instant meet location failed: ${e.runtimeType}');
      }
    }
    if (_closed) return;
    _set(permission: status, coarse: false);
    if (status != LocationPermissionStatus.granted) return;
    // A position known to a kilometre finds nobody, so nothing is sent before
    // the answer.
    final precise = await _location.ensurePreciseAccuracy();
    if (_closed) return;
    _set(sharing: precise, coarse: !precise);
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
    if (foreground == _foreground) {
      // Location can be switched back on without leaving the app.
      if (foreground && !state.sharing) unawaited(_open());
      return;
    }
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
