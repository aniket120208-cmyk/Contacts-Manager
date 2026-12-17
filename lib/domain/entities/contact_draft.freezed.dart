// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'contact_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ContactDraft {

 String get firstName; String get lastName; String get email; String get phone; String? get company; String? get jobTitle; String? get department; String? get addressLine; String? get city; String? get state; String? get postalCode; String? get country;
/// Create a copy of ContactDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ContactDraftCopyWith<ContactDraft> get copyWith => _$ContactDraftCopyWithImpl<ContactDraft>(this as ContactDraft, _$identity);

  /// Serializes this ContactDraft to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ContactDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ContactDraft&&(identical(other.firstName, _this.firstName) || other.firstName == _this.firstName)&&(identical(other.lastName, _this.lastName) || other.lastName == _this.lastName)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.company, _this.company) || other.company == _this.company)&&(identical(other.jobTitle, _this.jobTitle) || other.jobTitle == _this.jobTitle)&&(identical(other.department, _this.department) || other.department == _this.department)&&(identical(other.addressLine, _this.addressLine) || other.addressLine == _this.addressLine)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.postalCode, _this.postalCode) || other.postalCode == _this.postalCode)&&(identical(other.country, _this.country) || other.country == _this.country));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ContactDraft;
  return Object.hash(runtimeType,_this.firstName,_this.lastName,_this.email,_this.phone,_this.company,_this.jobTitle,_this.department,_this.addressLine,_this.city,_this.state,_this.postalCode,_this.country);
}

@override
String toString() {
  final _this = this as ContactDraft;
  return 'ContactDraft(firstName: ${_this.firstName}, lastName: ${_this.lastName}, email: ${_this.email}, phone: ${_this.phone}, company: ${_this.company}, jobTitle: ${_this.jobTitle}, department: ${_this.department}, addressLine: ${_this.addressLine}, city: ${_this.city}, state: ${_this.state}, postalCode: ${_this.postalCode}, country: ${_this.country})';
}


}

