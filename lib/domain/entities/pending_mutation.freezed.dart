// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pending_mutation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PendingMutation {

 int get id; String get contactId; MutationType get type; ContactDraft? get payload; int get attempts; MutationStatus get status; DateTime get nextAttemptAt; String? get lastError; int get revision; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of PendingMutation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingMutationCopyWith<PendingMutation> get copyWith => _$PendingMutationCopyWithImpl<PendingMutation>(this as PendingMutation, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PendingMutation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingMutation&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.contactId, _this.contactId) || other.contactId == _this.contactId)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.payload, _this.payload) || other.payload == _this.payload)&&(identical(other.attempts, _this.attempts) || other.attempts == _this.attempts)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.nextAttemptAt, _this.nextAttemptAt) || other.nextAttemptAt == _this.nextAttemptAt)&&(identical(other.lastError, _this.lastError) || other.lastError == _this.lastError)&&(identical(other.revision, _this.revision) || other.revision == _this.revision)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}


@override
int get hashCode {
  final _this = this as PendingMutation;
  return Object.hash(runtimeType,_this.id,_this.contactId,_this.type,_this.payload,_this.attempts,_this.status,_this.nextAttemptAt,_this.lastError,_this.revision,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as PendingMutation;
  return 'PendingMutation(id: ${_this.id}, contactId: ${_this.contactId}, type: ${_this.type}, payload: ${_this.payload}, attempts: ${_this.attempts}, status: ${_this.status}, nextAttemptAt: ${_this.nextAttemptAt}, lastError: ${_this.lastError}, revision: ${_this.revision}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $PendingMutationCopyWith<$Res>  {
  factory $PendingMutationCopyWith(PendingMutation value, $Res Function(PendingMutation) _then) = _$PendingMutationCopyWithImpl;
@useResult
$Res call({
 int id, String contactId, MutationType type, ContactDraft? payload, int attempts, MutationStatus status, DateTime nextAttemptAt, String? lastError, int revision, DateTime createdAt, DateTime updatedAt
});


$ContactDraftCopyWith<$Res>? get payload;

}
/// @nodoc
class _$PendingMutationCopyWithImpl<$Res>
    implements $PendingMutationCopyWith<$Res> {
  _$PendingMutationCopyWithImpl(this._self, this._then);

  final PendingMutation _self;
  final $Res Function(PendingMutation) _then;

/// Create a copy of PendingMutation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? contactId = null,Object? type = null,Object? payload = freezed,Object? attempts = null,Object? status = null,Object? nextAttemptAt = null,Object? lastError = freezed,Object? revision = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(PendingMutation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,contactId: null == contactId ? _self.contactId : contactId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as MutationType,payload: freezed == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as ContactDraft?,attempts: null == attempts ? _self.attempts : attempts // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MutationStatus,nextAttemptAt: null == nextAttemptAt ? _self.nextAttemptAt : nextAttemptAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of PendingMutation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ContactDraftCopyWith<$Res>? get payload {
    if (_self.payload == null) {
    return null;
  }

  return $ContactDraftCopyWith<$Res>(_self.payload!, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}


/// Adds pattern-matching-related methods to [PendingMutation].
extension PendingMutationPatterns on PendingMutation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PendingMutation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PendingMutation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PendingMutation value)  $default,){
final _that = this;
switch (_that) {
case _PendingMutation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PendingMutation value)?  $default,){
final _that = this;
switch (_that) {
case _PendingMutation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String contactId,  MutationType type,  ContactDraft? payload,  int attempts,  MutationStatus status,  DateTime nextAttemptAt,  String? lastError,  int revision,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PendingMutation() when $default != null:
return $default(_that.id,_that.contactId,_that.type,_that.payload,_that.attempts,_that.status,_that.nextAttemptAt,_that.lastError,_that.revision,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String contactId,  MutationType type,  ContactDraft? payload,  int attempts,  MutationStatus status,  DateTime nextAttemptAt,  String? lastError,  int revision,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _PendingMutation():
return $default(_that.id,_that.contactId,_that.type,_that.payload,_that.attempts,_that.status,_that.nextAttemptAt,_that.lastError,_that.revision,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String contactId,  MutationType type,  ContactDraft? payload,  int attempts,  MutationStatus status,  DateTime nextAttemptAt,  String? lastError,  int revision,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _PendingMutation() when $default != null:
return $default(_that.id,_that.contactId,_that.type,_that.payload,_that.attempts,_that.status,_that.nextAttemptAt,_that.lastError,_that.revision,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _PendingMutation extends PendingMutation {
  const _PendingMutation({required this.id, required this.contactId, required this.type, this.payload, this.attempts = 0, this.status = MutationStatus.pending, required this.nextAttemptAt, this.lastError, this.revision = 0, required this.createdAt, required this.updatedAt}): super._();
  

@override final  int id;
@override final  String contactId;
@override final  MutationType type;
@override final  ContactDraft? payload;
@override@JsonKey() final  int attempts;
@override@JsonKey() final  MutationStatus status;
@override final  DateTime nextAttemptAt;
@override final  String? lastError;
@override@JsonKey() final  int revision;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of PendingMutation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PendingMutationCopyWith<_PendingMutation> get copyWith => __$PendingMutationCopyWithImpl<_PendingMutation>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PendingMutation&&(identical(other.id, id) || other.id == id)&&(identical(other.contactId, contactId) || other.contactId == contactId)&&(identical(other.type, type) || other.type == type)&&(identical(other.payload, payload) || other.payload == payload)&&(identical(other.attempts, attempts) || other.attempts == attempts)&&(identical(other.status, status) || other.status == status)&&(identical(other.nextAttemptAt, nextAttemptAt) || other.nextAttemptAt == nextAttemptAt)&&(identical(other.lastError, lastError) || other.lastError == lastError)&&(identical(other.revision, revision) || other.revision == revision)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,contactId,type,payload,attempts,status,nextAttemptAt,lastError,revision,createdAt,updatedAt);
}

@override
String toString() {
    return 'PendingMutation(id: $id, contactId: $contactId, type: $type, payload: $payload, attempts: $attempts, status: $status, nextAttemptAt: $nextAttemptAt, lastError: $lastError, revision: $revision, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$PendingMutationCopyWith<$Res> implements $PendingMutationCopyWith<$Res> {
  factory _$PendingMutationCopyWith(_PendingMutation value, $Res Function(_PendingMutation) _then) = __$PendingMutationCopyWithImpl;
@override @useResult
$Res call({
 int id, String contactId, MutationType type, ContactDraft? payload, int attempts, MutationStatus status, DateTime nextAttemptAt, String? lastError, int revision, DateTime createdAt, DateTime updatedAt
});


@override $ContactDraftCopyWith<$Res>? get payload;

}
/// @nodoc
class __$PendingMutationCopyWithImpl<$Res>
    implements _$PendingMutationCopyWith<$Res> {
  __$PendingMutationCopyWithImpl(this._self, this._then);

  final _PendingMutation _self;
  final $Res Function(_PendingMutation) _then;

/// Create a copy of PendingMutation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? contactId = null,Object? type = null,Object? payload = freezed,Object? attempts = null,Object? status = null,Object? nextAttemptAt = null,Object? lastError = freezed,Object? revision = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_PendingMutation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,contactId: null == contactId ? _self.contactId : contactId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as MutationType,payload: freezed == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as ContactDraft?,attempts: null == attempts ? _self.attempts : attempts // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MutationStatus,nextAttemptAt: null == nextAttemptAt ? _self.nextAttemptAt : nextAttemptAt // ignore: cast_nullable_to_non_nullable
as DateTime,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of PendingMutation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ContactDraftCopyWith<$Res>? get payload {
    if (_self.payload == null) {
    return null;
  }

  return $ContactDraftCopyWith<$Res>(_self.payload!, (value) {
    return _then(_self.copyWith(payload: value));
  });
}
}

// dart format on
