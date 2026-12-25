import 'dart:async';

import 'package:photobooking/data/violations/violation.dart';

abstract class ViolationsRepository {
  /// The caller's violations and penalties; emits again when
  /// `user:<uid>:violations` changes (a new violation, a staff decision).
  Stream<MyViolations> watch();

  /// Appeals [id] with an optional [note] (at most 300 characters). Throws
  /// [AppealException] when refused.
  Future<ContactViolation> appeal(String id, {String? note});
}

class FakeViolationsRepository implements ViolationsRepository {
  FakeViolationsRepository([MyViolations initial = const MyViolations()])
    : _value = initial;

  MyViolations _value;
  final _controller = StreamController<MyViolations>.broadcast();

  /// `(id, note)` of every appeal sent.
  final List<(String, String?)> appeals = [];
  AppealFailure? appealFailure;

  set value(MyViolations v) {
    _value = v;
    _controller.add(v);
  }

  @override
  Stream<MyViolations> watch() async* {
    yield _value;
    yield* _controller.stream;
  }

  @override
  Future<ContactViolation> appeal(String id, {String? note}) async {
    appeals.add((id, note));
    final failure = appealFailure;
    if (failure != null) throw AppealException(failure);
    final old = _value.items.firstWhere((v) => v.id == id);
    final updated = ContactViolation(
      id: old.id,
      createdAt: old.createdAt,
      source: old.source,
      kind: old.kind,
      evidence: old.evidence,
      level: old.level,
      status: old.status,
      appealStatus: AppealStatus.pending,
      appealDeadline: old.appealDeadline,
    );
    value = MyViolations(
      items: [for (final v in _value.items) v.id == id ? updated : v],
      penalties: _value.penalties,
    );
    return updated;
  }
}
