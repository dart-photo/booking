import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/spot_walks/track/walk_path.dart';
import 'fake_map_engine.dart';
import 'fake_spot_repository.dart';
import 'fake_spot_walks_repository.dart';
import 'fake_viewpoints_repository.dart';

/// A [WalkQueueStore] in memory: the disk does not move in a widget test.
class MemoryWalkStore extends WalkQueueStore {
  MemoryWalkStore() : super(Directory('/no-such-folder'));

  final items = <String, WalkItem>{};
  final tracks = <String, WalkTrack>{};
  final _removed = StreamController<void>.broadcast(sync: true);

  bool _editable(String id) => items[id]?.state.isEditable ?? false;

  @override
  Future<WalkItem?> read(String clientId) async => items[clientId];

  @override
  Future<WalkTrack?> track(String clientId) async => tracks[clientId];

  @override
  Future<List<WalkItem>> listAll() async => [...items.values];

  @override
  Future<List<WalkItem>> list(String uid) async => [
    for (final i in items.values)
      if (i.ownerUid == uid) i,
  ];

  /// The items now and after each [remove].
  @override
  Stream<List<WalkItem>> watch(String uid) => Stream.multi((out) {
    void emit() => out.add([
      for (final i in items.values)
        if (i.ownerUid == uid) i,
    ]);
    emit();
    final sub = _removed.stream.listen((_) => emit());
    out.onCancel = sub.cancel;
  });

  @override
  Future<bool> saveDraft(WalkItem item) async {
    if (!_editable(item.clientId)) return false;
    items[item.clientId] = item;
    return true;
  }

  @override
  Future<QueuedPhoto?> setCover(
    String clientId,
    File jpeg, {
    required DateTime now,
  }) async {
    if (!_editable(clientId)) return null;
    final n = (items[clientId]!.photo?.n ?? -1) + 1;
    return QueuedPhoto(
      n: n,
      fileName: 'cover-$n.jpg',
      sizeBytes: 3,
      capturedAt: now,
    );
  }

  @override
  Future<bool> enqueue(WalkItem item, {required DateTime now}) async {
    if (!_editable(item.clientId)) return false;
    items[item.clientId] = item.copyWith(state: WalkItemState.queued);
    return true;
  }

  @override
  Future<void> remove(String clientId) async {
    items.remove(clientId);
    _removed.add(null);
  }
}

class _Areas implements AreaRepository {
  const _Areas(this.areas);
  final List<AreaOption> areas;

  @override
  Future<List<AreaOption>> list() async => areas;
}

const walkUid = 'a';

/// The one near [origin], then one far away.
const nearArea = AreaOption(id: 'near', name: 'Quận 1', lat: 10.78, lng: 106.7);
const farArea = AreaOption(id: 'far', name: 'Đà Lạt', lat: 11.94, lng: 108.44);

/// A walk of about 600 m in a straight line, a point every 5 s.
WalkTrack straightWalk([double lengthM = 600]) =>
    (PathBuilder(origin)..walk(metres(lengthM, 0))).build();

/// What S29.15 and the invitation need, signed in as [walkUid].
class WalkWorld {
  WalkWorld({WalkQueueStore? store}) : store = store ?? MemoryWalkStore();

  static Future<WalkWorld> create({WalkQueueStore? store}) async {
    SharedPreferences.setMockInitialValues({});
    final w = WalkWorld(store: store)
      ..prefs = await SharedPreferences.getInstance();
    w.contacts.seed(walkUid, const UserContact(phone: '+84903123456'));
    return w;
  }

  final WalkQueueStore store;
  late SharedPreferences prefs;
  final walks = FakeSpotWalksRepository();
  final files = FakeStaffViewpointsRepository();
  final spots = FakeSpotRepository();
  final contacts = FakeUserContactRepository();
  final picker = FakeImagePicker();
  final compressor = FakeImageCompressor();
  final map = FakeMapEngine();
  final auth = FakeAuthRepository(initialUser: const AuthUser(uid: walkUid));
  List<AreaOption> areas = const [farArea, nearArea];
  DateTime now = walkStart;
  bool enabled = true;

  MemoryWalkStore get memory => store as MemoryWalkStore;

  WalkItem item({
    String id = 'w1',
    bool fill = false,
    WalkItemState state = WalkItemState.candidate,
    WalkSource source = WalkSource.spotMap,
    String? name,
    QueuedPhoto? photo,
    QueueError? lastError,
    double lengthM = 640,
    String uid = walkUid,
  }) => WalkItem(
    clientId: id,
    ownerUid: uid,
    createdAt: now,
    nextAttemptAt: now,
    kind: fill ? SpotWalkKind.fillGap : SpotWalkKind.newSpot,
    targetSpotId: fill ? 's1' : null,
    targetSpotName: fill ? 'Đồi chè Cầu Đất' : null,
    state: state,
    lengthM: lengthM,
    name: name,
    photo: photo,
    lastError: lastError,
    source: source,
  );

  /// Keeps [item] in the memory store with its track.
  WalkItem keep(WalkItem item, {WalkTrack? track}) {
    memory.items[item.clientId] = item;
    memory.tracks[item.clientId] = track ?? straightWalk();
    return item;
  }

  Spot spot({
    bool hasBorder = false,
    bool hasPath = false,
    bool cover = true,
  }) => Spot(
    id: 's1',
    name: 'Đồi chè Cầu Đất',
    city: 'Đà Lạt',
    areaCode: 'far',
    lat: origin.lat,
    lng: origin.lng,
    radiusM: 500,
    cover: cover ? const SpotCover(url: 'u', cardUrl: 'c') : null,
    description: '',
    tips: const [],
    seasonMonths: const [],
    pinned: false,
    hidden: false,
    archived: false,
    walkNeeded: !hasBorder || !hasPath,
    hasBorder: hasBorder,
    hasPath: hasPath,
    stats: const SpotStats(
      posts14d: 0,
      events: 0,
      bookings14d: 0,
      openSchedules: 0,
      providersWeek: 0,
      providersWeekend: 0,
    ),
  );

  List<Override> get overrides => [
    walkStoreProvider.overrideWithValue(store),
    sharedPreferencesProvider.overrideWithValue(prefs),
    clockProvider.overrideWithValue(() => now),
    authRepositoryProvider.overrideWithValue(auth),
    spotWalksEnabledProvider.overrideWithValue(enabled),
    spotWalksRepositoryProvider.overrideWithValue(walks),
    queueFileApiProvider.overrideWithValue(files),
    spotRepositoryProvider.overrideWithValue(spots),
    userContactRepositoryProvider.overrideWithValue(contacts),
    imagePickerProvider.overrideWithValue(picker),
    imageCompressorProvider.overrideWithValue(compressor),
    mapEngineProvider.overrideWithValue(map),
    areaRepositoryProvider.overrideWithValue(_Areas(areas)),
    locationRepositoryProvider.overrideWithValue(FakeLocationRepository()),
  ];
}