/// @nodoc
abstract mixin class $ContactDraftCopyWith<$Res>  {
  factory $ContactDraftCopyWith(ContactDraft value, $Res Function(ContactDraft) _then) = _$ContactDraftCopyWithImpl;
@useResult
$Res call({
 String firstName, String lastName, String email, String phone, String? company, String? jobTitle, String? department, String? addressLine, String? city, String? state, String? postalCode, String? country
});




}
/// @nodoc
class _$ContactDraftCopyWithImpl<$Res>
    implements $ContactDraftCopyWith<$Res> {
  _$ContactDraftCopyWithImpl(this._self, this._then);

  final ContactDraft _self;
  final $Res Function(ContactDraft) _then;

/// Create a copy of ContactDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? firstName = null,Object? lastName = null,Object? email = null,Object? phone = null,Object? company = freezed,Object? jobTitle = freezed,Object? department = freezed,Object? addressLine = freezed,Object? city = freezed,Object? state = freezed,Object? postalCode = freezed,Object? country = freezed,}) {
  return _then(ContactDraft(
firstName: null == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String,lastName: null == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as String?,jobTitle: freezed == jobTitle ? _self.jobTitle : jobTitle // ignore: cast_nullable_to_non_nullable
as String?,department: freezed == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String?,addressLine: freezed == addressLine ? _self.addressLine : addressLine // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,postalCode: freezed == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ContactDraft].
extension ContactDraftPatterns on ContactDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ContactDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ContactDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ContactDraft value)  $default,){
final _that = this;
switch (_that) {
case _ContactDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ContactDraft value)?  $default,){
final _that = this;
switch (_that) {
case _ContactDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String firstName,  String lastName,  String email,  String phone,  String? company,  String? jobTitle,  String? department,  String? addressLine,  String? city,  String? state,  String? postalCode,  String? country)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ContactDraft() when $default != null:
return $default(_that.firstName,_that.lastName,_that.email,_that.phone,_that.company,_that.jobTitle,_that.department,_that.addressLine,_that.city,_that.state,_that.postalCode,_that.country);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String firstName,  String lastName,  String email,  String phone,  String? company,  String? jobTitle,  String? department,  String? addressLine,  String? city,  String? state,  String? postalCode,  String? country)  $default,) {final _that = this;
switch (_that) {
case _ContactDraft():
return $default(_that.firstName,_that.lastName,_that.email,_that.phone,_that.company,_that.jobTitle,_that.department,_that.addressLine,_that.city,_that.state,_that.postalCode,_that.country);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String firstName,  String lastName,  String email,  String phone,  String? company,  String? jobTitle,  String? department,  String? addressLine,  String? city,  String? state,  String? postalCode,  String? country)?  $default,) {final _that = this;
switch (_that) {
case _ContactDraft() when $default != null:
return $default(_that.firstName,_that.lastName,_that.email,_that.phone,_that.company,_that.jobTitle,_that.department,_that.addressLine,_that.city,_that.state,_that.postalCode,_that.country);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ContactDraft extends ContactDraft {
  const _ContactDraft({this.firstName = '', this.lastName = '', this.email = '', this.phone = '', this.company, this.jobTitle, this.department, this.addressLine, this.city, this.state, this.postalCode, this.country}): super._();
  factory _ContactDraft.fromJson(Map<String, dynamic> json) => _$ContactDraftFromJson(json);

@override@JsonKey() final  String firstName;
@override@JsonKey() final  String lastName;
@override@JsonKey() final  String email;
@override@JsonKey() final  String phone;
@override final  String? company;
@override final  String? jobTitle;
@override final  String? department;
@override final  String? addressLine;
@override final  String? city;
@override final  String? state;
@override final  String? postalCode;
@override final  String? country;

/// Create a copy of ContactDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContactDraftCopyWith<_ContactDraft> get copyWith => __$ContactDraftCopyWithImpl<_ContactDraft>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ContactDraftToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContactDraft&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.company, company) || other.company == company)&&(identical(other.jobTitle, jobTitle) || other.jobTitle == jobTitle)&&(identical(other.department, department) || other.department == department)&&(identical(other.addressLine, addressLine) || other.addressLine == addressLine)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.postalCode, postalCode) || other.postalCode == postalCode)&&(identical(other.country, country) || other.country == country));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,firstName,lastName,email,phone,company,jobTitle,department,addressLine,city,state,postalCode,country);
}

@override
String toString() {
    return 'ContactDraft(firstName: $firstName, lastName: $lastName, email: $email, phone: $phone, company: $company, jobTitle: $jobTitle, department: $department, addressLine: $addressLine, city: $city, state: $state, postalCode: $postalCode, country: $country)';
}


}

/// @nodoc
abstract mixin class _$ContactDraftCopyWith<$Res> implements $ContactDraftCopyWith<$Res> {
  factory _$ContactDraftCopyWith(_ContactDraft value, $Res Function(_ContactDraft) _then) = __$ContactDraftCopyWithImpl;
@override @useResult
$Res call({
 String firstName, String lastName, String email, String phone, String? company, String? jobTitle, String? department, String? addressLine, String? city, String? state, String? postalCode, String? country
});




}
/// @nodoc
class __$ContactDraftCopyWithImpl<$Res>
    implements _$ContactDraftCopyWith<$Res> {
  __$ContactDraftCopyWithImpl(this._self, this._then);

  final _ContactDraft _self;
  final $Res Function(_ContactDraft) _then;

/// Create a copy of ContactDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? firstName = null,Object? lastName = null,Object? email = null,Object? phone = null,Object? company = freezed,Object? jobTitle = freezed,Object? department = freezed,Object? addressLine = freezed,Object? city = freezed,Object? state = freezed,Object? postalCode = freezed,Object? country = freezed,}) {
  return _then(_ContactDraft(
firstName: null == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String,lastName: null == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as String?,jobTitle: freezed == jobTitle ? _self.jobTitle : jobTitle // ignore: cast_nullable_to_non_nullable
as String?,department: freezed == department ? _self.department : department // ignore: cast_nullable_to_non_nullable
as String?,addressLine: freezed == addressLine ? _self.addressLine : addressLine // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,postalCode: freezed == postalCode ? _self.postalCode : postalCode // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
