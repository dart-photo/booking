// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookingServiceSnapshot {

 String get name;/// The price of the booking day.
 int get price; int get durationMinutes;/// `rule` when a price rule set [price]; old bookings are `base`.
@JsonKey(unknownEnumValue: PriceKind.base) PriceKind get priceKind;/// The name of the rule that set [price], when it has one.
 String? get ruleName;
/// Create a copy of BookingServiceSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingServiceSnapshotCopyWith<BookingServiceSnapshot> get copyWith => _$BookingServiceSnapshotCopyWithImpl<BookingServiceSnapshot>(this as BookingServiceSnapshot, _$identity);

  /// Serializes this BookingServiceSnapshot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingServiceSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingServiceSnapshot&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.durationMinutes, _this.durationMinutes) || other.durationMinutes == _this.durationMinutes)&&(identical(other.priceKind, _this.priceKind) || other.priceKind == _this.priceKind)&&(identical(other.ruleName, _this.ruleName) || other.ruleName == _this.ruleName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingServiceSnapshot;
  return Object.hash(runtimeType,_this.name,_this.price,_this.durationMinutes,_this.priceKind,_this.ruleName);
}

@override
String toString() {
  final _this = this as BookingServiceSnapshot;
  return 'BookingServiceSnapshot(name: ${_this.name}, price: ${_this.price}, durationMinutes: ${_this.durationMinutes}, priceKind: ${_this.priceKind}, ruleName: ${_this.ruleName})';
}


}

/// @nodoc
abstract mixin class $BookingServiceSnapshotCopyWith<$Res>  {
  factory $BookingServiceSnapshotCopyWith(BookingServiceSnapshot value, $Res Function(BookingServiceSnapshot) _then) = _$BookingServiceSnapshotCopyWithImpl;
@useResult
$Res call({
 String name, int price, int durationMinutes,@JsonKey(unknownEnumValue: PriceKind.base) PriceKind priceKind, String? ruleName
});




}
/// @nodoc
class _$BookingServiceSnapshotCopyWithImpl<$Res>
    implements $BookingServiceSnapshotCopyWith<$Res> {
  _$BookingServiceSnapshotCopyWithImpl(this._self, this._then);

  final BookingServiceSnapshot _self;
  final $Res Function(BookingServiceSnapshot) _then;

/// Create a copy of BookingServiceSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? price = null,Object? durationMinutes = null,Object? priceKind = null,Object? ruleName = freezed,}) {
  return _then(BookingServiceSnapshot(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,priceKind: null == priceKind ? _self.priceKind : priceKind // ignore: cast_nullable_to_non_nullable
as PriceKind,ruleName: freezed == ruleName ? _self.ruleName : ruleName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingServiceSnapshot].
extension BookingServiceSnapshotPatterns on BookingServiceSnapshot {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingServiceSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingServiceSnapshot() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingServiceSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _BookingServiceSnapshot():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingServiceSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _BookingServiceSnapshot() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int price,  int durationMinutes, @JsonKey(unknownEnumValue: PriceKind.base)  PriceKind priceKind,  String? ruleName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingServiceSnapshot() when $default != null:
return $default(_that.name,_that.price,_that.durationMinutes,_that.priceKind,_that.ruleName);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int price,  int durationMinutes, @JsonKey(unknownEnumValue: PriceKind.base)  PriceKind priceKind,  String? ruleName)  $default,) {final _that = this;
switch (_that) {
case _BookingServiceSnapshot():
return $default(_that.name,_that.price,_that.durationMinutes,_that.priceKind,_that.ruleName);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int price,  int durationMinutes, @JsonKey(unknownEnumValue: PriceKind.base)  PriceKind priceKind,  String? ruleName)?  $default,) {final _that = this;
switch (_that) {
case _BookingServiceSnapshot() when $default != null:
return $default(_that.name,_that.price,_that.durationMinutes,_that.priceKind,_that.ruleName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingServiceSnapshot implements BookingServiceSnapshot {
  const _BookingServiceSnapshot({required this.name, required this.price, required this.durationMinutes, @JsonKey(unknownEnumValue: PriceKind.base) this.priceKind = PriceKind.base, this.ruleName});
  factory _BookingServiceSnapshot.fromJson(Map<String, dynamic> json) => _$BookingServiceSnapshotFromJson(json);

@override final  String name;
/// The price of the booking day.
@override final  int price;
@override final  int durationMinutes;
/// `rule` when a price rule set [price]; old bookings are `base`.
@override@JsonKey(unknownEnumValue: PriceKind.base) final  PriceKind priceKind;
/// The name of the rule that set [price], when it has one.
@override final  String? ruleName;

/// Create a copy of BookingServiceSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingServiceSnapshotCopyWith<_BookingServiceSnapshot> get copyWith => __$BookingServiceSnapshotCopyWithImpl<_BookingServiceSnapshot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingServiceSnapshotToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingServiceSnapshot&&(identical(other.name, name) || other.name == name)&&(identical(other.price, price) || other.price == price)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.priceKind, priceKind) || other.priceKind == priceKind)&&(identical(other.ruleName, ruleName) || other.ruleName == ruleName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,price,durationMinutes,priceKind,ruleName);
}

@override
String toString() {
    return 'BookingServiceSnapshot(name: $name, price: $price, durationMinutes: $durationMinutes, priceKind: $priceKind, ruleName: $ruleName)';
}


}

/// @nodoc
abstract mixin class _$BookingServiceSnapshotCopyWith<$Res> implements $BookingServiceSnapshotCopyWith<$Res> {
  factory _$BookingServiceSnapshotCopyWith(_BookingServiceSnapshot value, $Res Function(_BookingServiceSnapshot) _then) = __$BookingServiceSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String name, int price, int durationMinutes,@JsonKey(unknownEnumValue: PriceKind.base) PriceKind priceKind, String? ruleName
});




}
/// @nodoc
class __$BookingServiceSnapshotCopyWithImpl<$Res>
    implements _$BookingServiceSnapshotCopyWith<$Res> {
  __$BookingServiceSnapshotCopyWithImpl(this._self, this._then);

  final _BookingServiceSnapshot _self;
  final $Res Function(_BookingServiceSnapshot) _then;

/// Create a copy of BookingServiceSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? price = null,Object? durationMinutes = null,Object? priceKind = null,Object? ruleName = freezed,}) {
  return _then(_BookingServiceSnapshot(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,durationMinutes: null == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int,priceKind: null == priceKind ? _self.priceKind : priceKind // ignore: cast_nullable_to_non_nullable
as PriceKind,ruleName: freezed == ruleName ? _self.ruleName : ruleName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$BookingPlace {

 String get name; double? get lat; double? get lng;
/// Create a copy of BookingPlace
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingPlaceCopyWith<BookingPlace> get copyWith => _$BookingPlaceCopyWithImpl<BookingPlace>(this as BookingPlace, _$identity);

  /// Serializes this BookingPlace to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingPlace;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingPlace&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.lat, _this.lat) || other.lat == _this.lat)&&(identical(other.lng, _this.lng) || other.lng == _this.lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingPlace;
  return Object.hash(runtimeType,_this.name,_this.lat,_this.lng);
}

@override
String toString() {
  final _this = this as BookingPlace;
  return 'BookingPlace(name: ${_this.name}, lat: ${_this.lat}, lng: ${_this.lng})';
}


}

/// @nodoc
abstract mixin class $BookingPlaceCopyWith<$Res>  {
  factory $BookingPlaceCopyWith(BookingPlace value, $Res Function(BookingPlace) _then) = _$BookingPlaceCopyWithImpl;
@useResult
$Res call({
 String name, double? lat, double? lng
});




}
/// @nodoc
class _$BookingPlaceCopyWithImpl<$Res>
    implements $BookingPlaceCopyWith<$Res> {
  _$BookingPlaceCopyWithImpl(this._self, this._then);

  final BookingPlace _self;
  final $Res Function(BookingPlace) _then;

/// Create a copy of BookingPlace
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(BookingPlace(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingPlace].
extension BookingPlacePatterns on BookingPlace {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingPlace value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingPlace() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingPlace value)  $default,){
final _that = this;
switch (_that) {
case _BookingPlace():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingPlace value)?  $default,){
final _that = this;
switch (_that) {
case _BookingPlace() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  double? lat,  double? lng)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingPlace() when $default != null:
return $default(_that.name,_that.lat,_that.lng);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  double? lat,  double? lng)  $default,) {final _that = this;
switch (_that) {
case _BookingPlace():
return $default(_that.name,_that.lat,_that.lng);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  double? lat,  double? lng)?  $default,) {final _that = this;
switch (_that) {
case _BookingPlace() when $default != null:
return $default(_that.name,_that.lat,_that.lng);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingPlace implements BookingPlace {
  const _BookingPlace({required this.name, this.lat, this.lng});
  factory _BookingPlace.fromJson(Map<String, dynamic> json) => _$BookingPlaceFromJson(json);

@override final  String name;
@override final  double? lat;
@override final  double? lng;

/// Create a copy of BookingPlace
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingPlaceCopyWith<_BookingPlace> get copyWith => __$BookingPlaceCopyWithImpl<_BookingPlace>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingPlaceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingPlace&&(identical(other.name, name) || other.name == name)&&(identical(other.lat, lat) || other.lat == lat)&&(identical(other.lng, lng) || other.lng == lng));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,lat,lng);
}

@override
String toString() {
    return 'BookingPlace(name: $name, lat: $lat, lng: $lng)';
}


}

/// @nodoc
abstract mixin class _$BookingPlaceCopyWith<$Res> implements $BookingPlaceCopyWith<$Res> {
  factory _$BookingPlaceCopyWith(_BookingPlace value, $Res Function(_BookingPlace) _then) = __$BookingPlaceCopyWithImpl;
@override @useResult
$Res call({
 String name, double? lat, double? lng
});




}
/// @nodoc
class __$BookingPlaceCopyWithImpl<$Res>
    implements _$BookingPlaceCopyWith<$Res> {
  __$BookingPlaceCopyWithImpl(this._self, this._then);

  final _BookingPlace _self;
  final $Res Function(_BookingPlace) _then;

/// Create a copy of BookingPlace
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? lat = freezed,Object? lng = freezed,}) {
  return _then(_BookingPlace(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,lat: freezed == lat ? _self.lat : lat // ignore: cast_nullable_to_non_nullable
as double?,lng: freezed == lng ? _self.lng : lng // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$BookingAddonLine {

 String get addonId; AddonKind get kind; String get name; AddonUnit get unit; int get unitPrice; int get qty; int get amount; String? get partnerId; String? get partnerName;
/// Create a copy of BookingAddonLine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingAddonLineCopyWith<BookingAddonLine> get copyWith => _$BookingAddonLineCopyWithImpl<BookingAddonLine>(this as BookingAddonLine, _$identity);

  /// Serializes this BookingAddonLine to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingAddonLine;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingAddonLine&&(identical(other.addonId, _this.addonId) || other.addonId == _this.addonId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.unit, _this.unit) || other.unit == _this.unit)&&(identical(other.unitPrice, _this.unitPrice) || other.unitPrice == _this.unitPrice)&&(identical(other.qty, _this.qty) || other.qty == _this.qty)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.partnerName, _this.partnerName) || other.partnerName == _this.partnerName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingAddonLine;
  return Object.hash(runtimeType,_this.addonId,_this.kind,_this.name,_this.unit,_this.unitPrice,_this.qty,_this.amount,_this.partnerId,_this.partnerName);
}

@override
String toString() {
  final _this = this as BookingAddonLine;
  return 'BookingAddonLine(addonId: ${_this.addonId}, kind: ${_this.kind}, name: ${_this.name}, unit: ${_this.unit}, unitPrice: ${_this.unitPrice}, qty: ${_this.qty}, amount: ${_this.amount}, partnerId: ${_this.partnerId}, partnerName: ${_this.partnerName})';
}


}

/// @nodoc
abstract mixin class $BookingAddonLineCopyWith<$Res>  {
  factory $BookingAddonLineCopyWith(BookingAddonLine value, $Res Function(BookingAddonLine) _then) = _$BookingAddonLineCopyWithImpl;
@useResult
$Res call({
 String addonId, AddonKind kind, String name, AddonUnit unit, int unitPrice, int qty, int amount, String? partnerId, String? partnerName
});




}
/// @nodoc
class _$BookingAddonLineCopyWithImpl<$Res>
    implements $BookingAddonLineCopyWith<$Res> {
  _$BookingAddonLineCopyWithImpl(this._self, this._then);

  final BookingAddonLine _self;
  final $Res Function(BookingAddonLine) _then;

/// Create a copy of BookingAddonLine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? addonId = null,Object? kind = null,Object? name = null,Object? unit = null,Object? unitPrice = null,Object? qty = null,Object? amount = null,Object? partnerId = freezed,Object? partnerName = freezed,}) {
  return _then(BookingAddonLine(
addonId: null == addonId ? _self.addonId : addonId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AddonKind,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as AddonUnit,unitPrice: null == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingAddonLine].
extension BookingAddonLinePatterns on BookingAddonLine {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingAddonLine value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingAddonLine() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingAddonLine value)  $default,){
final _that = this;
switch (_that) {
case _BookingAddonLine():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingAddonLine value)?  $default,){
final _that = this;
switch (_that) {
case _BookingAddonLine() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String addonId,  AddonKind kind,  String name,  AddonUnit unit,  int unitPrice,  int qty,  int amount,  String? partnerId,  String? partnerName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingAddonLine() when $default != null:
return $default(_that.addonId,_that.kind,_that.name,_that.unit,_that.unitPrice,_that.qty,_that.amount,_that.partnerId,_that.partnerName);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String addonId,  AddonKind kind,  String name,  AddonUnit unit,  int unitPrice,  int qty,  int amount,  String? partnerId,  String? partnerName)  $default,) {final _that = this;
switch (_that) {
case _BookingAddonLine():
return $default(_that.addonId,_that.kind,_that.name,_that.unit,_that.unitPrice,_that.qty,_that.amount,_that.partnerId,_that.partnerName);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String addonId,  AddonKind kind,  String name,  AddonUnit unit,  int unitPrice,  int qty,  int amount,  String? partnerId,  String? partnerName)?  $default,) {final _that = this;
switch (_that) {
case _BookingAddonLine() when $default != null:
return $default(_that.addonId,_that.kind,_that.name,_that.unit,_that.unitPrice,_that.qty,_that.amount,_that.partnerId,_that.partnerName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingAddonLine implements BookingAddonLine {
  const _BookingAddonLine({required this.addonId, required this.kind, required this.name, required this.unit, required this.unitPrice, required this.qty, required this.amount, this.partnerId, this.partnerName});
  factory _BookingAddonLine.fromJson(Map<String, dynamic> json) => _$BookingAddonLineFromJson(json);

@override final  String addonId;
@override final  AddonKind kind;
@override final  String name;
@override final  AddonUnit unit;
@override final  int unitPrice;
@override final  int qty;
@override final  int amount;
@override final  String? partnerId;
@override final  String? partnerName;

/// Create a copy of BookingAddonLine
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingAddonLineCopyWith<_BookingAddonLine> get copyWith => __$BookingAddonLineCopyWithImpl<_BookingAddonLine>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingAddonLineToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingAddonLine&&(identical(other.addonId, addonId) || other.addonId == addonId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.name, name) || other.name == name)&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.unitPrice, unitPrice) || other.unitPrice == unitPrice)&&(identical(other.qty, qty) || other.qty == qty)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.partnerId, partnerId) || other.partnerId == partnerId)&&(identical(other.partnerName, partnerName) || other.partnerName == partnerName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,addonId,kind,name,unit,unitPrice,qty,amount,partnerId,partnerName);
}

@override
String toString() {
    return 'BookingAddonLine(addonId: $addonId, kind: $kind, name: $name, unit: $unit, unitPrice: $unitPrice, qty: $qty, amount: $amount, partnerId: $partnerId, partnerName: $partnerName)';
}


}

