import 'dart:async';

import 'package:flutter/foundation.dart';

/// Durations a package can have (spec S08.01: 1, 2, 3, 4, 6 or 8 hours).
const kPackageDurationsMinutes = [60, 120, 180, 240, 360, 480];

/// What the photographer types for a package. Money is whole VND.
@immutable
class ServicePackageInput {
  const ServicePackageInput({
    required this.name,
    required this.priceVnd,
    required this.durationMinutes,
    this.editedCount,
    this.deliveryDays,
    this.order,
  });

  final String name;

  /// The one price of the package ("Giá ngày thường"). Prices that differ by
  /// day are price series (`price_rules`), not part of the package.
  final int priceVnd;
  final int durationMinutes;
  final int? editedCount;
  final int? deliveryDays;

  /// Position in the owner's list, 0-999; null until first reordered.
  final int? order;

  @override
  bool operator ==(Object other) =>
      other is ServicePackageInput &&
      other.name == name &&
      other.priceVnd == priceVnd &&
      other.durationMinutes == durationMinutes &&
      other.editedCount == editedCount &&
      other.deliveryDays == deliveryDays &&
      other.order == order;

  @override
  int get hashCode => Object.hash(
    name,
    priceVnd,
    durationMinutes,
    editedCount,
    deliveryDays,
    order,
  );
}

/// One of the photographer's own packages (`Service` in the data model),
/// as the owner edits it. Customers read the same documents through plan
/// 3b1's `ServiceSummary`.
@immutable
class ServicePackage {
  const ServicePackage({
    required this.id,
    required this.name,
    required this.priceVnd,
    required this.durationMinutes,
    this.editedCount,
    this.deliveryDays,
    this.order,
    this.active = true,
  });

  final String id;
  final String name;

  /// The price of an ordinary day; series change it for other days.
  final int priceVnd;
  final int durationMinutes;
  final int? editedCount;
  final int? deliveryDays;
  final int? order;

  /// Hidden packages stay on the server so posts and bookings keep a valid
  /// `serviceId`; customers never see them.
  final bool active;

  ServicePackageInput get input => ServicePackageInput(
    name: name,
    priceVnd: priceVnd,
    durationMinutes: durationMinutes,
    editedCount: editedCount,
    deliveryDays: deliveryDays,
    order: order,
  );

  ServicePackage copyWith({bool? active, int? order}) => ServicePackage(
    id: id,
    name: name,
    priceVnd: priceVnd,
    durationMinutes: durationMinutes,
    editedCount: editedCount,
    deliveryDays: deliveryDays,
    order: order ?? this.order,
    active: active ?? this.active,
  );

  static ServicePackage from(
    String id,
    ServicePackageInput i, {
    bool active = true,
  }) => ServicePackage(
    id: id,
    name: i.name,
    priceVnd: i.priceVnd,
    durationMinutes: i.durationMinutes,
    editedCount: i.editedCount,
    deliveryDays: i.deliveryDays,
    order: i.order,
    active: active,
  );

  @override
  bool operator ==(Object other) =>
      other is ServicePackage &&
      other.id == id &&
      other.active == active &&
      other.input == input;

  @override
  int get hashCode => Object.hash(id, active, input);
}

/// The body of `createService` / `updateService` for [p]. The API takes
/// `order` as a plain field and leaves a missing field as it is.
Map<String, Object?> packageToJson(ServicePackageInput p) => {
  'name': p.name,
  'priceVnd': p.priceVnd,
  'durationMinutes': p.durationMinutes,
  'editedCount': ?p.editedCount,
  'deliveryDays': ?p.deliveryDays,
  'order': ?p.order,
};

/// A `ServicePackage` of the API (hidden ones included); null when it is not
/// a usable package (no name, or a price that is not a positive integer).
ServicePackage? packageFromJson(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final name = json['name'];
  final price = json['priceVnd'];
  final duration = json['durationMinutes'];
  if (id is! String || name is! String || price is! int || price <= 0) {
    return null;
  }
  final edited = json['editedCount'];
  final days = json['deliveryDays'];
  final order = json['position'];
  return ServicePackage(
    id: id,
    name: name,
    priceVnd: price,
    durationMinutes: duration is int ? duration : 60,
    editedCount: edited is int ? edited : null,
    deliveryDays: days is int ? days : null,
    order: order is int ? order : null,
    active: json['active'] != false,
  );
}

