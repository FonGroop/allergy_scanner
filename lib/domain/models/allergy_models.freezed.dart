// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'allergy_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Restriction {

 String get id; String get displayName; RestrictionKind get kind; List<String> get aliases; bool get exactMatchOnly;
/// Create a copy of Restriction
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestrictionCopyWith<Restriction> get copyWith => _$RestrictionCopyWithImpl<Restriction>(this as Restriction, _$identity);

  /// Serializes this Restriction to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Restriction&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.kind, kind) || other.kind == kind)&&const DeepCollectionEquality().equals(other.aliases, aliases)&&(identical(other.exactMatchOnly, exactMatchOnly) || other.exactMatchOnly == exactMatchOnly));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,displayName,kind,const DeepCollectionEquality().hash(aliases),exactMatchOnly);

@override
String toString() {
  return 'Restriction(id: $id, displayName: $displayName, kind: $kind, aliases: $aliases, exactMatchOnly: $exactMatchOnly)';
}


}

/// @nodoc
abstract mixin class $RestrictionCopyWith<$Res>  {
  factory $RestrictionCopyWith(Restriction value, $Res Function(Restriction) _then) = _$RestrictionCopyWithImpl;
@useResult
$Res call({
 String id, String displayName, RestrictionKind kind, List<String> aliases, bool exactMatchOnly
});




}
/// @nodoc
class _$RestrictionCopyWithImpl<$Res>
    implements $RestrictionCopyWith<$Res> {
  _$RestrictionCopyWithImpl(this._self, this._then);

  final Restriction _self;
  final $Res Function(Restriction) _then;

/// Create a copy of Restriction
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? displayName = null,Object? kind = null,Object? aliases = null,Object? exactMatchOnly = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RestrictionKind,aliases: null == aliases ? _self.aliases : aliases // ignore: cast_nullable_to_non_nullable
as List<String>,exactMatchOnly: null == exactMatchOnly ? _self.exactMatchOnly : exactMatchOnly // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Restriction].
extension RestrictionPatterns on Restriction {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Restriction value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Restriction() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Restriction value)  $default,){
final _that = this;
switch (_that) {
case _Restriction():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Restriction value)?  $default,){
final _that = this;
switch (_that) {
case _Restriction() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String displayName,  RestrictionKind kind,  List<String> aliases,  bool exactMatchOnly)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Restriction() when $default != null:
return $default(_that.id,_that.displayName,_that.kind,_that.aliases,_that.exactMatchOnly);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String displayName,  RestrictionKind kind,  List<String> aliases,  bool exactMatchOnly)  $default,) {final _that = this;
switch (_that) {
case _Restriction():
return $default(_that.id,_that.displayName,_that.kind,_that.aliases,_that.exactMatchOnly);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String displayName,  RestrictionKind kind,  List<String> aliases,  bool exactMatchOnly)?  $default,) {final _that = this;
switch (_that) {
case _Restriction() when $default != null:
return $default(_that.id,_that.displayName,_that.kind,_that.aliases,_that.exactMatchOnly);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Restriction implements Restriction {
  const _Restriction({required this.id, required this.displayName, required this.kind, final  List<String> aliases = const <String>[], this.exactMatchOnly = false}): _aliases = aliases;
  factory _Restriction.fromJson(Map<String, dynamic> json) => _$RestrictionFromJson(json);

@override final  String id;
@override final  String displayName;
@override final  RestrictionKind kind;
 final  List<String> _aliases;
@override@JsonKey() List<String> get aliases {
  if (_aliases is EqualUnmodifiableListView) return _aliases;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_aliases);
}

@override@JsonKey() final  bool exactMatchOnly;

/// Create a copy of Restriction
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestrictionCopyWith<_Restriction> get copyWith => __$RestrictionCopyWithImpl<_Restriction>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RestrictionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Restriction&&(identical(other.id, id) || other.id == id)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.kind, kind) || other.kind == kind)&&const DeepCollectionEquality().equals(other._aliases, _aliases)&&(identical(other.exactMatchOnly, exactMatchOnly) || other.exactMatchOnly == exactMatchOnly));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,displayName,kind,const DeepCollectionEquality().hash(_aliases),exactMatchOnly);

@override
String toString() {
  return 'Restriction(id: $id, displayName: $displayName, kind: $kind, aliases: $aliases, exactMatchOnly: $exactMatchOnly)';
}


}