/// @nodoc
abstract mixin class _$BookingAddonLineCopyWith<$Res> implements $BookingAddonLineCopyWith<$Res> {
  factory _$BookingAddonLineCopyWith(_BookingAddonLine value, $Res Function(_BookingAddonLine) _then) = __$BookingAddonLineCopyWithImpl;
@override @useResult
$Res call({
 String addonId, AddonKind kind, String name, AddonUnit unit, int unitPrice, int qty, int amount, String? partnerId, String? partnerName
});




}
/// @nodoc
class __$BookingAddonLineCopyWithImpl<$Res>
    implements _$BookingAddonLineCopyWith<$Res> {
  __$BookingAddonLineCopyWithImpl(this._self, this._then);

  final _BookingAddonLine _self;
  final $Res Function(_BookingAddonLine) _then;

/// Create a copy of BookingAddonLine
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? addonId = null,Object? kind = null,Object? name = null,Object? unit = null,Object? unitPrice = null,Object? qty = null,Object? amount = null,Object? partnerId = freezed,Object? partnerName = freezed,}) {
  return _then(_BookingAddonLine(
addonId: null == addonId ? _self.addonId : addonId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AddonKind,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as AddonUnit,unitPrice: null == unitPrice ? _self.unitPrice : unitPrice // ignore: cast_nullable_to_non_nullable
as int,qty: null == qty ? _self.qty : qty // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,partnerId: freezed == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String?,partnerName: freezed == partnerName ? _self.partnerName : partnerName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$BookingPartyShare {

 String get partyId; String get role; int get amountVnd; String get status;
/// Create a copy of BookingPartyShare
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingPartyShareCopyWith<BookingPartyShare> get copyWith => _$BookingPartyShareCopyWithImpl<BookingPartyShare>(this as BookingPartyShare, _$identity);

  /// Serializes this BookingPartyShare to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingPartyShare;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingPartyShare&&(identical(other.partyId, _this.partyId) || other.partyId == _this.partyId)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.amountVnd, _this.amountVnd) || other.amountVnd == _this.amountVnd)&&(identical(other.status, _this.status) || other.status == _this.status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingPartyShare;
  return Object.hash(runtimeType,_this.partyId,_this.role,_this.amountVnd,_this.status);
}

@override
String toString() {
  final _this = this as BookingPartyShare;
  return 'BookingPartyShare(partyId: ${_this.partyId}, role: ${_this.role}, amountVnd: ${_this.amountVnd}, status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $BookingPartyShareCopyWith<$Res>  {
  factory $BookingPartyShareCopyWith(BookingPartyShare value, $Res Function(BookingPartyShare) _then) = _$BookingPartyShareCopyWithImpl;
@useResult
$Res call({
 String partyId, String role, int amountVnd, String status
});




}
/// @nodoc
class _$BookingPartyShareCopyWithImpl<$Res>
    implements $BookingPartyShareCopyWith<$Res> {
  _$BookingPartyShareCopyWithImpl(this._self, this._then);

  final BookingPartyShare _self;
  final $Res Function(BookingPartyShare) _then;

/// Create a copy of BookingPartyShare
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? partyId = null,Object? role = null,Object? amountVnd = null,Object? status = null,}) {
  return _then(BookingPartyShare(
partyId: null == partyId ? _self.partyId : partyId // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,amountVnd: null == amountVnd ? _self.amountVnd : amountVnd // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingPartyShare].
extension BookingPartySharePatterns on BookingPartyShare {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingPartyShare value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingPartyShare() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingPartyShare value)  $default,){
final _that = this;
switch (_that) {
case _BookingPartyShare():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingPartyShare value)?  $default,){
final _that = this;
switch (_that) {
case _BookingPartyShare() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String partyId,  String role,  int amountVnd,  String status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingPartyShare() when $default != null:
return $default(_that.partyId,_that.role,_that.amountVnd,_that.status);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String partyId,  String role,  int amountVnd,  String status)  $default,) {final _that = this;
switch (_that) {
case _BookingPartyShare():
return $default(_that.partyId,_that.role,_that.amountVnd,_that.status);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String partyId,  String role,  int amountVnd,  String status)?  $default,) {final _that = this;
switch (_that) {
case _BookingPartyShare() when $default != null:
return $default(_that.partyId,_that.role,_that.amountVnd,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingPartyShare implements BookingPartyShare {
  const _BookingPartyShare({required this.partyId, required this.role, required this.amountVnd, this.status = 'active'});
  factory _BookingPartyShare.fromJson(Map<String, dynamic> json) => _$BookingPartyShareFromJson(json);

@override final  String partyId;
@override final  String role;
@override final  int amountVnd;
@override@JsonKey() final  String status;

/// Create a copy of BookingPartyShare
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingPartyShareCopyWith<_BookingPartyShare> get copyWith => __$BookingPartyShareCopyWithImpl<_BookingPartyShare>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingPartyShareToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingPartyShare&&(identical(other.partyId, partyId) || other.partyId == partyId)&&(identical(other.role, role) || other.role == role)&&(identical(other.amountVnd, amountVnd) || other.amountVnd == amountVnd)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,partyId,role,amountVnd,status);
}

@override
String toString() {
    return 'BookingPartyShare(partyId: $partyId, role: $role, amountVnd: $amountVnd, status: $status)';
}


}

/// @nodoc
abstract mixin class _$BookingPartyShareCopyWith<$Res> implements $BookingPartyShareCopyWith<$Res> {
  factory _$BookingPartyShareCopyWith(_BookingPartyShare value, $Res Function(_BookingPartyShare) _then) = __$BookingPartyShareCopyWithImpl;
@override @useResult
$Res call({
 String partyId, String role, int amountVnd, String status
});




}
/// @nodoc
class __$BookingPartyShareCopyWithImpl<$Res>
    implements _$BookingPartyShareCopyWith<$Res> {
  __$BookingPartyShareCopyWithImpl(this._self, this._then);

  final _BookingPartyShare _self;
  final $Res Function(_BookingPartyShare) _then;

/// Create a copy of BookingPartyShare
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? partyId = null,Object? role = null,Object? amountVnd = null,Object? status = null,}) {
  return _then(_BookingPartyShare(
partyId: null == partyId ? _self.partyId : partyId // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,amountVnd: null == amountVnd ? _self.amountVnd : amountVnd // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$BookingCancel {

 String get by; String? get reason; DateTime get at; int get refundPercent;
/// Create a copy of BookingCancel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingCancelCopyWith<BookingCancel> get copyWith => _$BookingCancelCopyWithImpl<BookingCancel>(this as BookingCancel, _$identity);

  /// Serializes this BookingCancel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingCancel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingCancel&&(identical(other.by, _this.by) || other.by == _this.by)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.refundPercent, _this.refundPercent) || other.refundPercent == _this.refundPercent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingCancel;
  return Object.hash(runtimeType,_this.by,_this.reason,_this.at,_this.refundPercent);
}

@override
String toString() {
  final _this = this as BookingCancel;
  return 'BookingCancel(by: ${_this.by}, reason: ${_this.reason}, at: ${_this.at}, refundPercent: ${_this.refundPercent})';
}


}

/// @nodoc
abstract mixin class $BookingCancelCopyWith<$Res>  {
  factory $BookingCancelCopyWith(BookingCancel value, $Res Function(BookingCancel) _then) = _$BookingCancelCopyWithImpl;
@useResult
$Res call({
 String by, String? reason, DateTime at, int refundPercent
});




}
/// @nodoc
class _$BookingCancelCopyWithImpl<$Res>
    implements $BookingCancelCopyWith<$Res> {
  _$BookingCancelCopyWithImpl(this._self, this._then);

  final BookingCancel _self;
  final $Res Function(BookingCancel) _then;

/// Create a copy of BookingCancel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? by = null,Object? reason = freezed,Object? at = null,Object? refundPercent = null,}) {
  return _then(BookingCancel(
by: null == by ? _self.by : by // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,refundPercent: null == refundPercent ? _self.refundPercent : refundPercent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingCancel].
extension BookingCancelPatterns on BookingCancel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingCancel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingCancel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingCancel value)  $default,){
final _that = this;
switch (_that) {
case _BookingCancel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingCancel value)?  $default,){
final _that = this;
switch (_that) {
case _BookingCancel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String by,  String? reason,  DateTime at,  int refundPercent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingCancel() when $default != null:
return $default(_that.by,_that.reason,_that.at,_that.refundPercent);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String by,  String? reason,  DateTime at,  int refundPercent)  $default,) {final _that = this;
switch (_that) {
case _BookingCancel():
return $default(_that.by,_that.reason,_that.at,_that.refundPercent);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String by,  String? reason,  DateTime at,  int refundPercent)?  $default,) {final _that = this;
switch (_that) {
case _BookingCancel() when $default != null:
return $default(_that.by,_that.reason,_that.at,_that.refundPercent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingCancel implements BookingCancel {
  const _BookingCancel({required this.by, this.reason, required this.at, required this.refundPercent});
  factory _BookingCancel.fromJson(Map<String, dynamic> json) => _$BookingCancelFromJson(json);

@override final  String by;
@override final  String? reason;
@override final  DateTime at;
@override final  int refundPercent;

/// Create a copy of BookingCancel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingCancelCopyWith<_BookingCancel> get copyWith => __$BookingCancelCopyWithImpl<_BookingCancel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingCancelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingCancel&&(identical(other.by, by) || other.by == by)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.at, at) || other.at == at)&&(identical(other.refundPercent, refundPercent) || other.refundPercent == refundPercent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,by,reason,at,refundPercent);
}

@override
String toString() {
    return 'BookingCancel(by: $by, reason: $reason, at: $at, refundPercent: $refundPercent)';
}


}

/// @nodoc
abstract mixin class _$BookingCancelCopyWith<$Res> implements $BookingCancelCopyWith<$Res> {
  factory _$BookingCancelCopyWith(_BookingCancel value, $Res Function(_BookingCancel) _then) = __$BookingCancelCopyWithImpl;
@override @useResult
$Res call({
 String by, String? reason, DateTime at, int refundPercent
});




}
/// @nodoc
class __$BookingCancelCopyWithImpl<$Res>
    implements _$BookingCancelCopyWith<$Res> {
  __$BookingCancelCopyWithImpl(this._self, this._then);

  final _BookingCancel _self;
  final $Res Function(_BookingCancel) _then;

/// Create a copy of BookingCancel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? by = null,Object? reason = freezed,Object? at = null,Object? refundPercent = null,}) {
  return _then(_BookingCancel(
by: null == by ? _self.by : by // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,refundPercent: null == refundPercent ? _self.refundPercent : refundPercent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$DeliveryCancel {

 DateTime get at; DateTime get dueAt; int get refundedAmount;
/// Create a copy of DeliveryCancel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeliveryCancelCopyWith<DeliveryCancel> get copyWith => _$DeliveryCancelCopyWithImpl<DeliveryCancel>(this as DeliveryCancel, _$identity);

  /// Serializes this DeliveryCancel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DeliveryCancel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeliveryCancel&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.dueAt, _this.dueAt) || other.dueAt == _this.dueAt)&&(identical(other.refundedAmount, _this.refundedAmount) || other.refundedAmount == _this.refundedAmount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DeliveryCancel;
  return Object.hash(runtimeType,_this.at,_this.dueAt,_this.refundedAmount);
}

@override
String toString() {
  final _this = this as DeliveryCancel;
  return 'DeliveryCancel(at: ${_this.at}, dueAt: ${_this.dueAt}, refundedAmount: ${_this.refundedAmount})';
}


}

/// @nodoc
abstract mixin class $DeliveryCancelCopyWith<$Res>  {
  factory $DeliveryCancelCopyWith(DeliveryCancel value, $Res Function(DeliveryCancel) _then) = _$DeliveryCancelCopyWithImpl;
@useResult
$Res call({
 DateTime at, DateTime dueAt, int refundedAmount
});




}
/// @nodoc
class _$DeliveryCancelCopyWithImpl<$Res>
    implements $DeliveryCancelCopyWith<$Res> {
  _$DeliveryCancelCopyWithImpl(this._self, this._then);

  final DeliveryCancel _self;
  final $Res Function(DeliveryCancel) _then;

/// Create a copy of DeliveryCancel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? at = null,Object? dueAt = null,Object? refundedAmount = null,}) {
  return _then(DeliveryCancel(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,dueAt: null == dueAt ? _self.dueAt : dueAt // ignore: cast_nullable_to_non_nullable
as DateTime,refundedAmount: null == refundedAmount ? _self.refundedAmount : refundedAmount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DeliveryCancel].
extension DeliveryCancelPatterns on DeliveryCancel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeliveryCancel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeliveryCancel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeliveryCancel value)  $default,){
final _that = this;
switch (_that) {
case _DeliveryCancel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeliveryCancel value)?  $default,){
final _that = this;
switch (_that) {
case _DeliveryCancel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime at,  DateTime dueAt,  int refundedAmount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeliveryCancel() when $default != null:
return $default(_that.at,_that.dueAt,_that.refundedAmount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime at,  DateTime dueAt,  int refundedAmount)  $default,) {final _that = this;
switch (_that) {
case _DeliveryCancel():
return $default(_that.at,_that.dueAt,_that.refundedAmount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime at,  DateTime dueAt,  int refundedAmount)?  $default,) {final _that = this;
switch (_that) {
case _DeliveryCancel() when $default != null:
return $default(_that.at,_that.dueAt,_that.refundedAmount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeliveryCancel implements DeliveryCancel {
  const _DeliveryCancel({required this.at, required this.dueAt, required this.refundedAmount});
  factory _DeliveryCancel.fromJson(Map<String, dynamic> json) => _$DeliveryCancelFromJson(json);

@override final  DateTime at;
@override final  DateTime dueAt;
@override final  int refundedAmount;

/// Create a copy of DeliveryCancel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeliveryCancelCopyWith<_DeliveryCancel> get copyWith => __$DeliveryCancelCopyWithImpl<_DeliveryCancel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeliveryCancelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeliveryCancel&&(identical(other.at, at) || other.at == at)&&(identical(other.dueAt, dueAt) || other.dueAt == dueAt)&&(identical(other.refundedAmount, refundedAmount) || other.refundedAmount == refundedAmount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,at,dueAt,refundedAmount);
}

@override
String toString() {
    return 'DeliveryCancel(at: $at, dueAt: $dueAt, refundedAmount: $refundedAmount)';
}


}

/// @nodoc
abstract mixin class _$DeliveryCancelCopyWith<$Res> implements $DeliveryCancelCopyWith<$Res> {
  factory _$DeliveryCancelCopyWith(_DeliveryCancel value, $Res Function(_DeliveryCancel) _then) = __$DeliveryCancelCopyWithImpl;
@override @useResult
$Res call({
 DateTime at, DateTime dueAt, int refundedAmount
});




}
/// @nodoc
class __$DeliveryCancelCopyWithImpl<$Res>
    implements _$DeliveryCancelCopyWith<$Res> {
  __$DeliveryCancelCopyWithImpl(this._self, this._then);

  final _DeliveryCancel _self;
  final $Res Function(_DeliveryCancel) _then;

/// Create a copy of DeliveryCancel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? at = null,Object? dueAt = null,Object? refundedAmount = null,}) {
  return _then(_DeliveryCancel(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,dueAt: null == dueAt ? _self.dueAt : dueAt // ignore: cast_nullable_to_non_nullable
as DateTime,refundedAmount: null == refundedAmount ? _self.refundedAmount : refundedAmount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$BookingContactSnapshot {

 String get name; String? get phone; bool get allowZalo; bool get allowWhatsApp; DateTime? get redactedAt;
/// Create a copy of BookingContactSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingContactSnapshotCopyWith<BookingContactSnapshot> get copyWith => _$BookingContactSnapshotCopyWithImpl<BookingContactSnapshot>(this as BookingContactSnapshot, _$identity);

  /// Serializes this BookingContactSnapshot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingContactSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingContactSnapshot&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.allowZalo, _this.allowZalo) || other.allowZalo == _this.allowZalo)&&(identical(other.allowWhatsApp, _this.allowWhatsApp) || other.allowWhatsApp == _this.allowWhatsApp)&&(identical(other.redactedAt, _this.redactedAt) || other.redactedAt == _this.redactedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingContactSnapshot;
  return Object.hash(runtimeType,_this.name,_this.phone,_this.allowZalo,_this.allowWhatsApp,_this.redactedAt);
}

@override
String toString() {
  final _this = this as BookingContactSnapshot;
  return 'BookingContactSnapshot(name: ${_this.name}, phone: ${_this.phone}, allowZalo: ${_this.allowZalo}, allowWhatsApp: ${_this.allowWhatsApp}, redactedAt: ${_this.redactedAt})';
}


}

/// @nodoc
abstract mixin class $BookingContactSnapshotCopyWith<$Res>  {
  factory $BookingContactSnapshotCopyWith(BookingContactSnapshot value, $Res Function(BookingContactSnapshot) _then) = _$BookingContactSnapshotCopyWithImpl;
@useResult
$Res call({
 String name, String? phone, bool allowZalo, bool allowWhatsApp, DateTime? redactedAt
});




}
/// @nodoc
class _$BookingContactSnapshotCopyWithImpl<$Res>
    implements $BookingContactSnapshotCopyWith<$Res> {
  _$BookingContactSnapshotCopyWithImpl(this._self, this._then);

  final BookingContactSnapshot _self;
  final $Res Function(BookingContactSnapshot) _then;

/// Create a copy of BookingContactSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? phone = freezed,Object? allowZalo = null,Object? allowWhatsApp = null,Object? redactedAt = freezed,}) {
  return _then(BookingContactSnapshot(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,allowZalo: null == allowZalo ? _self.allowZalo : allowZalo // ignore: cast_nullable_to_non_nullable
as bool,allowWhatsApp: null == allowWhatsApp ? _self.allowWhatsApp : allowWhatsApp // ignore: cast_nullable_to_non_nullable
as bool,redactedAt: freezed == redactedAt ? _self.redactedAt : redactedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingContactSnapshot].
extension BookingContactSnapshotPatterns on BookingContactSnapshot {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingContactSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingContactSnapshot() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingContactSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _BookingContactSnapshot():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingContactSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _BookingContactSnapshot() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String? phone,  bool allowZalo,  bool allowWhatsApp,  DateTime? redactedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingContactSnapshot() when $default != null:
return $default(_that.name,_that.phone,_that.allowZalo,_that.allowWhatsApp,_that.redactedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String? phone,  bool allowZalo,  bool allowWhatsApp,  DateTime? redactedAt)  $default,) {final _that = this;
switch (_that) {
case _BookingContactSnapshot():
return $default(_that.name,_that.phone,_that.allowZalo,_that.allowWhatsApp,_that.redactedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String? phone,  bool allowZalo,  bool allowWhatsApp,  DateTime? redactedAt)?  $default,) {final _that = this;
switch (_that) {
case _BookingContactSnapshot() when $default != null:
return $default(_that.name,_that.phone,_that.allowZalo,_that.allowWhatsApp,_that.redactedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingContactSnapshot implements BookingContactSnapshot {
  const _BookingContactSnapshot({required this.name, this.phone, this.allowZalo = true, this.allowWhatsApp = false, this.redactedAt});
  factory _BookingContactSnapshot.fromJson(Map<String, dynamic> json) => _$BookingContactSnapshotFromJson(json);

@override final  String name;
@override final  String? phone;
@override@JsonKey() final  bool allowZalo;
@override@JsonKey() final  bool allowWhatsApp;
@override final  DateTime? redactedAt;

/// Create a copy of BookingContactSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingContactSnapshotCopyWith<_BookingContactSnapshot> get copyWith => __$BookingContactSnapshotCopyWithImpl<_BookingContactSnapshot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingContactSnapshotToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingContactSnapshot&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.allowZalo, allowZalo) || other.allowZalo == allowZalo)&&(identical(other.allowWhatsApp, allowWhatsApp) || other.allowWhatsApp == allowWhatsApp)&&(identical(other.redactedAt, redactedAt) || other.redactedAt == redactedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,phone,allowZalo,allowWhatsApp,redactedAt);
}

@override
String toString() {
    return 'BookingContactSnapshot(name: $name, phone: $phone, allowZalo: $allowZalo, allowWhatsApp: $allowWhatsApp, redactedAt: $redactedAt)';
}


}

/// @nodoc
abstract mixin class _$BookingContactSnapshotCopyWith<$Res> implements $BookingContactSnapshotCopyWith<$Res> {
  factory _$BookingContactSnapshotCopyWith(_BookingContactSnapshot value, $Res Function(_BookingContactSnapshot) _then) = __$BookingContactSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String name, String? phone, bool allowZalo, bool allowWhatsApp, DateTime? redactedAt
});




}
/// @nodoc
class __$BookingContactSnapshotCopyWithImpl<$Res>
    implements _$BookingContactSnapshotCopyWith<$Res> {
  __$BookingContactSnapshotCopyWithImpl(this._self, this._then);

  final _BookingContactSnapshot _self;
  final $Res Function(_BookingContactSnapshot) _then;

/// Create a copy of BookingContactSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? phone = freezed,Object? allowZalo = null,Object? allowWhatsApp = null,Object? redactedAt = freezed,}) {
  return _then(_BookingContactSnapshot(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,allowZalo: null == allowZalo ? _self.allowZalo : allowZalo // ignore: cast_nullable_to_non_nullable
as bool,allowWhatsApp: null == allowWhatsApp ? _self.allowWhatsApp : allowWhatsApp // ignore: cast_nullable_to_non_nullable
as bool,redactedAt: freezed == redactedAt ? _self.redactedAt : redactedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$BookingEventRecord {

 String get id; String get bookingId; BookingStatus get status; DateTime get at; String? get actorId;
/// Create a copy of BookingEventRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingEventRecordCopyWith<BookingEventRecord> get copyWith => _$BookingEventRecordCopyWithImpl<BookingEventRecord>(this as BookingEventRecord, _$identity);

  /// Serializes this BookingEventRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingEventRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingEventRecord&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.actorId, _this.actorId) || other.actorId == _this.actorId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingEventRecord;
  return Object.hash(runtimeType,_this.id,_this.bookingId,_this.status,_this.at,_this.actorId);
}

@override
String toString() {
  final _this = this as BookingEventRecord;
  return 'BookingEventRecord(id: ${_this.id}, bookingId: ${_this.bookingId}, status: ${_this.status}, at: ${_this.at}, actorId: ${_this.actorId})';
}


}

/// @nodoc
abstract mixin class $BookingEventRecordCopyWith<$Res>  {
  factory $BookingEventRecordCopyWith(BookingEventRecord value, $Res Function(BookingEventRecord) _then) = _$BookingEventRecordCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, BookingStatus status, DateTime at, String? actorId
});




}
/// @nodoc
class _$BookingEventRecordCopyWithImpl<$Res>
    implements $BookingEventRecordCopyWith<$Res> {
  _$BookingEventRecordCopyWithImpl(this._self, this._then);

  final BookingEventRecord _self;
  final $Res Function(BookingEventRecord) _then;

/// Create a copy of BookingEventRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? status = null,Object? at = null,Object? actorId = freezed,}) {
  return _then(BookingEventRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,actorId: freezed == actorId ? _self.actorId : actorId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingEventRecord].
extension BookingEventRecordPatterns on BookingEventRecord {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingEventRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingEventRecord() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingEventRecord value)  $default,){
final _that = this;
switch (_that) {
case _BookingEventRecord():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingEventRecord value)?  $default,){
final _that = this;
switch (_that) {
case _BookingEventRecord() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  BookingStatus status,  DateTime at,  String? actorId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingEventRecord() when $default != null:
return $default(_that.id,_that.bookingId,_that.status,_that.at,_that.actorId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  BookingStatus status,  DateTime at,  String? actorId)  $default,) {final _that = this;
switch (_that) {
case _BookingEventRecord():
return $default(_that.id,_that.bookingId,_that.status,_that.at,_that.actorId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  BookingStatus status,  DateTime at,  String? actorId)?  $default,) {final _that = this;
switch (_that) {
case _BookingEventRecord() when $default != null:
return $default(_that.id,_that.bookingId,_that.status,_that.at,_that.actorId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingEventRecord implements BookingEventRecord {
  const _BookingEventRecord({required this.id, required this.bookingId, required this.status, required this.at, this.actorId});
  factory _BookingEventRecord.fromJson(Map<String, dynamic> json) => _$BookingEventRecordFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  BookingStatus status;
@override final  DateTime at;
@override final  String? actorId;

/// Create a copy of BookingEventRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingEventRecordCopyWith<_BookingEventRecord> get copyWith => __$BookingEventRecordCopyWithImpl<_BookingEventRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingEventRecordToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingEventRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.status, status) || other.status == status)&&(identical(other.at, at) || other.at == at)&&(identical(other.actorId, actorId) || other.actorId == actorId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,bookingId,status,at,actorId);
}

@override
String toString() {
    return 'BookingEventRecord(id: $id, bookingId: $bookingId, status: $status, at: $at, actorId: $actorId)';
}


}

/// @nodoc
abstract mixin class _$BookingEventRecordCopyWith<$Res> implements $BookingEventRecordCopyWith<$Res> {
  factory _$BookingEventRecordCopyWith(_BookingEventRecord value, $Res Function(_BookingEventRecord) _then) = __$BookingEventRecordCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, BookingStatus status, DateTime at, String? actorId
});




}
/// @nodoc
class __$BookingEventRecordCopyWithImpl<$Res>
    implements _$BookingEventRecordCopyWith<$Res> {
  __$BookingEventRecordCopyWithImpl(this._self, this._then);

  final _BookingEventRecord _self;
  final $Res Function(_BookingEventRecord) _then;

/// Create a copy of BookingEventRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? status = null,Object? at = null,Object? actorId = freezed,}) {
  return _then(_BookingEventRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,actorId: freezed == actorId ? _self.actorId : actorId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PhotoNote {

 int get sampleIndex; String get note;
/// Create a copy of PhotoNote
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhotoNoteCopyWith<PhotoNote> get copyWith => _$PhotoNoteCopyWithImpl<PhotoNote>(this as PhotoNote, _$identity);

  /// Serializes this PhotoNote to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PhotoNote;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PhotoNote&&(identical(other.sampleIndex, _this.sampleIndex) || other.sampleIndex == _this.sampleIndex)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PhotoNote;
  return Object.hash(runtimeType,_this.sampleIndex,_this.note);
}

@override
String toString() {
  final _this = this as PhotoNote;
  return 'PhotoNote(sampleIndex: ${_this.sampleIndex}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $PhotoNoteCopyWith<$Res>  {
  factory $PhotoNoteCopyWith(PhotoNote value, $Res Function(PhotoNote) _then) = _$PhotoNoteCopyWithImpl;
@useResult
$Res call({
 int sampleIndex, String note
});




}
/// @nodoc
class _$PhotoNoteCopyWithImpl<$Res>
    implements $PhotoNoteCopyWith<$Res> {
  _$PhotoNoteCopyWithImpl(this._self, this._then);

  final PhotoNote _self;
  final $Res Function(PhotoNote) _then;

/// Create a copy of PhotoNote
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sampleIndex = null,Object? note = null,}) {
  return _then(PhotoNote(
sampleIndex: null == sampleIndex ? _self.sampleIndex : sampleIndex // ignore: cast_nullable_to_non_nullable
as int,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PhotoNote].
extension PhotoNotePatterns on PhotoNote {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PhotoNote value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PhotoNote() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PhotoNote value)  $default,){
final _that = this;
switch (_that) {
case _PhotoNote():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PhotoNote value)?  $default,){
final _that = this;
switch (_that) {
case _PhotoNote() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int sampleIndex,  String note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PhotoNote() when $default != null:
return $default(_that.sampleIndex,_that.note);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int sampleIndex,  String note)  $default,) {final _that = this;
switch (_that) {
case _PhotoNote():
return $default(_that.sampleIndex,_that.note);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int sampleIndex,  String note)?  $default,) {final _that = this;
switch (_that) {
case _PhotoNote() when $default != null:
return $default(_that.sampleIndex,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PhotoNote implements PhotoNote {
  const _PhotoNote({required this.sampleIndex, required this.note});
  factory _PhotoNote.fromJson(Map<String, dynamic> json) => _$PhotoNoteFromJson(json);

@override final  int sampleIndex;
@override final  String note;

/// Create a copy of PhotoNote
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PhotoNoteCopyWith<_PhotoNote> get copyWith => __$PhotoNoteCopyWithImpl<_PhotoNote>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PhotoNoteToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PhotoNote&&(identical(other.sampleIndex, sampleIndex) || other.sampleIndex == sampleIndex)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sampleIndex,note);
}

@override
String toString() {
    return 'PhotoNote(sampleIndex: $sampleIndex, note: $note)';
}


}

/// @nodoc
abstract mixin class _$PhotoNoteCopyWith<$Res> implements $PhotoNoteCopyWith<$Res> {
  factory _$PhotoNoteCopyWith(_PhotoNote value, $Res Function(_PhotoNote) _then) = __$PhotoNoteCopyWithImpl;
@override @useResult
$Res call({
 int sampleIndex, String note
});




}
/// @nodoc
class __$PhotoNoteCopyWithImpl<$Res>
    implements _$PhotoNoteCopyWith<$Res> {
  __$PhotoNoteCopyWithImpl(this._self, this._then);

  final _PhotoNote _self;
  final $Res Function(_PhotoNote) _then;

/// Create a copy of PhotoNote
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sampleIndex = null,Object? note = null,}) {
  return _then(_PhotoNote(
sampleIndex: null == sampleIndex ? _self.sampleIndex : sampleIndex // ignore: cast_nullable_to_non_nullable
as int,note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$ExtraRound {

 String get status; DateTime get at; String? get note; List<PhotoNote> get photoNotes;
/// Create a copy of ExtraRound
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExtraRoundCopyWith<ExtraRound> get copyWith => _$ExtraRoundCopyWithImpl<ExtraRound>(this as ExtraRound, _$identity);

  /// Serializes this ExtraRound to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ExtraRound;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExtraRound&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.photoNotes, _this.photoNotes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExtraRound;
  return Object.hash(runtimeType,_this.status,_this.at,_this.note,const DeepCollectionEquality().hash(_this.photoNotes));
}

@override
String toString() {
  final _this = this as ExtraRound;
  return 'ExtraRound(status: ${_this.status}, at: ${_this.at}, note: ${_this.note}, photoNotes: ${_this.photoNotes})';
}


}

/// @nodoc
abstract mixin class $ExtraRoundCopyWith<$Res>  {
  factory $ExtraRoundCopyWith(ExtraRound value, $Res Function(ExtraRound) _then) = _$ExtraRoundCopyWithImpl;
@useResult
$Res call({
 String status, DateTime at, String? note, List<PhotoNote> photoNotes
});




}
/// @nodoc
class _$ExtraRoundCopyWithImpl<$Res>
    implements $ExtraRoundCopyWith<$Res> {
  _$ExtraRoundCopyWithImpl(this._self, this._then);

  final ExtraRound _self;
  final $Res Function(ExtraRound) _then;

/// Create a copy of ExtraRound
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? at = null,Object? note = freezed,Object? photoNotes = null,}) {
  return _then(ExtraRound(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,photoNotes: null == photoNotes ? _self.photoNotes : photoNotes // ignore: cast_nullable_to_non_nullable
as List<PhotoNote>,
  ));
}

}


/// Adds pattern-matching-related methods to [ExtraRound].
extension ExtraRoundPatterns on ExtraRound {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExtraRound value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExtraRound() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExtraRound value)  $default,){
final _that = this;
switch (_that) {
case _ExtraRound():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExtraRound value)?  $default,){
final _that = this;
switch (_that) {
case _ExtraRound() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String status,  DateTime at,  String? note,  List<PhotoNote> photoNotes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExtraRound() when $default != null:
return $default(_that.status,_that.at,_that.note,_that.photoNotes);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String status,  DateTime at,  String? note,  List<PhotoNote> photoNotes)  $default,) {final _that = this;
switch (_that) {
case _ExtraRound():
return $default(_that.status,_that.at,_that.note,_that.photoNotes);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String status,  DateTime at,  String? note,  List<PhotoNote> photoNotes)?  $default,) {final _that = this;
switch (_that) {
case _ExtraRound() when $default != null:
return $default(_that.status,_that.at,_that.note,_that.photoNotes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ExtraRound implements ExtraRound {
  const _ExtraRound({required this.status, required this.at, this.note,  List<PhotoNote> photoNotes = const <PhotoNote>[]}): _photoNotes = photoNotes;
  factory _ExtraRound.fromJson(Map<String, dynamic> json) => _$ExtraRoundFromJson(json);

@override final  String status;
@override final  DateTime at;
@override final  String? note;
 final  List<PhotoNote> _photoNotes;
@override@JsonKey() List<PhotoNote> get photoNotes {
  if (_photoNotes is EqualUnmodifiableListView) return _photoNotes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_photoNotes);
}


/// Create a copy of ExtraRound
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExtraRoundCopyWith<_ExtraRound> get copyWith => __$ExtraRoundCopyWithImpl<_ExtraRound>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExtraRoundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExtraRound&&(identical(other.status, status) || other.status == status)&&(identical(other.at, at) || other.at == at)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.photoNotes, _photoNotes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,at,note,const DeepCollectionEquality().hash(_photoNotes));
}

@override
String toString() {
    return 'ExtraRound(status: $status, at: $at, note: $note, photoNotes: $photoNotes)';
}


}

/// @nodoc
abstract mixin class _$ExtraRoundCopyWith<$Res> implements $ExtraRoundCopyWith<$Res> {
  factory _$ExtraRoundCopyWith(_ExtraRound value, $Res Function(_ExtraRound) _then) = __$ExtraRoundCopyWithImpl;
@override @useResult
$Res call({
 String status, DateTime at, String? note, List<PhotoNote> photoNotes
});




}
/// @nodoc
class __$ExtraRoundCopyWithImpl<$Res>
    implements _$ExtraRoundCopyWith<$Res> {
  __$ExtraRoundCopyWithImpl(this._self, this._then);

  final _ExtraRound _self;
  final $Res Function(_ExtraRound) _then;

/// Create a copy of ExtraRound
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? at = null,Object? note = freezed,Object? photoNotes = null,}) {
  return _then(_ExtraRound(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,photoNotes: null == photoNotes ? _self._photoNotes : photoNotes // ignore: cast_nullable_to_non_nullable
as List<PhotoNote>,
  ));
}


}


/// @nodoc
mixin _$BookingBackup {

 String get photographerId; String get serviceId; int get price;
/// Create a copy of BookingBackup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingBackupCopyWith<BookingBackup> get copyWith => _$BookingBackupCopyWithImpl<BookingBackup>(this as BookingBackup, _$identity);

  /// Serializes this BookingBackup to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BookingBackup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingBackup&&(identical(other.photographerId, _this.photographerId) || other.photographerId == _this.photographerId)&&(identical(other.serviceId, _this.serviceId) || other.serviceId == _this.serviceId)&&(identical(other.price, _this.price) || other.price == _this.price));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BookingBackup;
  return Object.hash(runtimeType,_this.photographerId,_this.serviceId,_this.price);
}

@override
String toString() {
  final _this = this as BookingBackup;
  return 'BookingBackup(photographerId: ${_this.photographerId}, serviceId: ${_this.serviceId}, price: ${_this.price})';
}


}

/// @nodoc
abstract mixin class $BookingBackupCopyWith<$Res>  {
  factory $BookingBackupCopyWith(BookingBackup value, $Res Function(BookingBackup) _then) = _$BookingBackupCopyWithImpl;
@useResult
$Res call({
 String photographerId, String serviceId, int price
});




}
/// @nodoc
class _$BookingBackupCopyWithImpl<$Res>
    implements $BookingBackupCopyWith<$Res> {
  _$BookingBackupCopyWithImpl(this._self, this._then);

  final BookingBackup _self;
  final $Res Function(BookingBackup) _then;

/// Create a copy of BookingBackup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? photographerId = null,Object? serviceId = null,Object? price = null,}) {
  return _then(BookingBackup(
photographerId: null == photographerId ? _self.photographerId : photographerId // ignore: cast_nullable_to_non_nullable
as String,serviceId: null == serviceId ? _self.serviceId : serviceId // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingBackup].
extension BookingBackupPatterns on BookingBackup {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingBackup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingBackup() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingBackup value)  $default,){
final _that = this;
switch (_that) {
case _BookingBackup():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingBackup value)?  $default,){
final _that = this;
switch (_that) {
case _BookingBackup() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String photographerId,  String serviceId,  int price)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingBackup() when $default != null:
return $default(_that.photographerId,_that.serviceId,_that.price);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String photographerId,  String serviceId,  int price)  $default,) {final _that = this;
switch (_that) {
case _BookingBackup():
return $default(_that.photographerId,_that.serviceId,_that.price);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String photographerId,  String serviceId,  int price)?  $default,) {final _that = this;
switch (_that) {
case _BookingBackup() when $default != null:
return $default(_that.photographerId,_that.serviceId,_that.price);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingBackup implements BookingBackup {
  const _BookingBackup({required this.photographerId, required this.serviceId, required this.price});
  factory _BookingBackup.fromJson(Map<String, dynamic> json) => _$BookingBackupFromJson(json);

@override final  String photographerId;
@override final  String serviceId;
@override final  int price;

/// Create a copy of BookingBackup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingBackupCopyWith<_BookingBackup> get copyWith => __$BookingBackupCopyWithImpl<_BookingBackup>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingBackupToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingBackup&&(identical(other.photographerId, photographerId) || other.photographerId == photographerId)&&(identical(other.serviceId, serviceId) || other.serviceId == serviceId)&&(identical(other.price, price) || other.price == price));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,photographerId,serviceId,price);
}

@override
String toString() {
    return 'BookingBackup(photographerId: $photographerId, serviceId: $serviceId, price: $price)';
}


}

/// @nodoc
abstract mixin class _$BookingBackupCopyWith<$Res> implements $BookingBackupCopyWith<$Res> {
  factory _$BookingBackupCopyWith(_BookingBackup value, $Res Function(_BookingBackup) _then) = __$BookingBackupCopyWithImpl;
@override @useResult
$Res call({
 String photographerId, String serviceId, int price
});




}
/// @nodoc
class __$BookingBackupCopyWithImpl<$Res>
    implements _$BookingBackupCopyWith<$Res> {
  __$BookingBackupCopyWithImpl(this._self, this._then);

  final _BookingBackup _self;
  final $Res Function(_BookingBackup) _then;

/// Create a copy of BookingBackup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? photographerId = null,Object? serviceId = null,Object? price = null,}) {
  return _then(_BookingBackup(
photographerId: null == photographerId ? _self.photographerId : photographerId // ignore: cast_nullable_to_non_nullable
as String,serviceId: null == serviceId ? _self.serviceId : serviceId // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$BookingEntry {

 String get eventId; String get visitDay;/// The held/paid registration of the tickets; null until `createPayment`.
 String? get registrationId; List<EntryLine> get items;/// A ticket for the photographer is in [items].
 bool get providerTicket;/// The resident's waiver at booking time (S04.03-entry lines).
 bool get waivedProvider; bool get waivedGuests; int get waivedGuestCount;/// Integer VND of the tickets line.
 int get amount;
/// Create a copy of BookingEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingEntryCopyWith<BookingEntry> get copyWith => _$BookingEntryCopyWithImpl<BookingEntry>(this as BookingEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BookingEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingEntry&&(identical(other.eventId, _this.eventId) || other.eventId == _this.eventId)&&(identical(other.visitDay, _this.visitDay) || other.visitDay == _this.visitDay)&&(identical(other.registrationId, _this.registrationId) || other.registrationId == _this.registrationId)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.providerTicket, _this.providerTicket) || other.providerTicket == _this.providerTicket)&&(identical(other.waivedProvider, _this.waivedProvider) || other.waivedProvider == _this.waivedProvider)&&(identical(other.waivedGuests, _this.waivedGuests) || other.waivedGuests == _this.waivedGuests)&&(identical(other.waivedGuestCount, _this.waivedGuestCount) || other.waivedGuestCount == _this.waivedGuestCount)&&(identical(other.amount, _this.amount) || other.amount == _this.amount));
}


@override
int get hashCode {
  final _this = this as BookingEntry;
  return Object.hash(runtimeType,_this.eventId,_this.visitDay,_this.registrationId,const DeepCollectionEquality().hash(_this.items),_this.providerTicket,_this.waivedProvider,_this.waivedGuests,_this.waivedGuestCount,_this.amount);
}

@override
String toString() {
  final _this = this as BookingEntry;
  return 'BookingEntry(eventId: ${_this.eventId}, visitDay: ${_this.visitDay}, registrationId: ${_this.registrationId}, items: ${_this.items}, providerTicket: ${_this.providerTicket}, waivedProvider: ${_this.waivedProvider}, waivedGuests: ${_this.waivedGuests}, waivedGuestCount: ${_this.waivedGuestCount}, amount: ${_this.amount})';
}


}

/// @nodoc
abstract mixin class $BookingEntryCopyWith<$Res>  {
  factory $BookingEntryCopyWith(BookingEntry value, $Res Function(BookingEntry) _then) = _$BookingEntryCopyWithImpl;
@useResult
$Res call({
 String eventId, String visitDay, String? registrationId, List<EntryLine> items, bool providerTicket, bool waivedProvider, bool waivedGuests, int waivedGuestCount, int amount
});




}
/// @nodoc
class _$BookingEntryCopyWithImpl<$Res>
    implements $BookingEntryCopyWith<$Res> {
  _$BookingEntryCopyWithImpl(this._self, this._then);

  final BookingEntry _self;
  final $Res Function(BookingEntry) _then;

/// Create a copy of BookingEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? eventId = null,Object? visitDay = null,Object? registrationId = freezed,Object? items = null,Object? providerTicket = null,Object? waivedProvider = null,Object? waivedGuests = null,Object? waivedGuestCount = null,Object? amount = null,}) {
  return _then(BookingEntry(
eventId: null == eventId ? _self.eventId : eventId // ignore: cast_nullable_to_non_nullable
as String,visitDay: null == visitDay ? _self.visitDay : visitDay // ignore: cast_nullable_to_non_nullable
as String,registrationId: freezed == registrationId ? _self.registrationId : registrationId // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<EntryLine>,providerTicket: null == providerTicket ? _self.providerTicket : providerTicket // ignore: cast_nullable_to_non_nullable
as bool,waivedProvider: null == waivedProvider ? _self.waivedProvider : waivedProvider // ignore: cast_nullable_to_non_nullable
as bool,waivedGuests: null == waivedGuests ? _self.waivedGuests : waivedGuests // ignore: cast_nullable_to_non_nullable
as bool,waivedGuestCount: null == waivedGuestCount ? _self.waivedGuestCount : waivedGuestCount // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingEntry].
extension BookingEntryPatterns on BookingEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingEntry value)  $default,){
final _that = this;
switch (_that) {
case _BookingEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingEntry value)?  $default,){
final _that = this;
switch (_that) {
case _BookingEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String eventId,  String visitDay,  String? registrationId,  List<EntryLine> items,  bool providerTicket,  bool waivedProvider,  bool waivedGuests,  int waivedGuestCount,  int amount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingEntry() when $default != null:
return $default(_that.eventId,_that.visitDay,_that.registrationId,_that.items,_that.providerTicket,_that.waivedProvider,_that.waivedGuests,_that.waivedGuestCount,_that.amount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String eventId,  String visitDay,  String? registrationId,  List<EntryLine> items,  bool providerTicket,  bool waivedProvider,  bool waivedGuests,  int waivedGuestCount,  int amount)  $default,) {final _that = this;
switch (_that) {
case _BookingEntry():
return $default(_that.eventId,_that.visitDay,_that.registrationId,_that.items,_that.providerTicket,_that.waivedProvider,_that.waivedGuests,_that.waivedGuestCount,_that.amount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String eventId,  String visitDay,  String? registrationId,  List<EntryLine> items,  bool providerTicket,  bool waivedProvider,  bool waivedGuests,  int waivedGuestCount,  int amount)?  $default,) {final _that = this;
switch (_that) {
case _BookingEntry() when $default != null:
return $default(_that.eventId,_that.visitDay,_that.registrationId,_that.items,_that.providerTicket,_that.waivedProvider,_that.waivedGuests,_that.waivedGuestCount,_that.amount);case _:
  return null;

}
}

}

/// @nodoc


class _BookingEntry implements BookingEntry {
  const _BookingEntry({required this.eventId, required this.visitDay, this.registrationId,  List<EntryLine> items = const <EntryLine>[], this.providerTicket = false, this.waivedProvider = false, this.waivedGuests = false, this.waivedGuestCount = 0, this.amount = 0}): _items = items;
  

@override final  String eventId;
@override final  String visitDay;
/// The held/paid registration of the tickets; null until `createPayment`.
@override final  String? registrationId;
 final  List<EntryLine> _items;
@override@JsonKey() List<EntryLine> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// A ticket for the photographer is in [items].
@override@JsonKey() final  bool providerTicket;
/// The resident's waiver at booking time (S04.03-entry lines).
@override@JsonKey() final  bool waivedProvider;
@override@JsonKey() final  bool waivedGuests;
@override@JsonKey() final  int waivedGuestCount;
/// Integer VND of the tickets line.
@override@JsonKey() final  int amount;

/// Create a copy of BookingEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingEntryCopyWith<_BookingEntry> get copyWith => __$BookingEntryCopyWithImpl<_BookingEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingEntry&&(identical(other.eventId, eventId) || other.eventId == eventId)&&(identical(other.visitDay, visitDay) || other.visitDay == visitDay)&&(identical(other.registrationId, registrationId) || other.registrationId == registrationId)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.providerTicket, providerTicket) || other.providerTicket == providerTicket)&&(identical(other.waivedProvider, waivedProvider) || other.waivedProvider == waivedProvider)&&(identical(other.waivedGuests, waivedGuests) || other.waivedGuests == waivedGuests)&&(identical(other.waivedGuestCount, waivedGuestCount) || other.waivedGuestCount == waivedGuestCount)&&(identical(other.amount, amount) || other.amount == amount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,eventId,visitDay,registrationId,const DeepCollectionEquality().hash(_items),providerTicket,waivedProvider,waivedGuests,waivedGuestCount,amount);
}

@override
String toString() {
    return 'BookingEntry(eventId: $eventId, visitDay: $visitDay, registrationId: $registrationId, items: $items, providerTicket: $providerTicket, waivedProvider: $waivedProvider, waivedGuests: $waivedGuests, waivedGuestCount: $waivedGuestCount, amount: $amount)';
}


}

/// @nodoc
abstract mixin class _$BookingEntryCopyWith<$Res> implements $BookingEntryCopyWith<$Res> {
  factory _$BookingEntryCopyWith(_BookingEntry value, $Res Function(_BookingEntry) _then) = __$BookingEntryCopyWithImpl;
@override @useResult
$Res call({
 String eventId, String visitDay, String? registrationId, List<EntryLine> items, bool providerTicket, bool waivedProvider, bool waivedGuests, int waivedGuestCount, int amount
});




}
/// @nodoc
class __$BookingEntryCopyWithImpl<$Res>
    implements _$BookingEntryCopyWith<$Res> {
  __$BookingEntryCopyWithImpl(this._self, this._then);

  final _BookingEntry _self;
  final $Res Function(_BookingEntry) _then;

/// Create a copy of BookingEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? eventId = null,Object? visitDay = null,Object? registrationId = freezed,Object? items = null,Object? providerTicket = null,Object? waivedProvider = null,Object? waivedGuests = null,Object? waivedGuestCount = null,Object? amount = null,}) {
  return _then(_BookingEntry(
eventId: null == eventId ? _self.eventId : eventId // ignore: cast_nullable_to_non_nullable
as String,visitDay: null == visitDay ? _self.visitDay : visitDay // ignore: cast_nullable_to_non_nullable
as String,registrationId: freezed == registrationId ? _self.registrationId : registrationId // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<EntryLine>,providerTicket: null == providerTicket ? _self.providerTicket : providerTicket // ignore: cast_nullable_to_non_nullable
as bool,waivedProvider: null == waivedProvider ? _self.waivedProvider : waivedProvider // ignore: cast_nullable_to_non_nullable
as bool,waivedGuests: null == waivedGuests ? _self.waivedGuests : waivedGuests // ignore: cast_nullable_to_non_nullable
as bool,waivedGuestCount: null == waivedGuestCount ? _self.waivedGuestCount : waivedGuestCount // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$Booking {

 String get id; String get customerId; String get photographerId; String get serviceId; BookingServiceSnapshot get serviceSnapshot; String get day; String get start; String get end; BookingPlace get place; String? get note;/// Add-on snapshot lines (S04.03, S05.02); empty on old bookings.
 List<BookingAddonLine> get addons;/// Per-party revenue shares (photographer + partners); empty on old bookings.
 List<BookingPartyShare> get shares;/// Pick-up address, only with a `transport` add-on; two parties read it.
 BookingPlace? get pickup; BookingStatus get status; int get deposit; int get remaining;/// be#202: the platform fee a spot contribution reward takes off
/// [deposit]: a preview on a draft, the payment's own afterwards; null
/// without one. Shown to the customer only, never on a provider's view.
 int? get discountVnd; EscrowStatus? get escrowStatus; int? get depositRefunded; String? get depositProvider; DateTime? get depositPaidAt; DateTime? get depositRefundedAt; DateTime? get acceptDeadline; BookingCancel? get cancel; DateTime? get shotAt; DateTime? get deliveredAt; DateTime? get approvedAt; DateTime? get checkUntil; DateTime? get autoApproveAt; DateTime? get autoApproveNoticeAt; DateTime? get samplesPurgeAfter; int get deliveryRound; int get deliveryDays; DeliveryCancel? get deliveryCancel; int get revisionsIncluded; int get revisionsUsed; int get revisionsGranted; ExtraRound? get extraRound; bool get samplesPurged; DateTime? get completedAt; DateTime? get reviewedAt; String? get chatId; String? get spotId; String? get spotScheduleId; String? get slotOfferId; String? get source; String? get jobId; String? get quoteId;/// The open or resolved dispute of this booking (S18, server mirror).
 String? get disputeId;/// The studio part (#136); null for an individual booking.
 StudioBookingInfo? get studio;/// S30: the photographer's scan (`upcoming → shooting`).
 DateTime? get checkedInAt;/// S30 "Buổi chụp có diễn ra không?": asked at, answer by, answered no.
 DateTime? get shootQuestionAt; DateTime? get shootQuestionUntil; DateTime? get shootDeniedAt;/// The last 4 random characters of the pass (the code itself is in
/// `private/pass`, customer only); null without a pass.
 String? get passCode4;/// The group payment that pays the booking with its tickets.
 String? get groupId;/// Entry tickets bought with the booking. Not part of the JSON form.
@JsonKey(includeFromJson: false, includeToJson: false) BookingEntry? get entry;/// A policy refund waits for the customer to choose the account it goes
/// to (S22.04; server mirror, #141). S05.02 shows the refund card.
 bool get refundAccountNeeded;/// What S04.04 pays: mirror of `bookings/{id}.checkout`, set while a draft
/// waits for its payment. Not part of the JSON form.
@JsonKey(includeFromJson: false, includeToJson: false) BookingCheckout? get checkout;/// Until when the draft can still be paid (API only).
 DateTime? get payableUntil;/// #430: the backups still to try, in order (customer only; [] without).
 List<BookingBackup> get backups;/// #430: how many times the request moved to a backup photographer.
 int get forwardCount; int get version; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingCopyWith<Booking> get copyWith => _$BookingCopyWithImpl<Booking>(this as Booking, _$identity);

  /// Serializes this Booking to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Booking;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Booking&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.customerId, _this.customerId) || other.customerId == _this.customerId)&&(identical(other.photographerId, _this.photographerId) || other.photographerId == _this.photographerId)&&(identical(other.serviceId, _this.serviceId) || other.serviceId == _this.serviceId)&&(identical(other.serviceSnapshot, _this.serviceSnapshot) || other.serviceSnapshot == _this.serviceSnapshot)&&(identical(other.day, _this.day) || other.day == _this.day)&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.end, _this.end) || other.end == _this.end)&&(identical(other.place, _this.place) || other.place == _this.place)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.addons, _this.addons)&&const DeepCollectionEquality().equals(other.shares, _this.shares)&&(identical(other.pickup, _this.pickup) || other.pickup == _this.pickup)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.deposit, _this.deposit) || other.deposit == _this.deposit)&&(identical(other.remaining, _this.remaining) || other.remaining == _this.remaining)&&(identical(other.discountVnd, _this.discountVnd) || other.discountVnd == _this.discountVnd)&&(identical(other.escrowStatus, _this.escrowStatus) || other.escrowStatus == _this.escrowStatus)&&(identical(other.depositRefunded, _this.depositRefunded) || other.depositRefunded == _this.depositRefunded)&&(identical(other.depositProvider, _this.depositProvider) || other.depositProvider == _this.depositProvider)&&(identical(other.depositPaidAt, _this.depositPaidAt) || other.depositPaidAt == _this.depositPaidAt)&&(identical(other.depositRefundedAt, _this.depositRefundedAt) || other.depositRefundedAt == _this.depositRefundedAt)&&(identical(other.acceptDeadline, _this.acceptDeadline) || other.acceptDeadline == _this.acceptDeadline)&&(identical(other.cancel, _this.cancel) || other.cancel == _this.cancel)&&(identical(other.shotAt, _this.shotAt) || other.shotAt == _this.shotAt)&&(identical(other.deliveredAt, _this.deliveredAt) || other.deliveredAt == _this.deliveredAt)&&(identical(other.approvedAt, _this.approvedAt) || other.approvedAt == _this.approvedAt)&&(identical(other.checkUntil, _this.checkUntil) || other.checkUntil == _this.checkUntil)&&(identical(other.autoApproveAt, _this.autoApproveAt) || other.autoApproveAt == _this.autoApproveAt)&&(identical(other.autoApproveNoticeAt, _this.autoApproveNoticeAt) || other.autoApproveNoticeAt == _this.autoApproveNoticeAt)&&(identical(other.samplesPurgeAfter, _this.samplesPurgeAfter) || other.samplesPurgeAfter == _this.samplesPurgeAfter)&&(identical(other.deliveryRound, _this.deliveryRound) || other.deliveryRound == _this.deliveryRound)&&(identical(other.deliveryDays, _this.deliveryDays) || other.deliveryDays == _this.deliveryDays)&&(identical(other.deliveryCancel, _this.deliveryCancel) || other.deliveryCancel == _this.deliveryCancel)&&(identical(other.revisionsIncluded, _this.revisionsIncluded) || other.revisionsIncluded == _this.revisionsIncluded)&&(identical(other.revisionsUsed, _this.revisionsUsed) || other.revisionsUsed == _this.revisionsUsed)&&(identical(other.revisionsGranted, _this.revisionsGranted) || other.revisionsGranted == _this.revisionsGranted)&&(identical(other.extraRound, _this.extraRound) || other.extraRound == _this.extraRound)&&(identical(other.samplesPurged, _this.samplesPurged) || other.samplesPurged == _this.samplesPurged)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.reviewedAt, _this.reviewedAt) || other.reviewedAt == _this.reviewedAt)&&(identical(other.chatId, _this.chatId) || other.chatId == _this.chatId)&&(identical(other.spotId, _this.spotId) || other.spotId == _this.spotId)&&(identical(other.spotScheduleId, _this.spotScheduleId) || other.spotScheduleId == _this.spotScheduleId)&&(identical(other.slotOfferId, _this.slotOfferId) || other.slotOfferId == _this.slotOfferId)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.jobId, _this.jobId) || other.jobId == _this.jobId)&&(identical(other.quoteId, _this.quoteId) || other.quoteId == _this.quoteId)&&(identical(other.disputeId, _this.disputeId) || other.disputeId == _this.disputeId)&&(identical(other.studio, _this.studio) || other.studio == _this.studio)&&(identical(other.checkedInAt, _this.checkedInAt) || other.checkedInAt == _this.checkedInAt)&&(identical(other.shootQuestionAt, _this.shootQuestionAt) || other.shootQuestionAt == _this.shootQuestionAt)&&(identical(other.shootQuestionUntil, _this.shootQuestionUntil) || other.shootQuestionUntil == _this.shootQuestionUntil)&&(identical(other.shootDeniedAt, _this.shootDeniedAt) || other.shootDeniedAt == _this.shootDeniedAt)&&(identical(other.passCode4, _this.passCode4) || other.passCode4 == _this.passCode4)&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.entry, _this.entry) || other.entry == _this.entry)&&(identical(other.refundAccountNeeded, _this.refundAccountNeeded) || other.refundAccountNeeded == _this.refundAccountNeeded)&&(identical(other.checkout, _this.checkout) || other.checkout == _this.checkout)&&(identical(other.payableUntil, _this.payableUntil) || other.payableUntil == _this.payableUntil)&&const DeepCollectionEquality().equals(other.backups, _this.backups)&&(identical(other.forwardCount, _this.forwardCount) || other.forwardCount == _this.forwardCount)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Booking;
  return Object.hashAll([runtimeType,_this.id,_this.customerId,_this.photographerId,_this.serviceId,_this.serviceSnapshot,_this.day,_this.start,_this.end,_this.place,_this.note,const DeepCollectionEquality().hash(_this.addons),const DeepCollectionEquality().hash(_this.shares),_this.pickup,_this.status,_this.deposit,_this.remaining,_this.discountVnd,_this.escrowStatus,_this.depositRefunded,_this.depositProvider,_this.depositPaidAt,_this.depositRefundedAt,_this.acceptDeadline,_this.cancel,_this.shotAt,_this.deliveredAt,_this.approvedAt,_this.checkUntil,_this.autoApproveAt,_this.autoApproveNoticeAt,_this.samplesPurgeAfter,_this.deliveryRound,_this.deliveryDays,_this.deliveryCancel,_this.revisionsIncluded,_this.revisionsUsed,_this.revisionsGranted,_this.extraRound,_this.samplesPurged,_this.completedAt,_this.reviewedAt,_this.chatId,_this.spotId,_this.spotScheduleId,_this.slotOfferId,_this.source,_this.jobId,_this.quoteId,_this.disputeId,_this.studio,_this.checkedInAt,_this.shootQuestionAt,_this.shootQuestionUntil,_this.shootDeniedAt,_this.passCode4,_this.groupId,_this.entry,_this.refundAccountNeeded,_this.checkout,_this.payableUntil,const DeepCollectionEquality().hash(_this.backups),_this.forwardCount,_this.version,_this.createdAt,_this.updatedAt]);
}

@override
String toString() {
  final _this = this as Booking;
  return 'Booking(id: ${_this.id}, customerId: ${_this.customerId}, photographerId: ${_this.photographerId}, serviceId: ${_this.serviceId}, serviceSnapshot: ${_this.serviceSnapshot}, day: ${_this.day}, start: ${_this.start}, end: ${_this.end}, place: ${_this.place}, note: ${_this.note}, addons: ${_this.addons}, shares: ${_this.shares}, pickup: ${_this.pickup}, status: ${_this.status}, deposit: ${_this.deposit}, remaining: ${_this.remaining}, discountVnd: ${_this.discountVnd}, escrowStatus: ${_this.escrowStatus}, depositRefunded: ${_this.depositRefunded}, depositProvider: ${_this.depositProvider}, depositPaidAt: ${_this.depositPaidAt}, depositRefundedAt: ${_this.depositRefundedAt}, acceptDeadline: ${_this.acceptDeadline}, cancel: ${_this.cancel}, shotAt: ${_this.shotAt}, deliveredAt: ${_this.deliveredAt}, approvedAt: ${_this.approvedAt}, checkUntil: ${_this.checkUntil}, autoApproveAt: ${_this.autoApproveAt}, autoApproveNoticeAt: ${_this.autoApproveNoticeAt}, samplesPurgeAfter: ${_this.samplesPurgeAfter}, deliveryRound: ${_this.deliveryRound}, deliveryDays: ${_this.deliveryDays}, deliveryCancel: ${_this.deliveryCancel}, revisionsIncluded: ${_this.revisionsIncluded}, revisionsUsed: ${_this.revisionsUsed}, revisionsGranted: ${_this.revisionsGranted}, extraRound: ${_this.extraRound}, samplesPurged: ${_this.samplesPurged}, completedAt: ${_this.completedAt}, reviewedAt: ${_this.reviewedAt}, chatId: ${_this.chatId}, spotId: ${_this.spotId}, spotScheduleId: ${_this.spotScheduleId}, slotOfferId: ${_this.slotOfferId}, source: ${_this.source}, jobId: ${_this.jobId}, quoteId: ${_this.quoteId}, disputeId: ${_this.disputeId}, studio: ${_this.studio}, checkedInAt: ${_this.checkedInAt}, shootQuestionAt: ${_this.shootQuestionAt}, shootQuestionUntil: ${_this.shootQuestionUntil}, shootDeniedAt: ${_this.shootDeniedAt}, passCode4: ${_this.passCode4}, groupId: ${_this.groupId}, entry: ${_this.entry}, refundAccountNeeded: ${_this.refundAccountNeeded}, checkout: ${_this.checkout}, payableUntil: ${_this.payableUntil}, backups: ${_this.backups}, forwardCount: ${_this.forwardCount}, version: ${_this.version}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $BookingCopyWith<$Res>  {
  factory $BookingCopyWith(Booking value, $Res Function(Booking) _then) = _$BookingCopyWithImpl;
@useResult
$Res call({
 String id, String customerId, String photographerId, String serviceId, BookingServiceSnapshot serviceSnapshot, String day, String start, String end, BookingPlace place, String? note, List<BookingAddonLine> addons, List<BookingPartyShare> shares, BookingPlace? pickup, BookingStatus status, int deposit, int remaining, int? discountVnd, EscrowStatus? escrowStatus, int? depositRefunded, String? depositProvider, DateTime? depositPaidAt, DateTime? depositRefundedAt, DateTime? acceptDeadline, BookingCancel? cancel, DateTime? shotAt, DateTime? deliveredAt, DateTime? approvedAt, DateTime? checkUntil, DateTime? autoApproveAt, DateTime? autoApproveNoticeAt, DateTime? samplesPurgeAfter, int deliveryRound, int deliveryDays, DeliveryCancel? deliveryCancel, int revisionsIncluded, int revisionsUsed, int revisionsGranted, ExtraRound? extraRound, bool samplesPurged, DateTime? completedAt, DateTime? reviewedAt, String? chatId, String? spotId, String? spotScheduleId, String? slotOfferId, String? source, String? jobId, String? quoteId, String? disputeId, StudioBookingInfo? studio, DateTime? checkedInAt, DateTime? shootQuestionAt, DateTime? shootQuestionUntil, DateTime? shootDeniedAt, String? passCode4, String? groupId,@JsonKey(includeFromJson: false, includeToJson: false) BookingEntry? entry, bool refundAccountNeeded,@JsonKey(includeFromJson: false, includeToJson: false) BookingCheckout? checkout, DateTime? payableUntil, List<BookingBackup> backups, int forwardCount, int version, DateTime createdAt, DateTime updatedAt
});


$BookingServiceSnapshotCopyWith<$Res> get serviceSnapshot;$BookingPlaceCopyWith<$Res> get place;$BookingPlaceCopyWith<$Res>? get pickup;$BookingCancelCopyWith<$Res>? get cancel;$DeliveryCancelCopyWith<$Res>? get deliveryCancel;$ExtraRoundCopyWith<$Res>? get extraRound;$StudioBookingInfoCopyWith<$Res>? get studio;$BookingEntryCopyWith<$Res>? get entry;

}
/// @nodoc
class _$BookingCopyWithImpl<$Res>
    implements $BookingCopyWith<$Res> {
  _$BookingCopyWithImpl(this._self, this._then);

  final Booking _self;
  final $Res Function(Booking) _then;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? customerId = null,Object? photographerId = null,Object? serviceId = null,Object? serviceSnapshot = null,Object? day = null,Object? start = null,Object? end = null,Object? place = null,Object? note = freezed,Object? addons = null,Object? shares = null,Object? pickup = freezed,Object? status = null,Object? deposit = null,Object? remaining = null,Object? discountVnd = freezed,Object? escrowStatus = freezed,Object? depositRefunded = freezed,Object? depositProvider = freezed,Object? depositPaidAt = freezed,Object? depositRefundedAt = freezed,Object? acceptDeadline = freezed,Object? cancel = freezed,Object? shotAt = freezed,Object? deliveredAt = freezed,Object? approvedAt = freezed,Object? checkUntil = freezed,Object? autoApproveAt = freezed,Object? autoApproveNoticeAt = freezed,Object? samplesPurgeAfter = freezed,Object? deliveryRound = null,Object? deliveryDays = null,Object? deliveryCancel = freezed,Object? revisionsIncluded = null,Object? revisionsUsed = null,Object? revisionsGranted = null,Object? extraRound = freezed,Object? samplesPurged = null,Object? completedAt = freezed,Object? reviewedAt = freezed,Object? chatId = freezed,Object? spotId = freezed,Object? spotScheduleId = freezed,Object? slotOfferId = freezed,Object? source = freezed,Object? jobId = freezed,Object? quoteId = freezed,Object? disputeId = freezed,Object? studio = freezed,Object? checkedInAt = freezed,Object? shootQuestionAt = freezed,Object? shootQuestionUntil = freezed,Object? shootDeniedAt = freezed,Object? passCode4 = freezed,Object? groupId = freezed,Object? entry = freezed,Object? refundAccountNeeded = null,Object? checkout = freezed,Object? payableUntil = freezed,Object? backups = null,Object? forwardCount = null,Object? version = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(Booking(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,customerId: null == customerId ? _self.customerId : customerId // ignore: cast_nullable_to_non_nullable
as String,photographerId: null == photographerId ? _self.photographerId : photographerId // ignore: cast_nullable_to_non_nullable
as String,serviceId: null == serviceId ? _self.serviceId : serviceId // ignore: cast_nullable_to_non_nullable
as String,serviceSnapshot: null == serviceSnapshot ? _self.serviceSnapshot : serviceSnapshot // ignore: cast_nullable_to_non_nullable
as BookingServiceSnapshot,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as String,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as String,place: null == place ? _self.place : place // ignore: cast_nullable_to_non_nullable
as BookingPlace,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,addons: null == addons ? _self.addons : addons // ignore: cast_nullable_to_non_nullable
as List<BookingAddonLine>,shares: null == shares ? _self.shares : shares // ignore: cast_nullable_to_non_nullable
as List<BookingPartyShare>,pickup: freezed == pickup ? _self.pickup : pickup // ignore: cast_nullable_to_non_nullable
as BookingPlace?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,deposit: null == deposit ? _self.deposit : deposit // ignore: cast_nullable_to_non_nullable
as int,remaining: null == remaining ? _self.remaining : remaining // ignore: cast_nullable_to_non_nullable
as int,discountVnd: freezed == discountVnd ? _self.discountVnd : discountVnd // ignore: cast_nullable_to_non_nullable
as int?,escrowStatus: freezed == escrowStatus ? _self.escrowStatus : escrowStatus // ignore: cast_nullable_to_non_nullable
as EscrowStatus?,depositRefunded: freezed == depositRefunded ? _self.depositRefunded : depositRefunded // ignore: cast_nullable_to_non_nullable
as int?,depositProvider: freezed == depositProvider ? _self.depositProvider : depositProvider // ignore: cast_nullable_to_non_nullable
as String?,depositPaidAt: freezed == depositPaidAt ? _self.depositPaidAt : depositPaidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,depositRefundedAt: freezed == depositRefundedAt ? _self.depositRefundedAt : depositRefundedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,acceptDeadline: freezed == acceptDeadline ? _self.acceptDeadline : acceptDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,cancel: freezed == cancel ? _self.cancel : cancel // ignore: cast_nullable_to_non_nullable
as BookingCancel?,shotAt: freezed == shotAt ? _self.shotAt : shotAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deliveredAt: freezed == deliveredAt ? _self.deliveredAt : deliveredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,approvedAt: freezed == approvedAt ? _self.approvedAt : approvedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,checkUntil: freezed == checkUntil ? _self.checkUntil : checkUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,autoApproveAt: freezed == autoApproveAt ? _self.autoApproveAt : autoApproveAt // ignore: cast_nullable_to_non_nullable
as DateTime?,autoApproveNoticeAt: freezed == autoApproveNoticeAt ? _self.autoApproveNoticeAt : autoApproveNoticeAt // ignore: cast_nullable_to_non_nullable
as DateTime?,samplesPurgeAfter: freezed == samplesPurgeAfter ? _self.samplesPurgeAfter : samplesPurgeAfter // ignore: cast_nullable_to_non_nullable
as DateTime?,deliveryRound: null == deliveryRound ? _self.deliveryRound : deliveryRound // ignore: cast_nullable_to_non_nullable
as int,deliveryDays: null == deliveryDays ? _self.deliveryDays : deliveryDays // ignore: cast_nullable_to_non_nullable
as int,deliveryCancel: freezed == deliveryCancel ? _self.deliveryCancel : deliveryCancel // ignore: cast_nullable_to_non_nullable
as DeliveryCancel?,revisionsIncluded: null == revisionsIncluded ? _self.revisionsIncluded : revisionsIncluded // ignore: cast_nullable_to_non_nullable
as int,revisionsUsed: null == revisionsUsed ? _self.revisionsUsed : revisionsUsed // ignore: cast_nullable_to_non_nullable
as int,revisionsGranted: null == revisionsGranted ? _self.revisionsGranted : revisionsGranted // ignore: cast_nullable_to_non_nullable
as int,extraRound: freezed == extraRound ? _self.extraRound : extraRound // ignore: cast_nullable_to_non_nullable
as ExtraRound?,samplesPurged: null == samplesPurged ? _self.samplesPurged : samplesPurged // ignore: cast_nullable_to_non_nullable
as bool,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,chatId: freezed == chatId ? _self.chatId : chatId // ignore: cast_nullable_to_non_nullable
as String?,spotId: freezed == spotId ? _self.spotId : spotId // ignore: cast_nullable_to_non_nullable
as String?,spotScheduleId: freezed == spotScheduleId ? _self.spotScheduleId : spotScheduleId // ignore: cast_nullable_to_non_nullable
as String?,slotOfferId: freezed == slotOfferId ? _self.slotOfferId : slotOfferId // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,jobId: freezed == jobId ? _self.jobId : jobId // ignore: cast_nullable_to_non_nullable
as String?,quoteId: freezed == quoteId ? _self.quoteId : quoteId // ignore: cast_nullable_to_non_nullable
as String?,disputeId: freezed == disputeId ? _self.disputeId : disputeId // ignore: cast_nullable_to_non_nullable
as String?,studio: freezed == studio ? _self.studio : studio // ignore: cast_nullable_to_non_nullable
as StudioBookingInfo?,checkedInAt: freezed == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,shootQuestionAt: freezed == shootQuestionAt ? _self.shootQuestionAt : shootQuestionAt // ignore: cast_nullable_to_non_nullable
as DateTime?,shootQuestionUntil: freezed == shootQuestionUntil ? _self.shootQuestionUntil : shootQuestionUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,shootDeniedAt: freezed == shootDeniedAt ? _self.shootDeniedAt : shootDeniedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,passCode4: freezed == passCode4 ? _self.passCode4 : passCode4 // ignore: cast_nullable_to_non_nullable
as String?,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,entry: freezed == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as BookingEntry?,refundAccountNeeded: null == refundAccountNeeded ? _self.refundAccountNeeded : refundAccountNeeded // ignore: cast_nullable_to_non_nullable
as bool,checkout: freezed == checkout ? _self.checkout : checkout // ignore: cast_nullable_to_non_nullable
as BookingCheckout?,payableUntil: freezed == payableUntil ? _self.payableUntil : payableUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,backups: null == backups ? _self.backups : backups // ignore: cast_nullable_to_non_nullable
as List<BookingBackup>,forwardCount: null == forwardCount ? _self.forwardCount : forwardCount // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingServiceSnapshotCopyWith<$Res> get serviceSnapshot {
  
  return $BookingServiceSnapshotCopyWith<$Res>(_self.serviceSnapshot, (value) {
    return _then(_self.copyWith(serviceSnapshot: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingPlaceCopyWith<$Res> get place {
  
  return $BookingPlaceCopyWith<$Res>(_self.place, (value) {
    return _then(_self.copyWith(place: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingPlaceCopyWith<$Res>? get pickup {
    if (_self.pickup == null) {
    return null;
  }

  return $BookingPlaceCopyWith<$Res>(_self.pickup!, (value) {
    return _then(_self.copyWith(pickup: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingCancelCopyWith<$Res>? get cancel {
    if (_self.cancel == null) {
    return null;
  }

  return $BookingCancelCopyWith<$Res>(_self.cancel!, (value) {
    return _then(_self.copyWith(cancel: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeliveryCancelCopyWith<$Res>? get deliveryCancel {
    if (_self.deliveryCancel == null) {
    return null;
  }

  return $DeliveryCancelCopyWith<$Res>(_self.deliveryCancel!, (value) {
    return _then(_self.copyWith(deliveryCancel: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ExtraRoundCopyWith<$Res>? get extraRound {
    if (_self.extraRound == null) {
    return null;
  }

  return $ExtraRoundCopyWith<$Res>(_self.extraRound!, (value) {
    return _then(_self.copyWith(extraRound: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StudioBookingInfoCopyWith<$Res>? get studio {
    if (_self.studio == null) {
    return null;
  }

  return $StudioBookingInfoCopyWith<$Res>(_self.studio!, (value) {
    return _then(_self.copyWith(studio: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingEntryCopyWith<$Res>? get entry {
    if (_self.entry == null) {
    return null;
  }

  return $BookingEntryCopyWith<$Res>(_self.entry!, (value) {
    return _then(_self.copyWith(entry: value));
  });
}
}


/// Adds pattern-matching-related methods to [Booking].
extension BookingPatterns on Booking {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Booking value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Booking value)  $default,){
final _that = this;
switch (_that) {
case _Booking():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Booking value)?  $default,){
final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String customerId,  String photographerId,  String serviceId,  BookingServiceSnapshot serviceSnapshot,  String day,  String start,  String end,  BookingPlace place,  String? note,  List<BookingAddonLine> addons,  List<BookingPartyShare> shares,  BookingPlace? pickup,  BookingStatus status,  int deposit,  int remaining,  int? discountVnd,  EscrowStatus? escrowStatus,  int? depositRefunded,  String? depositProvider,  DateTime? depositPaidAt,  DateTime? depositRefundedAt,  DateTime? acceptDeadline,  BookingCancel? cancel,  DateTime? shotAt,  DateTime? deliveredAt,  DateTime? approvedAt,  DateTime? checkUntil,  DateTime? autoApproveAt,  DateTime? autoApproveNoticeAt,  DateTime? samplesPurgeAfter,  int deliveryRound,  int deliveryDays,  DeliveryCancel? deliveryCancel,  int revisionsIncluded,  int revisionsUsed,  int revisionsGranted,  ExtraRound? extraRound,  bool samplesPurged,  DateTime? completedAt,  DateTime? reviewedAt,  String? chatId,  String? spotId,  String? spotScheduleId,  String? slotOfferId,  String? source,  String? jobId,  String? quoteId,  String? disputeId,  StudioBookingInfo? studio,  DateTime? checkedInAt,  DateTime? shootQuestionAt,  DateTime? shootQuestionUntil,  DateTime? shootDeniedAt,  String? passCode4,  String? groupId, @JsonKey(includeFromJson: false, includeToJson: false)  BookingEntry? entry,  bool refundAccountNeeded, @JsonKey(includeFromJson: false, includeToJson: false)  BookingCheckout? checkout,  DateTime? payableUntil,  List<BookingBackup> backups,  int forwardCount,  int version,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that.id,_that.customerId,_that.photographerId,_that.serviceId,_that.serviceSnapshot,_that.day,_that.start,_that.end,_that.place,_that.note,_that.addons,_that.shares,_that.pickup,_that.status,_that.deposit,_that.remaining,_that.discountVnd,_that.escrowStatus,_that.depositRefunded,_that.depositProvider,_that.depositPaidAt,_that.depositRefundedAt,_that.acceptDeadline,_that.cancel,_that.shotAt,_that.deliveredAt,_that.approvedAt,_that.checkUntil,_that.autoApproveAt,_that.autoApproveNoticeAt,_that.samplesPurgeAfter,_that.deliveryRound,_that.deliveryDays,_that.deliveryCancel,_that.revisionsIncluded,_that.revisionsUsed,_that.revisionsGranted,_that.extraRound,_that.samplesPurged,_that.completedAt,_that.reviewedAt,_that.chatId,_that.spotId,_that.spotScheduleId,_that.slotOfferId,_that.source,_that.jobId,_that.quoteId,_that.disputeId,_that.studio,_that.checkedInAt,_that.shootQuestionAt,_that.shootQuestionUntil,_that.shootDeniedAt,_that.passCode4,_that.groupId,_that.entry,_that.refundAccountNeeded,_that.checkout,_that.payableUntil,_that.backups,_that.forwardCount,_that.version,_that.createdAt,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String customerId,  String photographerId,  String serviceId,  BookingServiceSnapshot serviceSnapshot,  String day,  String start,  String end,  BookingPlace place,  String? note,  List<BookingAddonLine> addons,  List<BookingPartyShare> shares,  BookingPlace? pickup,  BookingStatus status,  int deposit,  int remaining,  int? discountVnd,  EscrowStatus? escrowStatus,  int? depositRefunded,  String? depositProvider,  DateTime? depositPaidAt,  DateTime? depositRefundedAt,  DateTime? acceptDeadline,  BookingCancel? cancel,  DateTime? shotAt,  DateTime? deliveredAt,  DateTime? approvedAt,  DateTime? checkUntil,  DateTime? autoApproveAt,  DateTime? autoApproveNoticeAt,  DateTime? samplesPurgeAfter,  int deliveryRound,  int deliveryDays,  DeliveryCancel? deliveryCancel,  int revisionsIncluded,  int revisionsUsed,  int revisionsGranted,  ExtraRound? extraRound,  bool samplesPurged,  DateTime? completedAt,  DateTime? reviewedAt,  String? chatId,  String? spotId,  String? spotScheduleId,  String? slotOfferId,  String? source,  String? jobId,  String? quoteId,  String? disputeId,  StudioBookingInfo? studio,  DateTime? checkedInAt,  DateTime? shootQuestionAt,  DateTime? shootQuestionUntil,  DateTime? shootDeniedAt,  String? passCode4,  String? groupId, @JsonKey(includeFromJson: false, includeToJson: false)  BookingEntry? entry,  bool refundAccountNeeded, @JsonKey(includeFromJson: false, includeToJson: false)  BookingCheckout? checkout,  DateTime? payableUntil,  List<BookingBackup> backups,  int forwardCount,  int version,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _Booking():
return $default(_that.id,_that.customerId,_that.photographerId,_that.serviceId,_that.serviceSnapshot,_that.day,_that.start,_that.end,_that.place,_that.note,_that.addons,_that.shares,_that.pickup,_that.status,_that.deposit,_that.remaining,_that.discountVnd,_that.escrowStatus,_that.depositRefunded,_that.depositProvider,_that.depositPaidAt,_that.depositRefundedAt,_that.acceptDeadline,_that.cancel,_that.shotAt,_that.deliveredAt,_that.approvedAt,_that.checkUntil,_that.autoApproveAt,_that.autoApproveNoticeAt,_that.samplesPurgeAfter,_that.deliveryRound,_that.deliveryDays,_that.deliveryCancel,_that.revisionsIncluded,_that.revisionsUsed,_that.revisionsGranted,_that.extraRound,_that.samplesPurged,_that.completedAt,_that.reviewedAt,_that.chatId,_that.spotId,_that.spotScheduleId,_that.slotOfferId,_that.source,_that.jobId,_that.quoteId,_that.disputeId,_that.studio,_that.checkedInAt,_that.shootQuestionAt,_that.shootQuestionUntil,_that.shootDeniedAt,_that.passCode4,_that.groupId,_that.entry,_that.refundAccountNeeded,_that.checkout,_that.payableUntil,_that.backups,_that.forwardCount,_that.version,_that.createdAt,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String customerId,  String photographerId,  String serviceId,  BookingServiceSnapshot serviceSnapshot,  String day,  String start,  String end,  BookingPlace place,  String? note,  List<BookingAddonLine> addons,  List<BookingPartyShare> shares,  BookingPlace? pickup,  BookingStatus status,  int deposit,  int remaining,  int? discountVnd,  EscrowStatus? escrowStatus,  int? depositRefunded,  String? depositProvider,  DateTime? depositPaidAt,  DateTime? depositRefundedAt,  DateTime? acceptDeadline,  BookingCancel? cancel,  DateTime? shotAt,  DateTime? deliveredAt,  DateTime? approvedAt,  DateTime? checkUntil,  DateTime? autoApproveAt,  DateTime? autoApproveNoticeAt,  DateTime? samplesPurgeAfter,  int deliveryRound,  int deliveryDays,  DeliveryCancel? deliveryCancel,  int revisionsIncluded,  int revisionsUsed,  int revisionsGranted,  ExtraRound? extraRound,  bool samplesPurged,  DateTime? completedAt,  DateTime? reviewedAt,  String? chatId,  String? spotId,  String? spotScheduleId,  String? slotOfferId,  String? source,  String? jobId,  String? quoteId,  String? disputeId,  StudioBookingInfo? studio,  DateTime? checkedInAt,  DateTime? shootQuestionAt,  DateTime? shootQuestionUntil,  DateTime? shootDeniedAt,  String? passCode4,  String? groupId, @JsonKey(includeFromJson: false, includeToJson: false)  BookingEntry? entry,  bool refundAccountNeeded, @JsonKey(includeFromJson: false, includeToJson: false)  BookingCheckout? checkout,  DateTime? payableUntil,  List<BookingBackup> backups,  int forwardCount,  int version,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that.id,_that.customerId,_that.photographerId,_that.serviceId,_that.serviceSnapshot,_that.day,_that.start,_that.end,_that.place,_that.note,_that.addons,_that.shares,_that.pickup,_that.status,_that.deposit,_that.remaining,_that.discountVnd,_that.escrowStatus,_that.depositRefunded,_that.depositProvider,_that.depositPaidAt,_that.depositRefundedAt,_that.acceptDeadline,_that.cancel,_that.shotAt,_that.deliveredAt,_that.approvedAt,_that.checkUntil,_that.autoApproveAt,_that.autoApproveNoticeAt,_that.samplesPurgeAfter,_that.deliveryRound,_that.deliveryDays,_that.deliveryCancel,_that.revisionsIncluded,_that.revisionsUsed,_that.revisionsGranted,_that.extraRound,_that.samplesPurged,_that.completedAt,_that.reviewedAt,_that.chatId,_that.spotId,_that.spotScheduleId,_that.slotOfferId,_that.source,_that.jobId,_that.quoteId,_that.disputeId,_that.studio,_that.checkedInAt,_that.shootQuestionAt,_that.shootQuestionUntil,_that.shootDeniedAt,_that.passCode4,_that.groupId,_that.entry,_that.refundAccountNeeded,_that.checkout,_that.payableUntil,_that.backups,_that.forwardCount,_that.version,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Booking extends Booking {
  const _Booking({required this.id, required this.customerId, required this.photographerId, required this.serviceId, required this.serviceSnapshot, required this.day, required this.start, required this.end, required this.place, this.note,  List<BookingAddonLine> addons = const <BookingAddonLine>[],  List<BookingPartyShare> shares = const <BookingPartyShare>[], this.pickup, required this.status, required this.deposit, required this.remaining, this.discountVnd, this.escrowStatus, this.depositRefunded, this.depositProvider, this.depositPaidAt, this.depositRefundedAt, this.acceptDeadline, this.cancel, this.shotAt, this.deliveredAt, this.approvedAt, this.checkUntil, this.autoApproveAt, this.autoApproveNoticeAt, this.samplesPurgeAfter, this.deliveryRound = 0, this.deliveryDays = 7, this.deliveryCancel, this.revisionsIncluded = 1, this.revisionsUsed = 0, this.revisionsGranted = 0, this.extraRound, this.samplesPurged = false, this.completedAt, this.reviewedAt, this.chatId, this.spotId, this.spotScheduleId, this.slotOfferId, this.source, this.jobId, this.quoteId, this.disputeId, this.studio, this.checkedInAt, this.shootQuestionAt, this.shootQuestionUntil, this.shootDeniedAt, this.passCode4, this.groupId, @JsonKey(includeFromJson: false, includeToJson: false) this.entry, this.refundAccountNeeded = false, @JsonKey(includeFromJson: false, includeToJson: false) this.checkout, this.payableUntil,  List<BookingBackup> backups = const <BookingBackup>[], this.forwardCount = 0, this.version = 1, required this.createdAt, required this.updatedAt}): _addons = addons,_shares = shares,_backups = backups,super._();
  factory _Booking.fromJson(Map<String, dynamic> json) => _$BookingFromJson(json);

@override final  String id;
@override final  String customerId;
@override final  String photographerId;
@override final  String serviceId;
@override final  BookingServiceSnapshot serviceSnapshot;
@override final  String day;
@override final  String start;
@override final  String end;
@override final  BookingPlace place;
@override final  String? note;
/// Add-on snapshot lines (S04.03, S05.02); empty on old bookings.
 final  List<BookingAddonLine> _addons;
/// Add-on snapshot lines (S04.03, S05.02); empty on old bookings.
@override@JsonKey() List<BookingAddonLine> get addons {
  if (_addons is EqualUnmodifiableListView) return _addons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_addons);
}

/// Per-party revenue shares (photographer + partners); empty on old bookings.
 final  List<BookingPartyShare> _shares;
/// Per-party revenue shares (photographer + partners); empty on old bookings.
@override@JsonKey() List<BookingPartyShare> get shares {
  if (_shares is EqualUnmodifiableListView) return _shares;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_shares);
}

/// Pick-up address, only with a `transport` add-on; two parties read it.
@override final  BookingPlace? pickup;
@override final  BookingStatus status;
@override final  int deposit;
@override final  int remaining;
/// be#202: the platform fee a spot contribution reward takes off
/// [deposit]: a preview on a draft, the payment's own afterwards; null
/// without one. Shown to the customer only, never on a provider's view.
@override final  int? discountVnd;
@override final  EscrowStatus? escrowStatus;
@override final  int? depositRefunded;
@override final  String? depositProvider;
@override final  DateTime? depositPaidAt;
@override final  DateTime? depositRefundedAt;
@override final  DateTime? acceptDeadline;
@override final  BookingCancel? cancel;
@override final  DateTime? shotAt;
@override final  DateTime? deliveredAt;
@override final  DateTime? approvedAt;
@override final  DateTime? checkUntil;
@override final  DateTime? autoApproveAt;
@override final  DateTime? autoApproveNoticeAt;
@override final  DateTime? samplesPurgeAfter;
@override@JsonKey() final  int deliveryRound;
@override@JsonKey() final  int deliveryDays;
@override final  DeliveryCancel? deliveryCancel;
@override@JsonKey() final  int revisionsIncluded;
@override@JsonKey() final  int revisionsUsed;
@override@JsonKey() final  int revisionsGranted;
@override final  ExtraRound? extraRound;
@override@JsonKey() final  bool samplesPurged;
@override final  DateTime? completedAt;
@override final  DateTime? reviewedAt;
@override final  String? chatId;
@override final  String? spotId;
@override final  String? spotScheduleId;
@override final  String? slotOfferId;
@override final  String? source;
@override final  String? jobId;
@override final  String? quoteId;
/// The open or resolved dispute of this booking (S18, server mirror).
@override final  String? disputeId;
/// The studio part (#136); null for an individual booking.
@override final  StudioBookingInfo? studio;
/// S30: the photographer's scan (`upcoming → shooting`).
@override final  DateTime? checkedInAt;
/// S30 "Buổi chụp có diễn ra không?": asked at, answer by, answered no.
@override final  DateTime? shootQuestionAt;
@override final  DateTime? shootQuestionUntil;
@override final  DateTime? shootDeniedAt;
/// The last 4 random characters of the pass (the code itself is in
/// `private/pass`, customer only); null without a pass.
@override final  String? passCode4;
/// The group payment that pays the booking with its tickets.
@override final  String? groupId;
/// Entry tickets bought with the booking. Not part of the JSON form.
@override@JsonKey(includeFromJson: false, includeToJson: false) final  BookingEntry? entry;
/// A policy refund waits for the customer to choose the account it goes
/// to (S22.04; server mirror, #141). S05.02 shows the refund card.
@override@JsonKey() final  bool refundAccountNeeded;
/// What S04.04 pays: mirror of `bookings/{id}.checkout`, set while a draft
/// waits for its payment. Not part of the JSON form.
@override@JsonKey(includeFromJson: false, includeToJson: false) final  BookingCheckout? checkout;
/// Until when the draft can still be paid (API only).
@override final  DateTime? payableUntil;
/// #430: the backups still to try, in order (customer only; [] without).
 final  List<BookingBackup> _backups;
/// #430: the backups still to try, in order (customer only; [] without).
@override@JsonKey() List<BookingBackup> get backups {
  if (_backups is EqualUnmodifiableListView) return _backups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_backups);
}

/// #430: how many times the request moved to a backup photographer.
@override@JsonKey() final  int forwardCount;
@override@JsonKey() final  int version;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingCopyWith<_Booking> get copyWith => __$BookingCopyWithImpl<_Booking>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Booking&&(identical(other.id, id) || other.id == id)&&(identical(other.customerId, customerId) || other.customerId == customerId)&&(identical(other.photographerId, photographerId) || other.photographerId == photographerId)&&(identical(other.serviceId, serviceId) || other.serviceId == serviceId)&&(identical(other.serviceSnapshot, serviceSnapshot) || other.serviceSnapshot == serviceSnapshot)&&(identical(other.day, day) || other.day == day)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.place, place) || other.place == place)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.addons, _addons)&&const DeepCollectionEquality().equals(other.shares, _shares)&&(identical(other.pickup, pickup) || other.pickup == pickup)&&(identical(other.status, status) || other.status == status)&&(identical(other.deposit, deposit) || other.deposit == deposit)&&(identical(other.remaining, remaining) || other.remaining == remaining)&&(identical(other.discountVnd, discountVnd) || other.discountVnd == discountVnd)&&(identical(other.escrowStatus, escrowStatus) || other.escrowStatus == escrowStatus)&&(identical(other.depositRefunded, depositRefunded) || other.depositRefunded == depositRefunded)&&(identical(other.depositProvider, depositProvider) || other.depositProvider == depositProvider)&&(identical(other.depositPaidAt, depositPaidAt) || other.depositPaidAt == depositPaidAt)&&(identical(other.depositRefundedAt, depositRefundedAt) || other.depositRefundedAt == depositRefundedAt)&&(identical(other.acceptDeadline, acceptDeadline) || other.acceptDeadline == acceptDeadline)&&(identical(other.cancel, cancel) || other.cancel == cancel)&&(identical(other.shotAt, shotAt) || other.shotAt == shotAt)&&(identical(other.deliveredAt, deliveredAt) || other.deliveredAt == deliveredAt)&&(identical(other.approvedAt, approvedAt) || other.approvedAt == approvedAt)&&(identical(other.checkUntil, checkUntil) || other.checkUntil == checkUntil)&&(identical(other.autoApproveAt, autoApproveAt) || other.autoApproveAt == autoApproveAt)&&(identical(other.autoApproveNoticeAt, autoApproveNoticeAt) || other.autoApproveNoticeAt == autoApproveNoticeAt)&&(identical(other.samplesPurgeAfter, samplesPurgeAfter) || other.samplesPurgeAfter == samplesPurgeAfter)&&(identical(other.deliveryRound, deliveryRound) || other.deliveryRound == deliveryRound)&&(identical(other.deliveryDays, deliveryDays) || other.deliveryDays == deliveryDays)&&(identical(other.deliveryCancel, deliveryCancel) || other.deliveryCancel == deliveryCancel)&&(identical(other.revisionsIncluded, revisionsIncluded) || other.revisionsIncluded == revisionsIncluded)&&(identical(other.revisionsUsed, revisionsUsed) || other.revisionsUsed == revisionsUsed)&&(identical(other.revisionsGranted, revisionsGranted) || other.revisionsGranted == revisionsGranted)&&(identical(other.extraRound, extraRound) || other.extraRound == extraRound)&&(identical(other.samplesPurged, samplesPurged) || other.samplesPurged == samplesPurged)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.reviewedAt, reviewedAt) || other.reviewedAt == reviewedAt)&&(identical(other.chatId, chatId) || other.chatId == chatId)&&(identical(other.spotId, spotId) || other.spotId == spotId)&&(identical(other.spotScheduleId, spotScheduleId) || other.spotScheduleId == spotScheduleId)&&(identical(other.slotOfferId, slotOfferId) || other.slotOfferId == slotOfferId)&&(identical(other.source, source) || other.source == source)&&(identical(other.jobId, jobId) || other.jobId == jobId)&&(identical(other.quoteId, quoteId) || other.quoteId == quoteId)&&(identical(other.disputeId, disputeId) || other.disputeId == disputeId)&&(identical(other.studio, studio) || other.studio == studio)&&(identical(other.checkedInAt, checkedInAt) || other.checkedInAt == checkedInAt)&&(identical(other.shootQuestionAt, shootQuestionAt) || other.shootQuestionAt == shootQuestionAt)&&(identical(other.shootQuestionUntil, shootQuestionUntil) || other.shootQuestionUntil == shootQuestionUntil)&&(identical(other.shootDeniedAt, shootDeniedAt) || other.shootDeniedAt == shootDeniedAt)&&(identical(other.passCode4, passCode4) || other.passCode4 == passCode4)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.entry, entry) || other.entry == entry)&&(identical(other.refundAccountNeeded, refundAccountNeeded) || other.refundAccountNeeded == refundAccountNeeded)&&(identical(other.checkout, checkout) || other.checkout == checkout)&&(identical(other.payableUntil, payableUntil) || other.payableUntil == payableUntil)&&const DeepCollectionEquality().equals(other.backups, _backups)&&(identical(other.forwardCount, forwardCount) || other.forwardCount == forwardCount)&&(identical(other.version, version) || other.version == version)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,customerId,photographerId,serviceId,serviceSnapshot,day,start,end,place,note,const DeepCollectionEquality().hash(_addons),const DeepCollectionEquality().hash(_shares),pickup,status,deposit,remaining,discountVnd,escrowStatus,depositRefunded,depositProvider,depositPaidAt,depositRefundedAt,acceptDeadline,cancel,shotAt,deliveredAt,approvedAt,checkUntil,autoApproveAt,autoApproveNoticeAt,samplesPurgeAfter,deliveryRound,deliveryDays,deliveryCancel,revisionsIncluded,revisionsUsed,revisionsGranted,extraRound,samplesPurged,completedAt,reviewedAt,chatId,spotId,spotScheduleId,slotOfferId,source,jobId,quoteId,disputeId,studio,checkedInAt,shootQuestionAt,shootQuestionUntil,shootDeniedAt,passCode4,groupId,entry,refundAccountNeeded,checkout,payableUntil,const DeepCollectionEquality().hash(_backups),forwardCount,version,createdAt,updatedAt]);
}

@override
String toString() {
    return 'Booking(id: $id, customerId: $customerId, photographerId: $photographerId, serviceId: $serviceId, serviceSnapshot: $serviceSnapshot, day: $day, start: $start, end: $end, place: $place, note: $note, addons: $addons, shares: $shares, pickup: $pickup, status: $status, deposit: $deposit, remaining: $remaining, discountVnd: $discountVnd, escrowStatus: $escrowStatus, depositRefunded: $depositRefunded, depositProvider: $depositProvider, depositPaidAt: $depositPaidAt, depositRefundedAt: $depositRefundedAt, acceptDeadline: $acceptDeadline, cancel: $cancel, shotAt: $shotAt, deliveredAt: $deliveredAt, approvedAt: $approvedAt, checkUntil: $checkUntil, autoApproveAt: $autoApproveAt, autoApproveNoticeAt: $autoApproveNoticeAt, samplesPurgeAfter: $samplesPurgeAfter, deliveryRound: $deliveryRound, deliveryDays: $deliveryDays, deliveryCancel: $deliveryCancel, revisionsIncluded: $revisionsIncluded, revisionsUsed: $revisionsUsed, revisionsGranted: $revisionsGranted, extraRound: $extraRound, samplesPurged: $samplesPurged, completedAt: $completedAt, reviewedAt: $reviewedAt, chatId: $chatId, spotId: $spotId, spotScheduleId: $spotScheduleId, slotOfferId: $slotOfferId, source: $source, jobId: $jobId, quoteId: $quoteId, disputeId: $disputeId, studio: $studio, checkedInAt: $checkedInAt, shootQuestionAt: $shootQuestionAt, shootQuestionUntil: $shootQuestionUntil, shootDeniedAt: $shootDeniedAt, passCode4: $passCode4, groupId: $groupId, entry: $entry, refundAccountNeeded: $refundAccountNeeded, checkout: $checkout, payableUntil: $payableUntil, backups: $backups, forwardCount: $forwardCount, version: $version, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$BookingCopyWith<$Res> implements $BookingCopyWith<$Res> {
  factory _$BookingCopyWith(_Booking value, $Res Function(_Booking) _then) = __$BookingCopyWithImpl;
@override @useResult
$Res call({
 String id, String customerId, String photographerId, String serviceId, BookingServiceSnapshot serviceSnapshot, String day, String start, String end, BookingPlace place, String? note, List<BookingAddonLine> addons, List<BookingPartyShare> shares, BookingPlace? pickup, BookingStatus status, int deposit, int remaining, int? discountVnd, EscrowStatus? escrowStatus, int? depositRefunded, String? depositProvider, DateTime? depositPaidAt, DateTime? depositRefundedAt, DateTime? acceptDeadline, BookingCancel? cancel, DateTime? shotAt, DateTime? deliveredAt, DateTime? approvedAt, DateTime? checkUntil, DateTime? autoApproveAt, DateTime? autoApproveNoticeAt, DateTime? samplesPurgeAfter, int deliveryRound, int deliveryDays, DeliveryCancel? deliveryCancel, int revisionsIncluded, int revisionsUsed, int revisionsGranted, ExtraRound? extraRound, bool samplesPurged, DateTime? completedAt, DateTime? reviewedAt, String? chatId, String? spotId, String? spotScheduleId, String? slotOfferId, String? source, String? jobId, String? quoteId, String? disputeId, StudioBookingInfo? studio, DateTime? checkedInAt, DateTime? shootQuestionAt, DateTime? shootQuestionUntil, DateTime? shootDeniedAt, String? passCode4, String? groupId,@JsonKey(includeFromJson: false, includeToJson: false) BookingEntry? entry, bool refundAccountNeeded,@JsonKey(includeFromJson: false, includeToJson: false) BookingCheckout? checkout, DateTime? payableUntil, List<BookingBackup> backups, int forwardCount, int version, DateTime createdAt, DateTime updatedAt
});


@override $BookingServiceSnapshotCopyWith<$Res> get serviceSnapshot;@override $BookingPlaceCopyWith<$Res> get place;@override $BookingPlaceCopyWith<$Res>? get pickup;@override $BookingCancelCopyWith<$Res>? get cancel;@override $DeliveryCancelCopyWith<$Res>? get deliveryCancel;@override $ExtraRoundCopyWith<$Res>? get extraRound;@override $StudioBookingInfoCopyWith<$Res>? get studio;@override $BookingEntryCopyWith<$Res>? get entry;

}
/// @nodoc
class __$BookingCopyWithImpl<$Res>
    implements _$BookingCopyWith<$Res> {
  __$BookingCopyWithImpl(this._self, this._then);

  final _Booking _self;
  final $Res Function(_Booking) _then;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? customerId = null,Object? photographerId = null,Object? serviceId = null,Object? serviceSnapshot = null,Object? day = null,Object? start = null,Object? end = null,Object? place = null,Object? note = freezed,Object? addons = null,Object? shares = null,Object? pickup = freezed,Object? status = null,Object? deposit = null,Object? remaining = null,Object? discountVnd = freezed,Object? escrowStatus = freezed,Object? depositRefunded = freezed,Object? depositProvider = freezed,Object? depositPaidAt = freezed,Object? depositRefundedAt = freezed,Object? acceptDeadline = freezed,Object? cancel = freezed,Object? shotAt = freezed,Object? deliveredAt = freezed,Object? approvedAt = freezed,Object? checkUntil = freezed,Object? autoApproveAt = freezed,Object? autoApproveNoticeAt = freezed,Object? samplesPurgeAfter = freezed,Object? deliveryRound = null,Object? deliveryDays = null,Object? deliveryCancel = freezed,Object? revisionsIncluded = null,Object? revisionsUsed = null,Object? revisionsGranted = null,Object? extraRound = freezed,Object? samplesPurged = null,Object? completedAt = freezed,Object? reviewedAt = freezed,Object? chatId = freezed,Object? spotId = freezed,Object? spotScheduleId = freezed,Object? slotOfferId = freezed,Object? source = freezed,Object? jobId = freezed,Object? quoteId = freezed,Object? disputeId = freezed,Object? studio = freezed,Object? checkedInAt = freezed,Object? shootQuestionAt = freezed,Object? shootQuestionUntil = freezed,Object? shootDeniedAt = freezed,Object? passCode4 = freezed,Object? groupId = freezed,Object? entry = freezed,Object? refundAccountNeeded = null,Object? checkout = freezed,Object? payableUntil = freezed,Object? backups = null,Object? forwardCount = null,Object? version = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_Booking(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,customerId: null == customerId ? _self.customerId : customerId // ignore: cast_nullable_to_non_nullable
as String,photographerId: null == photographerId ? _self.photographerId : photographerId // ignore: cast_nullable_to_non_nullable
as String,serviceId: null == serviceId ? _self.serviceId : serviceId // ignore: cast_nullable_to_non_nullable
as String,serviceSnapshot: null == serviceSnapshot ? _self.serviceSnapshot : serviceSnapshot // ignore: cast_nullable_to_non_nullable
as BookingServiceSnapshot,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as String,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as String,place: null == place ? _self.place : place // ignore: cast_nullable_to_non_nullable
as BookingPlace,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,addons: null == addons ? _self._addons : addons // ignore: cast_nullable_to_non_nullable
as List<BookingAddonLine>,shares: null == shares ? _self._shares : shares // ignore: cast_nullable_to_non_nullable
as List<BookingPartyShare>,pickup: freezed == pickup ? _self.pickup : pickup // ignore: cast_nullable_to_non_nullable
as BookingPlace?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,deposit: null == deposit ? _self.deposit : deposit // ignore: cast_nullable_to_non_nullable
as int,remaining: null == remaining ? _self.remaining : remaining // ignore: cast_nullable_to_non_nullable
as int,discountVnd: freezed == discountVnd ? _self.discountVnd : discountVnd // ignore: cast_nullable_to_non_nullable
as int?,escrowStatus: freezed == escrowStatus ? _self.escrowStatus : escrowStatus // ignore: cast_nullable_to_non_nullable
as EscrowStatus?,depositRefunded: freezed == depositRefunded ? _self.depositRefunded : depositRefunded // ignore: cast_nullable_to_non_nullable
as int?,depositProvider: freezed == depositProvider ? _self.depositProvider : depositProvider // ignore: cast_nullable_to_non_nullable
as String?,depositPaidAt: freezed == depositPaidAt ? _self.depositPaidAt : depositPaidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,depositRefundedAt: freezed == depositRefundedAt ? _self.depositRefundedAt : depositRefundedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,acceptDeadline: freezed == acceptDeadline ? _self.acceptDeadline : acceptDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,cancel: freezed == cancel ? _self.cancel : cancel // ignore: cast_nullable_to_non_nullable
as BookingCancel?,shotAt: freezed == shotAt ? _self.shotAt : shotAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deliveredAt: freezed == deliveredAt ? _self.deliveredAt : deliveredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,approvedAt: freezed == approvedAt ? _self.approvedAt : approvedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,checkUntil: freezed == checkUntil ? _self.checkUntil : checkUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,autoApproveAt: freezed == autoApproveAt ? _self.autoApproveAt : autoApproveAt // ignore: cast_nullable_to_non_nullable
as DateTime?,autoApproveNoticeAt: freezed == autoApproveNoticeAt ? _self.autoApproveNoticeAt : autoApproveNoticeAt // ignore: cast_nullable_to_non_nullable
as DateTime?,samplesPurgeAfter: freezed == samplesPurgeAfter ? _self.samplesPurgeAfter : samplesPurgeAfter // ignore: cast_nullable_to_non_nullable
as DateTime?,deliveryRound: null == deliveryRound ? _self.deliveryRound : deliveryRound // ignore: cast_nullable_to_non_nullable
as int,deliveryDays: null == deliveryDays ? _self.deliveryDays : deliveryDays // ignore: cast_nullable_to_non_nullable
as int,deliveryCancel: freezed == deliveryCancel ? _self.deliveryCancel : deliveryCancel // ignore: cast_nullable_to_non_nullable
as DeliveryCancel?,revisionsIncluded: null == revisionsIncluded ? _self.revisionsIncluded : revisionsIncluded // ignore: cast_nullable_to_non_nullable
as int,revisionsUsed: null == revisionsUsed ? _self.revisionsUsed : revisionsUsed // ignore: cast_nullable_to_non_nullable
as int,revisionsGranted: null == revisionsGranted ? _self.revisionsGranted : revisionsGranted // ignore: cast_nullable_to_non_nullable
as int,extraRound: freezed == extraRound ? _self.extraRound : extraRound // ignore: cast_nullable_to_non_nullable
as ExtraRound?,samplesPurged: null == samplesPurged ? _self.samplesPurged : samplesPurged // ignore: cast_nullable_to_non_nullable
as bool,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,chatId: freezed == chatId ? _self.chatId : chatId // ignore: cast_nullable_to_non_nullable
as String?,spotId: freezed == spotId ? _self.spotId : spotId // ignore: cast_nullable_to_non_nullable
as String?,spotScheduleId: freezed == spotScheduleId ? _self.spotScheduleId : spotScheduleId // ignore: cast_nullable_to_non_nullable
as String?,slotOfferId: freezed == slotOfferId ? _self.slotOfferId : slotOfferId // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,jobId: freezed == jobId ? _self.jobId : jobId // ignore: cast_nullable_to_non_nullable
as String?,quoteId: freezed == quoteId ? _self.quoteId : quoteId // ignore: cast_nullable_to_non_nullable
as String?,disputeId: freezed == disputeId ? _self.disputeId : disputeId // ignore: cast_nullable_to_non_nullable
as String?,studio: freezed == studio ? _self.studio : studio // ignore: cast_nullable_to_non_nullable
as StudioBookingInfo?,checkedInAt: freezed == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,shootQuestionAt: freezed == shootQuestionAt ? _self.shootQuestionAt : shootQuestionAt // ignore: cast_nullable_to_non_nullable
as DateTime?,shootQuestionUntil: freezed == shootQuestionUntil ? _self.shootQuestionUntil : shootQuestionUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,shootDeniedAt: freezed == shootDeniedAt ? _self.shootDeniedAt : shootDeniedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,passCode4: freezed == passCode4 ? _self.passCode4 : passCode4 // ignore: cast_nullable_to_non_nullable
as String?,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,entry: freezed == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as BookingEntry?,refundAccountNeeded: null == refundAccountNeeded ? _self.refundAccountNeeded : refundAccountNeeded // ignore: cast_nullable_to_non_nullable
as bool,checkout: freezed == checkout ? _self.checkout : checkout // ignore: cast_nullable_to_non_nullable
as BookingCheckout?,payableUntil: freezed == payableUntil ? _self.payableUntil : payableUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,backups: null == backups ? _self._backups : backups // ignore: cast_nullable_to_non_nullable
as List<BookingBackup>,forwardCount: null == forwardCount ? _self.forwardCount : forwardCount // ignore: cast_nullable_to_non_nullable
as int,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingServiceSnapshotCopyWith<$Res> get serviceSnapshot {
  
  return $BookingServiceSnapshotCopyWith<$Res>(_self.serviceSnapshot, (value) {
    return _then(_self.copyWith(serviceSnapshot: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingPlaceCopyWith<$Res> get place {
  
  return $BookingPlaceCopyWith<$Res>(_self.place, (value) {
    return _then(_self.copyWith(place: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingPlaceCopyWith<$Res>? get pickup {
    if (_self.pickup == null) {
    return null;
  }

  return $BookingPlaceCopyWith<$Res>(_self.pickup!, (value) {
    return _then(_self.copyWith(pickup: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingCancelCopyWith<$Res>? get cancel {
    if (_self.cancel == null) {
    return null;
  }

  return $BookingCancelCopyWith<$Res>(_self.cancel!, (value) {
    return _then(_self.copyWith(cancel: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeliveryCancelCopyWith<$Res>? get deliveryCancel {
    if (_self.deliveryCancel == null) {
    return null;
  }

  return $DeliveryCancelCopyWith<$Res>(_self.deliveryCancel!, (value) {
    return _then(_self.copyWith(deliveryCancel: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ExtraRoundCopyWith<$Res>? get extraRound {
    if (_self.extraRound == null) {
    return null;
  }

  return $ExtraRoundCopyWith<$Res>(_self.extraRound!, (value) {
    return _then(_self.copyWith(extraRound: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StudioBookingInfoCopyWith<$Res>? get studio {
    if (_self.studio == null) {
    return null;
  }

  return $StudioBookingInfoCopyWith<$Res>(_self.studio!, (value) {
    return _then(_self.copyWith(studio: value));
  });
}/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingEntryCopyWith<$Res>? get entry {
    if (_self.entry == null) {
    return null;
  }

  return $BookingEntryCopyWith<$Res>(_self.entry!, (value) {
    return _then(_self.copyWith(entry: value));
  });
}
}

// dart format on
