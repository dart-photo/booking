// test/data/offline_queue/queue_runner_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/offline_queue/queue_runner.dart';

import 'fake_entry.dart';

class _Runner extends QueueRunner<FakeEntry> {
  _Runner({
    required super.store,
    required super.now,
    super.resumes,
    super.tick = const Duration(hours: 1),
  }) : _store = store,
       super(label: 'test queue');

  final FolderQueueStore<FakeEntry> _store;
  final processed = <String>[];
  final outcomes = <String, QueueOutcome>{};

  /// Counts the passes, also those with nothing to send.
  int passes = 0;
  Completer<void>? gate;

  @override
  Future<SyncRun> runOnce(String uid) {
    passes++;
    return super.runOnce(uid);
  }

  @override
  Future<QueueOutcome> process(String uid, FakeEntry item) async {
    processed.add(item.clientId);
    await gate?.future;
    final outcome = outcomes[item.clientId] ?? QueueOutcome.sent;
    if (outcome == QueueOutcome.sent) await _store.remove(item.clientId);
    return outcome;
  }
}

void main() {
  late Directory root;
  late FolderQueueStore<FakeEntry> store;
  late DateTime t;

  setUp(() {
    root = Directory.systemTemp.createTempSync('queue_runner_');
    store = FolderQueueStore(
      root,
      folder: 'things',
      fromJson: FakeEntry.fromJson,
    );
    t = t0;
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  _Runner runner({Stream<void>? resumes, Duration? tick}) {
    final r = _Runner(
      store: store,
      now: () => t,
      resumes: resumes ?? const Stream.empty(),
      tick: tick ?? const Duration(hours: 1),
    );
    addTearDown(r.stop);
    return r;
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue, reason: 'timed out');
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 80));

  test('one pass sends the due items of that owner, oldest first', () async {
    await store.put(FakeEntry.at('b', minute: 1));
    await store.put(FakeEntry.at('a'));
    await store.put(FakeEntry.at('x', uid: 'u-other'));
    await store.put(FakeEntry.at('off', isQueued: false));
    final r = runner();
    final run = await r.runOnce('u-me') as SyncDone;
    expect(r.processed, ['a', 'b']);
    expect(run.sent, 2);
    expect(run.pending, 0);
  });

  test('an item in network backoff holds the items behind it', () async {
    final later = t.add(const Duration(seconds: 10));
    await store.put(FakeEntry.at('a', attempts: 1, nextAttemptAt: later));
    await store.put(FakeEntry.at('b', minute: 1));
    final r = runner();
    final run = await r.runOnce('u-me') as SyncDone;
    expect(r.processed, isEmpty);
    expect(run.pending, 2);

    t = later;
    await r.runOnce('u-me');
    expect(r.processed, ['a', 'b']);
  });

  test('an item waiting without a failure lets the others go', () async {
    final later = t.add(const Duration(seconds: 10));
    await store.put(FakeEntry.at('a', nextAttemptAt: later));
    await store.put(FakeEntry.at('b', minute: 1));
    final r = runner();
    await r.runOnce('u-me');
    expect(r.processed, ['b']);
  });

  test('next goes on with the pass, stop ends it', () async {
    for (final (i, id) in ['a', 'b', 'c'].indexed) {
      await store.put(FakeEntry.at(id, minute: i));
    }
    final r = runner()
      ..outcomes['a'] = QueueOutcome.next
      ..outcomes['b'] = QueueOutcome.stop;
    final run = await r.runOnce('u-me') as SyncDone;
    expect(r.processed, ['a', 'b']);
    expect(run.sent, 0);
    expect(run.pending, 3);
  });

  test('a second run at the same time is SyncBusy', () async {
    await store.put(FakeEntry.at('a'));
    final r = runner();
    final runs = await Future.wait([r.runOnce('u-me'), r.runOnce('u-me')]);
    expect(runs[0], isA<SyncDone>());
    expect(runs[1], isA<SyncBusy>());
    expect(r.processed, ['a']);
  });

  test('two pokes during a run add only one more pass', () async {
    await store.put(FakeEntry.at('a'));
    final r = runner()..gate = Completer<void>();
    r.start('u-me');
    await until(() => r.processed.isNotEmpty);
    r
      ..poke()
      ..poke();
    r.gate!.complete();
    await until(() => r.passes >= 2);
    await settle();
    expect(r.passes, 2);
    expect(r.processed, ['a']);
  });

  test('runs on start, poke and app resume; stop ends all three', () async {
    final resumes = StreamController<void>.broadcast();
    addTearDown(resumes.close);
    final r = runner(resumes: resumes.stream)..poke();
    expect(r.passes, 0, reason: 'not started');
    r.start('u-me');
    expect(r.passes, 1);
    await settle();
    r.poke();
    expect(r.passes, 2);
    await settle();
    resumes.add(null);
    await until(() => r.passes == 3);
    await settle();

    r
      ..stop()
      ..poke();
    resumes.add(null);
    await settle();
    expect(r.passes, 3);
  });

  test('stop during a run drops the pass a poke asked for', () async {
    await store.put(FakeEntry.at('a'));
    final r = runner()..gate = Completer<void>();
    r.start('u-me');
    await until(() => r.processed.isNotEmpty);
    r
      ..poke()
      ..stop();
    r.gate!.complete();
    await settle();
    expect(r.passes, 1);
  });

  test('the tick runs only while an item is due', () async {
    final later = t.add(const Duration(minutes: 1));
    await store.put(FakeEntry.at('a', attempts: 1, nextAttemptAt: later));
    final r = runner(tick: const Duration(milliseconds: 10))..start('u-me');
    await settle();
    expect(r.passes, 1, reason: 'only the run of start');
    t = later;
    await until(() => r.processed.isNotEmpty);
    expect(r.processed, ['a']);
  });
}