/// @nodoc
abstract mixin class _$RestrictionCopyWith<$Res> implements $RestrictionCopyWith<$Res> {
  factory _$RestrictionCopyWith(_Restriction value, $Res Function(_Restriction) _then) = __$RestrictionCopyWithImpl;
@override @useResult
$Res call({
 String id, String displayName, RestrictionKind kind, List<String> aliases, bool exactMatchOnly
});




}
/// @nodoc
class __$RestrictionCopyWithImpl<$Res>
    implements _$RestrictionCopyWith<$Res> {
  __$RestrictionCopyWithImpl(this._self, this._then);

  final _Restriction _self;
  final $Res Function(_Restriction) _then;

/// Create a copy of Restriction
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? displayName = null,Object? kind = null,Object? aliases = null,Object? exactMatchOnly = null,}) {
  return _then(_Restriction(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RestrictionKind,aliases: null == aliases ? _self._aliases : aliases // ignore: cast_nullable_to_non_nullable
as List<String>,exactMatchOnly: null == exactMatchOnly ? _self.exactMatchOnly : exactMatchOnly // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SafetyProfile {

 String get id; ProfileSubjectType get subjectType; String get alias; List<Restriction> get restrictions; int get version; DateTime? get updatedAt;
/// Create a copy of SafetyProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SafetyProfileCopyWith<SafetyProfile> get copyWith => _$SafetyProfileCopyWithImpl<SafetyProfile>(this as SafetyProfile, _$identity);

  /// Serializes this SafetyProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SafetyProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.subjectType, subjectType) || other.subjectType == subjectType)&&(identical(other.alias, alias) || other.alias == alias)&&const DeepCollectionEquality().equals(other.restrictions, restrictions)&&(identical(other.version, version) || other.version == version)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,subjectType,alias,const DeepCollectionEquality().hash(restrictions),version,updatedAt);

@override
String toString() {
  return 'SafetyProfile(id: $id, subjectType: $subjectType, alias: $alias, restrictions: $restrictions, version: $version, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $SafetyProfileCopyWith<$Res>  {
  factory $SafetyProfileCopyWith(SafetyProfile value, $Res Function(SafetyProfile) _then) = _$SafetyProfileCopyWithImpl;
@useResult
$Res call({
 String id, ProfileSubjectType subjectType, String alias, List<Restriction> restrictions, int version, DateTime? updatedAt
});




}
/// @nodoc
class _$SafetyProfileCopyWithImpl<$Res>
    implements $SafetyProfileCopyWith<$Res> {
  _$SafetyProfileCopyWithImpl(this._self, this._then);

  final SafetyProfile _self;
  final $Res Function(SafetyProfile) _then;

/// Create a copy of SafetyProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? subjectType = null,Object? alias = null,Object? restrictions = null,Object? version = null,Object? updatedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subjectType: null == subjectType ? _self.subjectType : subjectType // ignore: cast_nullable_to_non_nullable
as ProfileSubjectType,alias: null == alias ? _self.alias : alias // ignore: cast_nullable_to_non_nullable
as String,restrictions: null == restrictions ? _self.restrictions : restrictions // ignore: cast_nullable_to_non_nullable
as List<Restriction>,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [SafetyProfile].
extension SafetyProfilePatterns on SafetyProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SafetyProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SafetyProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SafetyProfile value)  $default,){
final _that = this;
switch (_that) {
case _SafetyProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SafetyProfile value)?  $default,){
final _that = this;
switch (_that) {
case _SafetyProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ProfileSubjectType subjectType,  String alias,  List<Restriction> restrictions,  int version,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SafetyProfile() when $default != null:
return $default(_that.id,_that.subjectType,_that.alias,_that.restrictions,_that.version,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ProfileSubjectType subjectType,  String alias,  List<Restriction> restrictions,  int version,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _SafetyProfile():
return $default(_that.id,_that.subjectType,_that.alias,_that.restrictions,_that.version,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ProfileSubjectType subjectType,  String alias,  List<Restriction> restrictions,  int version,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _SafetyProfile() when $default != null:
return $default(_that.id,_that.subjectType,_that.alias,_that.restrictions,_that.version,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SafetyProfile implements SafetyProfile {
  const _SafetyProfile({this.id = 'primary', required this.subjectType, required this.alias, final  List<Restriction> restrictions = const <Restriction>[], this.version = 1, this.updatedAt}): _restrictions = restrictions;
  factory _SafetyProfile.fromJson(Map<String, dynamic> json) => _$SafetyProfileFromJson(json);

@override@JsonKey() final  String id;
@override final  ProfileSubjectType subjectType;
@override final  String alias;
 final  List<Restriction> _restrictions;
@override@JsonKey() List<Restriction> get restrictions {
  if (_restrictions is EqualUnmodifiableListView) return _restrictions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_restrictions);
}

@override@JsonKey() final  int version;
@override final  DateTime? updatedAt;

/// Create a copy of SafetyProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SafetyProfileCopyWith<_SafetyProfile> get copyWith => __$SafetyProfileCopyWithImpl<_SafetyProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SafetyProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SafetyProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.subjectType, subjectType) || other.subjectType == subjectType)&&(identical(other.alias, alias) || other.alias == alias)&&const DeepCollectionEquality().equals(other._restrictions, _restrictions)&&(identical(other.version, version) || other.version == version)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,subjectType,alias,const DeepCollectionEquality().hash(_restrictions),version,updatedAt);

@override
String toString() {
  return 'SafetyProfile(id: $id, subjectType: $subjectType, alias: $alias, restrictions: $restrictions, version: $version, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$SafetyProfileCopyWith<$Res> implements $SafetyProfileCopyWith<$Res> {
  factory _$SafetyProfileCopyWith(_SafetyProfile value, $Res Function(_SafetyProfile) _then) = __$SafetyProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, ProfileSubjectType subjectType, String alias, List<Restriction> restrictions, int version, DateTime? updatedAt
});




}
/// @nodoc
class __$SafetyProfileCopyWithImpl<$Res>
    implements _$SafetyProfileCopyWith<$Res> {
  __$SafetyProfileCopyWithImpl(this._self, this._then);

  final _SafetyProfile _self;
  final $Res Function(_SafetyProfile) _then;

/// Create a copy of SafetyProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? subjectType = null,Object? alias = null,Object? restrictions = null,Object? version = null,Object? updatedAt = freezed,}) {
  return _then(_SafetyProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,subjectType: null == subjectType ? _self.subjectType : subjectType // ignore: cast_nullable_to_non_nullable
as ProfileSubjectType,alias: null == alias ? _self.alias : alias // ignore: cast_nullable_to_non_nullable
as String,restrictions: null == restrictions ? _self._restrictions : restrictions // ignore: cast_nullable_to_non_nullable
as List<Restriction>,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$ConsentRecord {

 String get version; DateTime get acceptedAt; bool get adultConfirmed; bool get healthDataConsent; bool get guardianConfirmed;
/// Create a copy of ConsentRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConsentRecordCopyWith<ConsentRecord> get copyWith => _$ConsentRecordCopyWithImpl<ConsentRecord>(this as ConsentRecord, _$identity);

  /// Serializes this ConsentRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConsentRecord&&(identical(other.version, version) || other.version == version)&&(identical(other.acceptedAt, acceptedAt) || other.acceptedAt == acceptedAt)&&(identical(other.adultConfirmed, adultConfirmed) || other.adultConfirmed == adultConfirmed)&&(identical(other.healthDataConsent, healthDataConsent) || other.healthDataConsent == healthDataConsent)&&(identical(other.guardianConfirmed, guardianConfirmed) || other.guardianConfirmed == guardianConfirmed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,version,acceptedAt,adultConfirmed,healthDataConsent,guardianConfirmed);

@override
String toString() {
  return 'ConsentRecord(version: $version, acceptedAt: $acceptedAt, adultConfirmed: $adultConfirmed, healthDataConsent: $healthDataConsent, guardianConfirmed: $guardianConfirmed)';
}


}

/// @nodoc
abstract mixin class $ConsentRecordCopyWith<$Res>  {
  factory $ConsentRecordCopyWith(ConsentRecord value, $Res Function(ConsentRecord) _then) = _$ConsentRecordCopyWithImpl;
@useResult
$Res call({
 String version, DateTime acceptedAt, bool adultConfirmed, bool healthDataConsent, bool guardianConfirmed
});




}
/// @nodoc
class _$ConsentRecordCopyWithImpl<$Res>
    implements $ConsentRecordCopyWith<$Res> {
  _$ConsentRecordCopyWithImpl(this._self, this._then);

  final ConsentRecord _self;
  final $Res Function(ConsentRecord) _then;

/// Create a copy of ConsentRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = null,Object? acceptedAt = null,Object? adultConfirmed = null,Object? healthDataConsent = null,Object? guardianConfirmed = null,}) {
  return _then(_self.copyWith(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,acceptedAt: null == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime,adultConfirmed: null == adultConfirmed ? _self.adultConfirmed : adultConfirmed // ignore: cast_nullable_to_non_nullable
as bool,healthDataConsent: null == healthDataConsent ? _self.healthDataConsent : healthDataConsent // ignore: cast_nullable_to_non_nullable
as bool,guardianConfirmed: null == guardianConfirmed ? _self.guardianConfirmed : guardianConfirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ConsentRecord].
extension ConsentRecordPatterns on ConsentRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConsentRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConsentRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConsentRecord value)  $default,){
final _that = this;
switch (_that) {
case _ConsentRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConsentRecord value)?  $default,){
final _that = this;
switch (_that) {
case _ConsentRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String version,  DateTime acceptedAt,  bool adultConfirmed,  bool healthDataConsent,  bool guardianConfirmed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConsentRecord() when $default != null:
return $default(_that.version,_that.acceptedAt,_that.adultConfirmed,_that.healthDataConsent,_that.guardianConfirmed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String version,  DateTime acceptedAt,  bool adultConfirmed,  bool healthDataConsent,  bool guardianConfirmed)  $default,) {final _that = this;
switch (_that) {
case _ConsentRecord():
return $default(_that.version,_that.acceptedAt,_that.adultConfirmed,_that.healthDataConsent,_that.guardianConfirmed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String version,  DateTime acceptedAt,  bool adultConfirmed,  bool healthDataConsent,  bool guardianConfirmed)?  $default,) {final _that = this;
switch (_that) {
case _ConsentRecord() when $default != null:
return $default(_that.version,_that.acceptedAt,_that.adultConfirmed,_that.healthDataConsent,_that.guardianConfirmed);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ConsentRecord implements ConsentRecord {
  const _ConsentRecord({required this.version, required this.acceptedAt, required this.adultConfirmed, required this.healthDataConsent, this.guardianConfirmed = false});
  factory _ConsentRecord.fromJson(Map<String, dynamic> json) => _$ConsentRecordFromJson(json);

@override final  String version;
@override final  DateTime acceptedAt;
@override final  bool adultConfirmed;
@override final  bool healthDataConsent;
@override@JsonKey() final  bool guardianConfirmed;

/// Create a copy of ConsentRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConsentRecordCopyWith<_ConsentRecord> get copyWith => __$ConsentRecordCopyWithImpl<_ConsentRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ConsentRecordToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConsentRecord&&(identical(other.version, version) || other.version == version)&&(identical(other.acceptedAt, acceptedAt) || other.acceptedAt == acceptedAt)&&(identical(other.adultConfirmed, adultConfirmed) || other.adultConfirmed == adultConfirmed)&&(identical(other.healthDataConsent, healthDataConsent) || other.healthDataConsent == healthDataConsent)&&(identical(other.guardianConfirmed, guardianConfirmed) || other.guardianConfirmed == guardianConfirmed));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,version,acceptedAt,adultConfirmed,healthDataConsent,guardianConfirmed);

@override
String toString() {
  return 'ConsentRecord(version: $version, acceptedAt: $acceptedAt, adultConfirmed: $adultConfirmed, healthDataConsent: $healthDataConsent, guardianConfirmed: $guardianConfirmed)';
}


}

/// @nodoc
abstract mixin class _$ConsentRecordCopyWith<$Res> implements $ConsentRecordCopyWith<$Res> {
  factory _$ConsentRecordCopyWith(_ConsentRecord value, $Res Function(_ConsentRecord) _then) = __$ConsentRecordCopyWithImpl;
@override @useResult
$Res call({
 String version, DateTime acceptedAt, bool adultConfirmed, bool healthDataConsent, bool guardianConfirmed
});




}
/// @nodoc
class __$ConsentRecordCopyWithImpl<$Res>
    implements _$ConsentRecordCopyWith<$Res> {
  __$ConsentRecordCopyWithImpl(this._self, this._then);

  final _ConsentRecord _self;
  final $Res Function(_ConsentRecord) _then;

/// Create a copy of ConsentRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? version = null,Object? acceptedAt = null,Object? adultConfirmed = null,Object? healthDataConsent = null,Object? guardianConfirmed = null,}) {
  return _then(_ConsentRecord(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,acceptedAt: null == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime,adultConfirmed: null == adultConfirmed ? _self.adultConfirmed : adultConfirmed // ignore: cast_nullable_to_non_nullable
as bool,healthDataConsent: null == healthDataConsent ? _self.healthDataConsent : healthDataConsent // ignore: cast_nullable_to_non_nullable
as bool,guardianConfirmed: null == guardianConfirmed ? _self.guardianConfirmed : guardianConfirmed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$IngredientEvidence {

 String get text; EvidenceLocation get location; String? get canonicalId; String? get sourceSpan;
/// Create a copy of IngredientEvidence
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IngredientEvidenceCopyWith<IngredientEvidence> get copyWith => _$IngredientEvidenceCopyWithImpl<IngredientEvidence>(this as IngredientEvidence, _$identity);

  /// Serializes this IngredientEvidence to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IngredientEvidence&&(identical(other.text, text) || other.text == text)&&(identical(other.location, location) || other.location == location)&&(identical(other.canonicalId, canonicalId) || other.canonicalId == canonicalId)&&(identical(other.sourceSpan, sourceSpan) || other.sourceSpan == sourceSpan));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,text,location,canonicalId,sourceSpan);

@override
String toString() {
  return 'IngredientEvidence(text: $text, location: $location, canonicalId: $canonicalId, sourceSpan: $sourceSpan)';
}


}

/// @nodoc
abstract mixin class $IngredientEvidenceCopyWith<$Res>  {
  factory $IngredientEvidenceCopyWith(IngredientEvidence value, $Res Function(IngredientEvidence) _then) = _$IngredientEvidenceCopyWithImpl;
@useResult
$Res call({
 String text, EvidenceLocation location, String? canonicalId, String? sourceSpan
});




}
/// @nodoc
class _$IngredientEvidenceCopyWithImpl<$Res>
    implements $IngredientEvidenceCopyWith<$Res> {
  _$IngredientEvidenceCopyWithImpl(this._self, this._then);

  final IngredientEvidence _self;
  final $Res Function(IngredientEvidence) _then;

/// Create a copy of IngredientEvidence
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? location = null,Object? canonicalId = freezed,Object? sourceSpan = freezed,}) {
  return _then(_self.copyWith(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as EvidenceLocation,canonicalId: freezed == canonicalId ? _self.canonicalId : canonicalId // ignore: cast_nullable_to_non_nullable
as String?,sourceSpan: freezed == sourceSpan ? _self.sourceSpan : sourceSpan // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [IngredientEvidence].
extension IngredientEvidencePatterns on IngredientEvidence {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _IngredientEvidence value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _IngredientEvidence() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _IngredientEvidence value)  $default,){
final _that = this;
switch (_that) {
case _IngredientEvidence():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _IngredientEvidence value)?  $default,){
final _that = this;
switch (_that) {
case _IngredientEvidence() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  EvidenceLocation location,  String? canonicalId,  String? sourceSpan)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _IngredientEvidence() when $default != null:
return $default(_that.text,_that.location,_that.canonicalId,_that.sourceSpan);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  EvidenceLocation location,  String? canonicalId,  String? sourceSpan)  $default,) {final _that = this;
switch (_that) {
case _IngredientEvidence():
return $default(_that.text,_that.location,_that.canonicalId,_that.sourceSpan);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  EvidenceLocation location,  String? canonicalId,  String? sourceSpan)?  $default,) {final _that = this;
switch (_that) {
case _IngredientEvidence() when $default != null:
return $default(_that.text,_that.location,_that.canonicalId,_that.sourceSpan);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _IngredientEvidence implements IngredientEvidence {
  const _IngredientEvidence({required this.text, required this.location, this.canonicalId, this.sourceSpan});
  factory _IngredientEvidence.fromJson(Map<String, dynamic> json) => _$IngredientEvidenceFromJson(json);

@override final  String text;
@override final  EvidenceLocation location;
@override final  String? canonicalId;
@override final  String? sourceSpan;

/// Create a copy of IngredientEvidence
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IngredientEvidenceCopyWith<_IngredientEvidence> get copyWith => __$IngredientEvidenceCopyWithImpl<_IngredientEvidence>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IngredientEvidenceToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _IngredientEvidence&&(identical(other.text, text) || other.text == text)&&(identical(other.location, location) || other.location == location)&&(identical(other.canonicalId, canonicalId) || other.canonicalId == canonicalId)&&(identical(other.sourceSpan, sourceSpan) || other.sourceSpan == sourceSpan));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,text,location,canonicalId,sourceSpan);

@override
String toString() {
  return 'IngredientEvidence(text: $text, location: $location, canonicalId: $canonicalId, sourceSpan: $sourceSpan)';
}


}

/// @nodoc
abstract mixin class _$IngredientEvidenceCopyWith<$Res> implements $IngredientEvidenceCopyWith<$Res> {
  factory _$IngredientEvidenceCopyWith(_IngredientEvidence value, $Res Function(_IngredientEvidence) _then) = __$IngredientEvidenceCopyWithImpl;
@override @useResult
$Res call({
 String text, EvidenceLocation location, String? canonicalId, String? sourceSpan
});




}
/// @nodoc
class __$IngredientEvidenceCopyWithImpl<$Res>
    implements _$IngredientEvidenceCopyWith<$Res> {
  __$IngredientEvidenceCopyWithImpl(this._self, this._then);

  final _IngredientEvidence _self;
  final $Res Function(_IngredientEvidence) _then;

/// Create a copy of IngredientEvidence
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? location = null,Object? canonicalId = freezed,Object? sourceSpan = freezed,}) {
  return _then(_IngredientEvidence(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as EvidenceLocation,canonicalId: freezed == canonicalId ? _self.canonicalId : canonicalId // ignore: cast_nullable_to_non_nullable
as String?,sourceSpan: freezed == sourceSpan ? _self.sourceSpan : sourceSpan // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$RestrictionMatch {

 Restriction get restriction; IngredientEvidence get evidence; MatchStrength get strength;
/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestrictionMatchCopyWith<RestrictionMatch> get copyWith => _$RestrictionMatchCopyWithImpl<RestrictionMatch>(this as RestrictionMatch, _$identity);

  /// Serializes this RestrictionMatch to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestrictionMatch&&(identical(other.restriction, restriction) || other.restriction == restriction)&&(identical(other.evidence, evidence) || other.evidence == evidence)&&(identical(other.strength, strength) || other.strength == strength));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,restriction,evidence,strength);

@override
String toString() {
  return 'RestrictionMatch(restriction: $restriction, evidence: $evidence, strength: $strength)';
}


}

/// @nodoc
abstract mixin class $RestrictionMatchCopyWith<$Res>  {
  factory $RestrictionMatchCopyWith(RestrictionMatch value, $Res Function(RestrictionMatch) _then) = _$RestrictionMatchCopyWithImpl;
@useResult
$Res call({
 Restriction restriction, IngredientEvidence evidence, MatchStrength strength
});


$RestrictionCopyWith<$Res> get restriction;$IngredientEvidenceCopyWith<$Res> get evidence;

}
/// @nodoc
class _$RestrictionMatchCopyWithImpl<$Res>
    implements $RestrictionMatchCopyWith<$Res> {
  _$RestrictionMatchCopyWithImpl(this._self, this._then);

  final RestrictionMatch _self;
  final $Res Function(RestrictionMatch) _then;

/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? restriction = null,Object? evidence = null,Object? strength = null,}) {
  return _then(_self.copyWith(
restriction: null == restriction ? _self.restriction : restriction // ignore: cast_nullable_to_non_nullable
as Restriction,evidence: null == evidence ? _self.evidence : evidence // ignore: cast_nullable_to_non_nullable
as IngredientEvidence,strength: null == strength ? _self.strength : strength // ignore: cast_nullable_to_non_nullable
as MatchStrength,
  ));
}
/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestrictionCopyWith<$Res> get restriction {
  
  return $RestrictionCopyWith<$Res>(_self.restriction, (value) {
    return _then(_self.copyWith(restriction: value));
  });
}/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IngredientEvidenceCopyWith<$Res> get evidence {
  
  return $IngredientEvidenceCopyWith<$Res>(_self.evidence, (value) {
    return _then(_self.copyWith(evidence: value));
  });
}
}


/// Adds pattern-matching-related methods to [RestrictionMatch].
extension RestrictionMatchPatterns on RestrictionMatch {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RestrictionMatch value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RestrictionMatch() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RestrictionMatch value)  $default,){
final _that = this;
switch (_that) {
case _RestrictionMatch():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RestrictionMatch value)?  $default,){
final _that = this;
switch (_that) {
case _RestrictionMatch() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Restriction restriction,  IngredientEvidence evidence,  MatchStrength strength)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RestrictionMatch() when $default != null:
return $default(_that.restriction,_that.evidence,_that.strength);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Restriction restriction,  IngredientEvidence evidence,  MatchStrength strength)  $default,) {final _that = this;
switch (_that) {
case _RestrictionMatch():
return $default(_that.restriction,_that.evidence,_that.strength);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Restriction restriction,  IngredientEvidence evidence,  MatchStrength strength)?  $default,) {final _that = this;
switch (_that) {
case _RestrictionMatch() when $default != null:
return $default(_that.restriction,_that.evidence,_that.strength);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RestrictionMatch implements RestrictionMatch {
  const _RestrictionMatch({required this.restriction, required this.evidence, required this.strength});
  factory _RestrictionMatch.fromJson(Map<String, dynamic> json) => _$RestrictionMatchFromJson(json);

@override final  Restriction restriction;
@override final  IngredientEvidence evidence;
@override final  MatchStrength strength;

/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestrictionMatchCopyWith<_RestrictionMatch> get copyWith => __$RestrictionMatchCopyWithImpl<_RestrictionMatch>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RestrictionMatchToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestrictionMatch&&(identical(other.restriction, restriction) || other.restriction == restriction)&&(identical(other.evidence, evidence) || other.evidence == evidence)&&(identical(other.strength, strength) || other.strength == strength));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,restriction,evidence,strength);

@override
String toString() {
  return 'RestrictionMatch(restriction: $restriction, evidence: $evidence, strength: $strength)';
}


}

/// @nodoc
abstract mixin class _$RestrictionMatchCopyWith<$Res> implements $RestrictionMatchCopyWith<$Res> {
  factory _$RestrictionMatchCopyWith(_RestrictionMatch value, $Res Function(_RestrictionMatch) _then) = __$RestrictionMatchCopyWithImpl;
@override @useResult
$Res call({
 Restriction restriction, IngredientEvidence evidence, MatchStrength strength
});


@override $RestrictionCopyWith<$Res> get restriction;@override $IngredientEvidenceCopyWith<$Res> get evidence;

}
/// @nodoc
class __$RestrictionMatchCopyWithImpl<$Res>
    implements _$RestrictionMatchCopyWith<$Res> {
  __$RestrictionMatchCopyWithImpl(this._self, this._then);

  final _RestrictionMatch _self;
  final $Res Function(_RestrictionMatch) _then;

/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? restriction = null,Object? evidence = null,Object? strength = null,}) {
  return _then(_RestrictionMatch(
restriction: null == restriction ? _self.restriction : restriction // ignore: cast_nullable_to_non_nullable
as Restriction,evidence: null == evidence ? _self.evidence : evidence // ignore: cast_nullable_to_non_nullable
as IngredientEvidence,strength: null == strength ? _self.strength : strength // ignore: cast_nullable_to_non_nullable
as MatchStrength,
  ));
}

/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RestrictionCopyWith<$Res> get restriction {
  
  return $RestrictionCopyWith<$Res>(_self.restriction, (value) {
    return _then(_self.copyWith(restriction: value));
  });
}/// Create a copy of RestrictionMatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IngredientEvidenceCopyWith<$Res> get evidence {
  
  return $IngredientEvidenceCopyWith<$Res>(_self.evidence, (value) {
    return _then(_self.copyWith(evidence: value));
  });
}
}


/// @nodoc
mixin _$DataQuality {

 bool get isComplete; List<DataQualityReason> get reasons; bool get userConfirmedCompleteLabel;
/// Create a copy of DataQuality
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DataQualityCopyWith<DataQuality> get copyWith => _$DataQualityCopyWithImpl<DataQuality>(this as DataQuality, _$identity);

  /// Serializes this DataQuality to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DataQuality&&(identical(other.isComplete, isComplete) || other.isComplete == isComplete)&&const DeepCollectionEquality().equals(other.reasons, reasons)&&(identical(other.userConfirmedCompleteLabel, userConfirmedCompleteLabel) || other.userConfirmedCompleteLabel == userConfirmedCompleteLabel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,isComplete,const DeepCollectionEquality().hash(reasons),userConfirmedCompleteLabel);

@override
String toString() {
  return 'DataQuality(isComplete: $isComplete, reasons: $reasons, userConfirmedCompleteLabel: $userConfirmedCompleteLabel)';
}


}

/// @nodoc
abstract mixin class $DataQualityCopyWith<$Res>  {
  factory $DataQualityCopyWith(DataQuality value, $Res Function(DataQuality) _then) = _$DataQualityCopyWithImpl;
@useResult
$Res call({
 bool isComplete, List<DataQualityReason> reasons, bool userConfirmedCompleteLabel
});




}
/// @nodoc
class _$DataQualityCopyWithImpl<$Res>
    implements $DataQualityCopyWith<$Res> {
  _$DataQualityCopyWithImpl(this._self, this._then);

  final DataQuality _self;
  final $Res Function(DataQuality) _then;

/// Create a copy of DataQuality
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isComplete = null,Object? reasons = null,Object? userConfirmedCompleteLabel = null,}) {
  return _then(_self.copyWith(
isComplete: null == isComplete ? _self.isComplete : isComplete // ignore: cast_nullable_to_non_nullable
as bool,reasons: null == reasons ? _self.reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<DataQualityReason>,userConfirmedCompleteLabel: null == userConfirmedCompleteLabel ? _self.userConfirmedCompleteLabel : userConfirmedCompleteLabel // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [DataQuality].
extension DataQualityPatterns on DataQuality {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DataQuality value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DataQuality() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DataQuality value)  $default,){
final _that = this;
switch (_that) {
case _DataQuality():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DataQuality value)?  $default,){
final _that = this;
switch (_that) {
case _DataQuality() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isComplete,  List<DataQualityReason> reasons,  bool userConfirmedCompleteLabel)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DataQuality() when $default != null:
return $default(_that.isComplete,_that.reasons,_that.userConfirmedCompleteLabel);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isComplete,  List<DataQualityReason> reasons,  bool userConfirmedCompleteLabel)  $default,) {final _that = this;
switch (_that) {
case _DataQuality():
return $default(_that.isComplete,_that.reasons,_that.userConfirmedCompleteLabel);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isComplete,  List<DataQualityReason> reasons,  bool userConfirmedCompleteLabel)?  $default,) {final _that = this;
switch (_that) {
case _DataQuality() when $default != null:
return $default(_that.isComplete,_that.reasons,_that.userConfirmedCompleteLabel);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DataQuality implements DataQuality {
  const _DataQuality({required this.isComplete, final  List<DataQualityReason> reasons = const <DataQualityReason>[], this.userConfirmedCompleteLabel = false}): _reasons = reasons;
  factory _DataQuality.fromJson(Map<String, dynamic> json) => _$DataQualityFromJson(json);

@override final  bool isComplete;
 final  List<DataQualityReason> _reasons;
@override@JsonKey() List<DataQualityReason> get reasons {
  if (_reasons is EqualUnmodifiableListView) return _reasons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reasons);
}

@override@JsonKey() final  bool userConfirmedCompleteLabel;

/// Create a copy of DataQuality
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DataQualityCopyWith<_DataQuality> get copyWith => __$DataQualityCopyWithImpl<_DataQuality>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DataQualityToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DataQuality&&(identical(other.isComplete, isComplete) || other.isComplete == isComplete)&&const DeepCollectionEquality().equals(other._reasons, _reasons)&&(identical(other.userConfirmedCompleteLabel, userConfirmedCompleteLabel) || other.userConfirmedCompleteLabel == userConfirmedCompleteLabel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,isComplete,const DeepCollectionEquality().hash(_reasons),userConfirmedCompleteLabel);

@override
String toString() {
  return 'DataQuality(isComplete: $isComplete, reasons: $reasons, userConfirmedCompleteLabel: $userConfirmedCompleteLabel)';
}


}

/// @nodoc
abstract mixin class _$DataQualityCopyWith<$Res> implements $DataQualityCopyWith<$Res> {
  factory _$DataQualityCopyWith(_DataQuality value, $Res Function(_DataQuality) _then) = __$DataQualityCopyWithImpl;
@override @useResult
$Res call({
 bool isComplete, List<DataQualityReason> reasons, bool userConfirmedCompleteLabel
});




}
/// @nodoc
class __$DataQualityCopyWithImpl<$Res>
    implements _$DataQualityCopyWith<$Res> {
  __$DataQualityCopyWithImpl(this._self, this._then);

  final _DataQuality _self;
  final $Res Function(_DataQuality) _then;

/// Create a copy of DataQuality
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isComplete = null,Object? reasons = null,Object? userConfirmedCompleteLabel = null,}) {
  return _then(_DataQuality(
isComplete: null == isComplete ? _self.isComplete : isComplete // ignore: cast_nullable_to_non_nullable
as bool,reasons: null == reasons ? _self._reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<DataQualityReason>,userConfirmedCompleteLabel: null == userConfirmedCompleteLabel ? _self.userConfirmedCompleteLabel : userConfirmedCompleteLabel // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$ProductInfo {

 String? get barcode; String? get name; String? get brand; String? get source; DateTime? get sourceUpdatedAt;
/// Create a copy of ProductInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductInfoCopyWith<ProductInfo> get copyWith => _$ProductInfoCopyWithImpl<ProductInfo>(this as ProductInfo, _$identity);

  /// Serializes this ProductInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductInfo&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.name, name) || other.name == name)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.source, source) || other.source == source)&&(identical(other.sourceUpdatedAt, sourceUpdatedAt) || other.sourceUpdatedAt == sourceUpdatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,barcode,name,brand,source,sourceUpdatedAt);

@override
String toString() {
  return 'ProductInfo(barcode: $barcode, name: $name, brand: $brand, source: $source, sourceUpdatedAt: $sourceUpdatedAt)';
}


}

/// @nodoc
abstract mixin class $ProductInfoCopyWith<$Res>  {
  factory $ProductInfoCopyWith(ProductInfo value, $Res Function(ProductInfo) _then) = _$ProductInfoCopyWithImpl;
@useResult
$Res call({
 String? barcode, String? name, String? brand, String? source, DateTime? sourceUpdatedAt
});




}
/// @nodoc
class _$ProductInfoCopyWithImpl<$Res>
    implements $ProductInfoCopyWith<$Res> {
  _$ProductInfoCopyWithImpl(this._self, this._then);

  final ProductInfo _self;
  final $Res Function(ProductInfo) _then;

/// Create a copy of ProductInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? barcode = freezed,Object? name = freezed,Object? brand = freezed,Object? source = freezed,Object? sourceUpdatedAt = freezed,}) {
  return _then(_self.copyWith(
barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,sourceUpdatedAt: freezed == sourceUpdatedAt ? _self.sourceUpdatedAt : sourceUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductInfo].
extension ProductInfoPatterns on ProductInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductInfo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductInfo value)  $default,){
final _that = this;
switch (_that) {
case _ProductInfo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductInfo value)?  $default,){
final _that = this;
switch (_that) {
case _ProductInfo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? barcode,  String? name,  String? brand,  String? source,  DateTime? sourceUpdatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductInfo() when $default != null:
return $default(_that.barcode,_that.name,_that.brand,_that.source,_that.sourceUpdatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? barcode,  String? name,  String? brand,  String? source,  DateTime? sourceUpdatedAt)  $default,) {final _that = this;
switch (_that) {
case _ProductInfo():
return $default(_that.barcode,_that.name,_that.brand,_that.source,_that.sourceUpdatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? barcode,  String? name,  String? brand,  String? source,  DateTime? sourceUpdatedAt)?  $default,) {final _that = this;
switch (_that) {
case _ProductInfo() when $default != null:
return $default(_that.barcode,_that.name,_that.brand,_that.source,_that.sourceUpdatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProductInfo implements ProductInfo {
  const _ProductInfo({this.barcode, this.name, this.brand, this.source, this.sourceUpdatedAt});
  factory _ProductInfo.fromJson(Map<String, dynamic> json) => _$ProductInfoFromJson(json);

@override final  String? barcode;
@override final  String? name;
@override final  String? brand;
@override final  String? source;
@override final  DateTime? sourceUpdatedAt;

/// Create a copy of ProductInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductInfoCopyWith<_ProductInfo> get copyWith => __$ProductInfoCopyWithImpl<_ProductInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProductInfoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductInfo&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.name, name) || other.name == name)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.source, source) || other.source == source)&&(identical(other.sourceUpdatedAt, sourceUpdatedAt) || other.sourceUpdatedAt == sourceUpdatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,barcode,name,brand,source,sourceUpdatedAt);

@override
String toString() {
  return 'ProductInfo(barcode: $barcode, name: $name, brand: $brand, source: $source, sourceUpdatedAt: $sourceUpdatedAt)';
}


}

/// @nodoc
abstract mixin class _$ProductInfoCopyWith<$Res> implements $ProductInfoCopyWith<$Res> {
  factory _$ProductInfoCopyWith(_ProductInfo value, $Res Function(_ProductInfo) _then) = __$ProductInfoCopyWithImpl;
@override @useResult
$Res call({
 String? barcode, String? name, String? brand, String? source, DateTime? sourceUpdatedAt
});




}
/// @nodoc
class __$ProductInfoCopyWithImpl<$Res>
    implements _$ProductInfoCopyWith<$Res> {
  __$ProductInfoCopyWithImpl(this._self, this._then);

  final _ProductInfo _self;
  final $Res Function(_ProductInfo) _then;

/// Create a copy of ProductInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? barcode = freezed,Object? name = freezed,Object? brand = freezed,Object? source = freezed,Object? sourceUpdatedAt = freezed,}) {
  return _then(_ProductInfo(
barcode: freezed == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String?,sourceUpdatedAt: freezed == sourceUpdatedAt ? _self.sourceUpdatedAt : sourceUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$CheckedPerson {

 String get id; String get alias; ProfileSubjectType get subjectType; List<String> get restrictionIds;
/// Create a copy of CheckedPerson
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CheckedPersonCopyWith<CheckedPerson> get copyWith => _$CheckedPersonCopyWithImpl<CheckedPerson>(this as CheckedPerson, _$identity);

  /// Serializes this CheckedPerson to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CheckedPerson&&(identical(other.id, id) || other.id == id)&&(identical(other.alias, alias) || other.alias == alias)&&(identical(other.subjectType, subjectType) || other.subjectType == subjectType)&&const DeepCollectionEquality().equals(other.restrictionIds, restrictionIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,alias,subjectType,const DeepCollectionEquality().hash(restrictionIds));

@override
String toString() {
  return 'CheckedPerson(id: $id, alias: $alias, subjectType: $subjectType, restrictionIds: $restrictionIds)';
}


}

/// @nodoc
abstract mixin class $CheckedPersonCopyWith<$Res>  {
  factory $CheckedPersonCopyWith(CheckedPerson value, $Res Function(CheckedPerson) _then) = _$CheckedPersonCopyWithImpl;
@useResult
$Res call({
 String id, String alias, ProfileSubjectType subjectType, List<String> restrictionIds
});




}
/// @nodoc
class _$CheckedPersonCopyWithImpl<$Res>
    implements $CheckedPersonCopyWith<$Res> {
  _$CheckedPersonCopyWithImpl(this._self, this._then);

  final CheckedPerson _self;
  final $Res Function(CheckedPerson) _then;

/// Create a copy of CheckedPerson
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? alias = null,Object? subjectType = null,Object? restrictionIds = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,alias: null == alias ? _self.alias : alias // ignore: cast_nullable_to_non_nullable
as String,subjectType: null == subjectType ? _self.subjectType : subjectType // ignore: cast_nullable_to_non_nullable
as ProfileSubjectType,restrictionIds: null == restrictionIds ? _self.restrictionIds : restrictionIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [CheckedPerson].
extension CheckedPersonPatterns on CheckedPerson {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CheckedPerson value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CheckedPerson() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CheckedPerson value)  $default,){
final _that = this;
switch (_that) {
case _CheckedPerson():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CheckedPerson value)?  $default,){
final _that = this;
switch (_that) {
case _CheckedPerson() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String alias,  ProfileSubjectType subjectType,  List<String> restrictionIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CheckedPerson() when $default != null:
return $default(_that.id,_that.alias,_that.subjectType,_that.restrictionIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String alias,  ProfileSubjectType subjectType,  List<String> restrictionIds)  $default,) {final _that = this;
switch (_that) {
case _CheckedPerson():
return $default(_that.id,_that.alias,_that.subjectType,_that.restrictionIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String alias,  ProfileSubjectType subjectType,  List<String> restrictionIds)?  $default,) {final _that = this;
switch (_that) {
case _CheckedPerson() when $default != null:
return $default(_that.id,_that.alias,_that.subjectType,_that.restrictionIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CheckedPerson implements CheckedPerson {
  const _CheckedPerson({required this.id, required this.alias, required this.subjectType, final  List<String> restrictionIds = const <String>[]}): _restrictionIds = restrictionIds;
  factory _CheckedPerson.fromJson(Map<String, dynamic> json) => _$CheckedPersonFromJson(json);

@override final  String id;
@override final  String alias;
@override final  ProfileSubjectType subjectType;
 final  List<String> _restrictionIds;
@override@JsonKey() List<String> get restrictionIds {
  if (_restrictionIds is EqualUnmodifiableListView) return _restrictionIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_restrictionIds);
}


/// Create a copy of CheckedPerson
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CheckedPersonCopyWith<_CheckedPerson> get copyWith => __$CheckedPersonCopyWithImpl<_CheckedPerson>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CheckedPersonToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CheckedPerson&&(identical(other.id, id) || other.id == id)&&(identical(other.alias, alias) || other.alias == alias)&&(identical(other.subjectType, subjectType) || other.subjectType == subjectType)&&const DeepCollectionEquality().equals(other._restrictionIds, _restrictionIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,alias,subjectType,const DeepCollectionEquality().hash(_restrictionIds));

@override
String toString() {
  return 'CheckedPerson(id: $id, alias: $alias, subjectType: $subjectType, restrictionIds: $restrictionIds)';
}


}

/// @nodoc
abstract mixin class _$CheckedPersonCopyWith<$Res> implements $CheckedPersonCopyWith<$Res> {
  factory _$CheckedPersonCopyWith(_CheckedPerson value, $Res Function(_CheckedPerson) _then) = __$CheckedPersonCopyWithImpl;
@override @useResult
$Res call({
 String id, String alias, ProfileSubjectType subjectType, List<String> restrictionIds
});




}
/// @nodoc
class __$CheckedPersonCopyWithImpl<$Res>
    implements _$CheckedPersonCopyWith<$Res> {
  __$CheckedPersonCopyWithImpl(this._self, this._then);

  final _CheckedPerson _self;
  final $Res Function(_CheckedPerson) _then;

/// Create a copy of CheckedPerson
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? alias = null,Object? subjectType = null,Object? restrictionIds = null,}) {
  return _then(_CheckedPerson(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,alias: null == alias ? _self.alias : alias // ignore: cast_nullable_to_non_nullable
as String,subjectType: null == subjectType ? _self.subjectType : subjectType // ignore: cast_nullable_to_non_nullable
as ProfileSubjectType,restrictionIds: null == restrictionIds ? _self._restrictionIds : restrictionIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$ScanResult {

 String get id; ScanSource get source; ResultStatus get status; ProductInfo get product; List<IngredientEvidence> get evidence; List<RestrictionMatch> get matches; DataQuality get quality; DateTime get createdAt; DateTime get expiresAt; String get ruleSetVersion; String get taxonomyVersion; String get disclaimerVersion; List<CheckedPerson> get checkedFor; ScanOrigin get origin;
/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ScanResultCopyWith<ScanResult> get copyWith => _$ScanResultCopyWithImpl<ScanResult>(this as ScanResult, _$identity);

  /// Serializes this ScanResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ScanResult&&(identical(other.id, id) || other.id == id)&&(identical(other.source, source) || other.source == source)&&(identical(other.status, status) || other.status == status)&&(identical(other.product, product) || other.product == product)&&const DeepCollectionEquality().equals(other.evidence, evidence)&&const DeepCollectionEquality().equals(other.matches, matches)&&(identical(other.quality, quality) || other.quality == quality)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.ruleSetVersion, ruleSetVersion) || other.ruleSetVersion == ruleSetVersion)&&(identical(other.taxonomyVersion, taxonomyVersion) || other.taxonomyVersion == taxonomyVersion)&&(identical(other.disclaimerVersion, disclaimerVersion) || other.disclaimerVersion == disclaimerVersion)&&const DeepCollectionEquality().equals(other.checkedFor, checkedFor)&&(identical(other.origin, origin) || other.origin == origin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,source,status,product,const DeepCollectionEquality().hash(evidence),const DeepCollectionEquality().hash(matches),quality,createdAt,expiresAt,ruleSetVersion,taxonomyVersion,disclaimerVersion,const DeepCollectionEquality().hash(checkedFor),origin);

@override
String toString() {
  return 'ScanResult(id: $id, source: $source, status: $status, product: $product, evidence: $evidence, matches: $matches, quality: $quality, createdAt: $createdAt, expiresAt: $expiresAt, ruleSetVersion: $ruleSetVersion, taxonomyVersion: $taxonomyVersion, disclaimerVersion: $disclaimerVersion, checkedFor: $checkedFor, origin: $origin)';
}


}

/// @nodoc
abstract mixin class $ScanResultCopyWith<$Res>  {
  factory $ScanResultCopyWith(ScanResult value, $Res Function(ScanResult) _then) = _$ScanResultCopyWithImpl;
@useResult
$Res call({
 String id, ScanSource source, ResultStatus status, ProductInfo product, List<IngredientEvidence> evidence, List<RestrictionMatch> matches, DataQuality quality, DateTime createdAt, DateTime expiresAt, String ruleSetVersion, String taxonomyVersion, String disclaimerVersion, List<CheckedPerson> checkedFor, ScanOrigin origin
});


$ProductInfoCopyWith<$Res> get product;$DataQualityCopyWith<$Res> get quality;

}
/// @nodoc
class _$ScanResultCopyWithImpl<$Res>
    implements $ScanResultCopyWith<$Res> {
  _$ScanResultCopyWithImpl(this._self, this._then);

  final ScanResult _self;
  final $Res Function(ScanResult) _then;

/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? source = null,Object? status = null,Object? product = null,Object? evidence = null,Object? matches = null,Object? quality = null,Object? createdAt = null,Object? expiresAt = null,Object? ruleSetVersion = null,Object? taxonomyVersion = null,Object? disclaimerVersion = null,Object? checkedFor = null,Object? origin = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as ScanSource,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ResultStatus,product: null == product ? _self.product : product // ignore: cast_nullable_to_non_nullable
as ProductInfo,evidence: null == evidence ? _self.evidence : evidence // ignore: cast_nullable_to_non_nullable
as List<IngredientEvidence>,matches: null == matches ? _self.matches : matches // ignore: cast_nullable_to_non_nullable
as List<RestrictionMatch>,quality: null == quality ? _self.quality : quality // ignore: cast_nullable_to_non_nullable
as DataQuality,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,ruleSetVersion: null == ruleSetVersion ? _self.ruleSetVersion : ruleSetVersion // ignore: cast_nullable_to_non_nullable
as String,taxonomyVersion: null == taxonomyVersion ? _self.taxonomyVersion : taxonomyVersion // ignore: cast_nullable_to_non_nullable
as String,disclaimerVersion: null == disclaimerVersion ? _self.disclaimerVersion : disclaimerVersion // ignore: cast_nullable_to_non_nullable
as String,checkedFor: null == checkedFor ? _self.checkedFor : checkedFor // ignore: cast_nullable_to_non_nullable
as List<CheckedPerson>,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as ScanOrigin,
  ));
}
/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProductInfoCopyWith<$Res> get product {
  
  return $ProductInfoCopyWith<$Res>(_self.product, (value) {
    return _then(_self.copyWith(product: value));
  });
}/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DataQualityCopyWith<$Res> get quality {
  
  return $DataQualityCopyWith<$Res>(_self.quality, (value) {
    return _then(_self.copyWith(quality: value));
  });
}
}


/// Adds pattern-matching-related methods to [ScanResult].
extension ScanResultPatterns on ScanResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ScanResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ScanResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ScanResult value)  $default,){
final _that = this;
switch (_that) {
case _ScanResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ScanResult value)?  $default,){
final _that = this;
switch (_that) {
case _ScanResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  ScanSource source,  ResultStatus status,  ProductInfo product,  List<IngredientEvidence> evidence,  List<RestrictionMatch> matches,  DataQuality quality,  DateTime createdAt,  DateTime expiresAt,  String ruleSetVersion,  String taxonomyVersion,  String disclaimerVersion,  List<CheckedPerson> checkedFor,  ScanOrigin origin)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ScanResult() when $default != null:
return $default(_that.id,_that.source,_that.status,_that.product,_that.evidence,_that.matches,_that.quality,_that.createdAt,_that.expiresAt,_that.ruleSetVersion,_that.taxonomyVersion,_that.disclaimerVersion,_that.checkedFor,_that.origin);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  ScanSource source,  ResultStatus status,  ProductInfo product,  List<IngredientEvidence> evidence,  List<RestrictionMatch> matches,  DataQuality quality,  DateTime createdAt,  DateTime expiresAt,  String ruleSetVersion,  String taxonomyVersion,  String disclaimerVersion,  List<CheckedPerson> checkedFor,  ScanOrigin origin)  $default,) {final _that = this;
switch (_that) {
case _ScanResult():
return $default(_that.id,_that.source,_that.status,_that.product,_that.evidence,_that.matches,_that.quality,_that.createdAt,_that.expiresAt,_that.ruleSetVersion,_that.taxonomyVersion,_that.disclaimerVersion,_that.checkedFor,_that.origin);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  ScanSource source,  ResultStatus status,  ProductInfo product,  List<IngredientEvidence> evidence,  List<RestrictionMatch> matches,  DataQuality quality,  DateTime createdAt,  DateTime expiresAt,  String ruleSetVersion,  String taxonomyVersion,  String disclaimerVersion,  List<CheckedPerson> checkedFor,  ScanOrigin origin)?  $default,) {final _that = this;
switch (_that) {
case _ScanResult() when $default != null:
return $default(_that.id,_that.source,_that.status,_that.product,_that.evidence,_that.matches,_that.quality,_that.createdAt,_that.expiresAt,_that.ruleSetVersion,_that.taxonomyVersion,_that.disclaimerVersion,_that.checkedFor,_that.origin);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ScanResult implements ScanResult {
  const _ScanResult({required this.id, required this.source, required this.status, required this.product, required final  List<IngredientEvidence> evidence, required final  List<RestrictionMatch> matches, required this.quality, required this.createdAt, required this.expiresAt, this.ruleSetVersion = 'eu14-1', this.taxonomyVersion = 'local-1', this.disclaimerVersion = '2026-08', final  List<CheckedPerson> checkedFor = const <CheckedPerson>[], this.origin = ScanOrigin.server}): _evidence = evidence,_matches = matches,_checkedFor = checkedFor;
  factory _ScanResult.fromJson(Map<String, dynamic> json) => _$ScanResultFromJson(json);

@override final  String id;
@override final  ScanSource source;
@override final  ResultStatus status;
@override final  ProductInfo product;
 final  List<IngredientEvidence> _evidence;
@override List<IngredientEvidence> get evidence {
  if (_evidence is EqualUnmodifiableListView) return _evidence;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_evidence);
}

 final  List<RestrictionMatch> _matches;
@override List<RestrictionMatch> get matches {
  if (_matches is EqualUnmodifiableListView) return _matches;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_matches);
}

@override final  DataQuality quality;
@override final  DateTime createdAt;
@override final  DateTime expiresAt;
@override@JsonKey() final  String ruleSetVersion;
@override@JsonKey() final  String taxonomyVersion;
@override@JsonKey() final  String disclaimerVersion;
 final  List<CheckedPerson> _checkedFor;
@override@JsonKey() List<CheckedPerson> get checkedFor {
  if (_checkedFor is EqualUnmodifiableListView) return _checkedFor;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_checkedFor);
}

@override@JsonKey() final  ScanOrigin origin;

/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ScanResultCopyWith<_ScanResult> get copyWith => __$ScanResultCopyWithImpl<_ScanResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ScanResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ScanResult&&(identical(other.id, id) || other.id == id)&&(identical(other.source, source) || other.source == source)&&(identical(other.status, status) || other.status == status)&&(identical(other.product, product) || other.product == product)&&const DeepCollectionEquality().equals(other._evidence, _evidence)&&const DeepCollectionEquality().equals(other._matches, _matches)&&(identical(other.quality, quality) || other.quality == quality)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.ruleSetVersion, ruleSetVersion) || other.ruleSetVersion == ruleSetVersion)&&(identical(other.taxonomyVersion, taxonomyVersion) || other.taxonomyVersion == taxonomyVersion)&&(identical(other.disclaimerVersion, disclaimerVersion) || other.disclaimerVersion == disclaimerVersion)&&const DeepCollectionEquality().equals(other._checkedFor, _checkedFor)&&(identical(other.origin, origin) || other.origin == origin));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,source,status,product,const DeepCollectionEquality().hash(_evidence),const DeepCollectionEquality().hash(_matches),quality,createdAt,expiresAt,ruleSetVersion,taxonomyVersion,disclaimerVersion,const DeepCollectionEquality().hash(_checkedFor),origin);

@override
String toString() {
  return 'ScanResult(id: $id, source: $source, status: $status, product: $product, evidence: $evidence, matches: $matches, quality: $quality, createdAt: $createdAt, expiresAt: $expiresAt, ruleSetVersion: $ruleSetVersion, taxonomyVersion: $taxonomyVersion, disclaimerVersion: $disclaimerVersion, checkedFor: $checkedFor, origin: $origin)';
}


}

/// @nodoc
abstract mixin class _$ScanResultCopyWith<$Res> implements $ScanResultCopyWith<$Res> {
  factory _$ScanResultCopyWith(_ScanResult value, $Res Function(_ScanResult) _then) = __$ScanResultCopyWithImpl;
@override @useResult
$Res call({
 String id, ScanSource source, ResultStatus status, ProductInfo product, List<IngredientEvidence> evidence, List<RestrictionMatch> matches, DataQuality quality, DateTime createdAt, DateTime expiresAt, String ruleSetVersion, String taxonomyVersion, String disclaimerVersion, List<CheckedPerson> checkedFor, ScanOrigin origin
});


@override $ProductInfoCopyWith<$Res> get product;@override $DataQualityCopyWith<$Res> get quality;

}
/// @nodoc
class __$ScanResultCopyWithImpl<$Res>
    implements _$ScanResultCopyWith<$Res> {
  __$ScanResultCopyWithImpl(this._self, this._then);

  final _ScanResult _self;
  final $Res Function(_ScanResult) _then;

/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? source = null,Object? status = null,Object? product = null,Object? evidence = null,Object? matches = null,Object? quality = null,Object? createdAt = null,Object? expiresAt = null,Object? ruleSetVersion = null,Object? taxonomyVersion = null,Object? disclaimerVersion = null,Object? checkedFor = null,Object? origin = null,}) {
  return _then(_ScanResult(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as ScanSource,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ResultStatus,product: null == product ? _self.product : product // ignore: cast_nullable_to_non_nullable
as ProductInfo,evidence: null == evidence ? _self._evidence : evidence // ignore: cast_nullable_to_non_nullable
as List<IngredientEvidence>,matches: null == matches ? _self._matches : matches // ignore: cast_nullable_to_non_nullable
as List<RestrictionMatch>,quality: null == quality ? _self.quality : quality // ignore: cast_nullable_to_non_nullable
as DataQuality,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,ruleSetVersion: null == ruleSetVersion ? _self.ruleSetVersion : ruleSetVersion // ignore: cast_nullable_to_non_nullable
as String,taxonomyVersion: null == taxonomyVersion ? _self.taxonomyVersion : taxonomyVersion // ignore: cast_nullable_to_non_nullable
as String,disclaimerVersion: null == disclaimerVersion ? _self.disclaimerVersion : disclaimerVersion // ignore: cast_nullable_to_non_nullable
as String,checkedFor: null == checkedFor ? _self._checkedFor : checkedFor // ignore: cast_nullable_to_non_nullable
as List<CheckedPerson>,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as ScanOrigin,
  ));
}

/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProductInfoCopyWith<$Res> get product {
  
  return $ProductInfoCopyWith<$Res>(_self.product, (value) {
    return _then(_self.copyWith(product: value));
  });
}/// Create a copy of ScanResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DataQualityCopyWith<$Res> get quality {
  
  return $DataQualityCopyWith<$Res>(_self.quality, (value) {
    return _then(_self.copyWith(quality: value));
  });
}
}


/// @nodoc
mixin _$OcrDocument {

 String get fullText; List<String> get lines; List<String> get detectedLanguages; double? get averageConfidence; String get engine;
/// Create a copy of OcrDocument
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OcrDocumentCopyWith<OcrDocument> get copyWith => _$OcrDocumentCopyWithImpl<OcrDocument>(this as OcrDocument, _$identity);

  /// Serializes this OcrDocument to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OcrDocument&&(identical(other.fullText, fullText) || other.fullText == fullText)&&const DeepCollectionEquality().equals(other.lines, lines)&&const DeepCollectionEquality().equals(other.detectedLanguages, detectedLanguages)&&(identical(other.averageConfidence, averageConfidence) || other.averageConfidence == averageConfidence)&&(identical(other.engine, engine) || other.engine == engine));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullText,const DeepCollectionEquality().hash(lines),const DeepCollectionEquality().hash(detectedLanguages),averageConfidence,engine);

@override
String toString() {
  return 'OcrDocument(fullText: $fullText, lines: $lines, detectedLanguages: $detectedLanguages, averageConfidence: $averageConfidence, engine: $engine)';
}


}

/// @nodoc
abstract mixin class $OcrDocumentCopyWith<$Res>  {
  factory $OcrDocumentCopyWith(OcrDocument value, $Res Function(OcrDocument) _then) = _$OcrDocumentCopyWithImpl;
@useResult
$Res call({
 String fullText, List<String> lines, List<String> detectedLanguages, double? averageConfidence, String engine
});




}
/// @nodoc
class _$OcrDocumentCopyWithImpl<$Res>
    implements $OcrDocumentCopyWith<$Res> {
  _$OcrDocumentCopyWithImpl(this._self, this._then);

  final OcrDocument _self;
  final $Res Function(OcrDocument) _then;

/// Create a copy of OcrDocument
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fullText = null,Object? lines = null,Object? detectedLanguages = null,Object? averageConfidence = freezed,Object? engine = null,}) {
  return _then(_self.copyWith(
fullText: null == fullText ? _self.fullText : fullText // ignore: cast_nullable_to_non_nullable
as String,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,detectedLanguages: null == detectedLanguages ? _self.detectedLanguages : detectedLanguages // ignore: cast_nullable_to_non_nullable
as List<String>,averageConfidence: freezed == averageConfidence ? _self.averageConfidence : averageConfidence // ignore: cast_nullable_to_non_nullable
as double?,engine: null == engine ? _self.engine : engine // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [OcrDocument].
extension OcrDocumentPatterns on OcrDocument {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OcrDocument value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OcrDocument() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OcrDocument value)  $default,){
final _that = this;
switch (_that) {
case _OcrDocument():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OcrDocument value)?  $default,){
final _that = this;
switch (_that) {
case _OcrDocument() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fullText,  List<String> lines,  List<String> detectedLanguages,  double? averageConfidence,  String engine)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OcrDocument() when $default != null:
return $default(_that.fullText,_that.lines,_that.detectedLanguages,_that.averageConfidence,_that.engine);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fullText,  List<String> lines,  List<String> detectedLanguages,  double? averageConfidence,  String engine)  $default,) {final _that = this;
switch (_that) {
case _OcrDocument():
return $default(_that.fullText,_that.lines,_that.detectedLanguages,_that.averageConfidence,_that.engine);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fullText,  List<String> lines,  List<String> detectedLanguages,  double? averageConfidence,  String engine)?  $default,) {final _that = this;
switch (_that) {
case _OcrDocument() when $default != null:
return $default(_that.fullText,_that.lines,_that.detectedLanguages,_that.averageConfidence,_that.engine);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OcrDocument implements OcrDocument {
  const _OcrDocument({required this.fullText, final  List<String> lines = const <String>[], final  List<String> detectedLanguages = const <String>[], this.averageConfidence, required this.engine}): _lines = lines,_detectedLanguages = detectedLanguages;
  factory _OcrDocument.fromJson(Map<String, dynamic> json) => _$OcrDocumentFromJson(json);

@override final  String fullText;
 final  List<String> _lines;
@override@JsonKey() List<String> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

 final  List<String> _detectedLanguages;
@override@JsonKey() List<String> get detectedLanguages {
  if (_detectedLanguages is EqualUnmodifiableListView) return _detectedLanguages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_detectedLanguages);
}

@override final  double? averageConfidence;
@override final  String engine;

/// Create a copy of OcrDocument
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OcrDocumentCopyWith<_OcrDocument> get copyWith => __$OcrDocumentCopyWithImpl<_OcrDocument>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OcrDocumentToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _OcrDocument&&(identical(other.fullText, fullText) || other.fullText == fullText)&&const DeepCollectionEquality().equals(other._lines, _lines)&&const DeepCollectionEquality().equals(other._detectedLanguages, _detectedLanguages)&&(identical(other.averageConfidence, averageConfidence) || other.averageConfidence == averageConfidence)&&(identical(other.engine, engine) || other.engine == engine));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullText,const DeepCollectionEquality().hash(_lines),const DeepCollectionEquality().hash(_detectedLanguages),averageConfidence,engine);

@override
String toString() {
  return 'OcrDocument(fullText: $fullText, lines: $lines, detectedLanguages: $detectedLanguages, averageConfidence: $averageConfidence, engine: $engine)';
}


}

/// @nodoc
abstract mixin class _$OcrDocumentCopyWith<$Res> implements $OcrDocumentCopyWith<$Res> {
  factory _$OcrDocumentCopyWith(_OcrDocument value, $Res Function(_OcrDocument) _then) = __$OcrDocumentCopyWithImpl;
@override @useResult
$Res call({
 String fullText, List<String> lines, List<String> detectedLanguages, double? averageConfidence, String engine
});




}
/// @nodoc
class __$OcrDocumentCopyWithImpl<$Res>
    implements _$OcrDocumentCopyWith<$Res> {
  __$OcrDocumentCopyWithImpl(this._self, this._then);

  final _OcrDocument _self;
  final $Res Function(_OcrDocument) _then;

/// Create a copy of OcrDocument
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fullText = null,Object? lines = null,Object? detectedLanguages = null,Object? averageConfidence = freezed,Object? engine = null,}) {
  return _then(_OcrDocument(
fullText: null == fullText ? _self.fullText : fullText // ignore: cast_nullable_to_non_nullable
as String,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,detectedLanguages: null == detectedLanguages ? _self._detectedLanguages : detectedLanguages // ignore: cast_nullable_to_non_nullable
as List<String>,averageConfidence: freezed == averageConfidence ? _self.averageConfidence : averageConfidence // ignore: cast_nullable_to_non_nullable
as double?,engine: null == engine ? _self.engine : engine // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