/// Packages in the owner's order: by `order`, those without one last, then
/// as given (creation order).
List<ServicePackage> sortedPackages(Iterable<ServicePackage> packages) {
  final indexed = packages.toList().asMap().entries.toList()
    ..sort((a, b) {
      final x = a.value.order ?? 1 << 30;
      final y = b.value.order ?? 1 << 30;
      return x != y ? x.compareTo(y) : a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}

abstract class ServicePackageRepository {
  /// The photographer's packages, active and hidden, by `order` then oldest
  /// first; live.
  Stream<List<ServicePackage>> watchMine(String uid);

  Future<ServicePackage> add(String uid, ServicePackageInput input);
  Future<void> update(String uid, String id, ServicePackageInput input);

  /// Sets `active: false`; packages are never deleted from the client.
  Future<void> hide(String uid, String id);

  /// Shows or hides a package; [hide] is `setActive(uid, id, false)`.
  Future<void> setActive(String uid, String id, bool active);

  /// Sets `order` 0..n-1 on [idsInOrder], in one batch.
  Future<void> reorder(String uid, List<String> idsInOrder);
}

class FakeServicePackageRepository implements ServicePackageRepository {
  FakeServicePackageRepository({this.failWrites = false});

  bool failWrites;
  int watchers = 0;
  int writes = 0;
  int _seq = 0;
  final _packages = <String, List<ServicePackage>>{};
  final _changes = StreamController<String>.broadcast();

  void seed(String uid, ServicePackage p) {
    (_packages[uid] ??= []).add(p);
    _changes.add(uid);
  }

  List<ServicePackage> stored(String uid) =>
      List.unmodifiable(sortedPackages(_packages[uid] ?? const []));

  @override
  Stream<List<ServicePackage>> watchMine(String uid) {
    late final StreamController<List<ServicePackage>> out;
    StreamSubscription<String>? inner;
    out = StreamController<List<ServicePackage>>(
      onListen: () {
        watchers++;
        out.add(stored(uid));
        inner = _changes.stream
            .where((u) => u == uid)
            .listen((_) => out.add(stored(uid)));
      },
      onCancel: () async {
        watchers--;
        await inner?.cancel();
      },
    );
    return out.stream;
  }

  void _check() {
    if (failWrites) {
      throw StateError('unavailable');
    }
    writes++;
  }

  void _replace(
    String uid,
    String id,
    ServicePackage Function(ServicePackage) change,
  ) {
    final list = _packages[uid] ?? [];
    final i = list.indexWhere((p) => p.id == id);
    if (i < 0) {
      throw StateError('no package $id');
    }
    list[i] = change(list[i]);
    _changes.add(uid);
  }

  @override
  Future<ServicePackage> add(String uid, ServicePackageInput input) async {
    _check();
    final p = ServicePackage.from('pkg-${++_seq}', input);
    seed(uid, p);
    return p;
  }

  @override
  Future<void> update(String uid, String id, ServicePackageInput input) async {
    _check();
    _replace(
      uid,
      id,
      (old) => ServicePackage.from(
        id,
        input.order == null
            ? ServicePackageInput(
                name: input.name,
                priceVnd: input.priceVnd,
                durationMinutes: input.durationMinutes,
                editedCount: input.editedCount,
                deliveryDays: input.deliveryDays,
                order: old.order,
              )
            : input,
        active: old.active,
      ),
    );
  }

  @override
  Future<void> hide(String uid, String id) async {
    _check();
    _replace(uid, id, (old) => old.copyWith(active: false));
  }

  @override
  Future<void> setActive(String uid, String id, bool active) async {
    _check();
    _replace(uid, id, (old) => old.copyWith(active: active));
  }

  @override
  Future<void> reorder(String uid, List<String> idsInOrder) async {
    _check();
    final list = _packages[uid] ?? [];
    for (final id in idsInOrder) {
      if (!list.any((p) => p.id == id)) {
        throw StateError('no package $id');
      }
    }
    for (var i = 0; i < idsInOrder.length; i++) {
      final at = list.indexWhere((p) => p.id == idsInOrder[i]);
      list[at] = list[at].copyWith(order: i);
    }
    _changes.add(uid);
  }
}
