// lib/data/http/refetch_stream.dart
import 'dart:async';

/// A stream of [fetch] that emits when listened to and again after every event
/// of [changes] (a repository's own writes). For data the API has no realtime
/// topic for: the owner changes it from this app, so the app knows when to
/// read it again. A failed fetch is an error event; the stream stays open.
Stream<T> refetchOn<T>(Future<T> Function() fetch, Stream<void> changes) {
  late final StreamController<T> out;
  StreamSubscription<void>? sub;
  var seq = 0;
  Future<void> run() async {
    final mine = ++seq;
    try {
      final value = await fetch();
      if (mine == seq && !out.isClosed) out.add(value);
    } catch (e, st) {
      if (mine == seq && !out.isClosed) out.addError(e, st);
    }
  }

  out = StreamController<T>(
    onListen: () {
      sub = changes.listen((_) => run());
      run();
    },
    onCancel: () async {
      await sub?.cancel();
    },
  );
  return out.stream;
}
