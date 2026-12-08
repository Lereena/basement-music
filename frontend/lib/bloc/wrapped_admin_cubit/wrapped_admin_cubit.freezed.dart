// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wrapped_admin_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WrappedAdminState {

 int get year; DateTime get availableUntil; WrappedCampaign? get campaign; WrappedAdminAction get action; String? get message;
/// Create a copy of WrappedAdminState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WrappedAdminStateCopyWith<WrappedAdminState> get copyWith => _$WrappedAdminStateCopyWithImpl<WrappedAdminState>(this as WrappedAdminState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WrappedAdminState&&(identical(other.year, year) || other.year == year)&&(identical(other.availableUntil, availableUntil) || other.availableUntil == availableUntil)&&(identical(other.campaign, campaign) || other.campaign == campaign)&&(identical(other.action, action) || other.action == action)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,year,availableUntil,campaign,action,message);

@override
String toString() {
  return 'WrappedAdminState(year: $year, availableUntil: $availableUntil, campaign: $campaign, action: $action, message: $message)';
}


}

/// @nodoc
abstract mixin class $WrappedAdminStateCopyWith<$Res>  {
  factory $WrappedAdminStateCopyWith(WrappedAdminState value, $Res Function(WrappedAdminState) _then) = _$WrappedAdminStateCopyWithImpl;
@useResult
$Res call({
 int year, DateTime availableUntil, WrappedCampaign? campaign, WrappedAdminAction action, String? message
});




}
/// @nodoc
class _$WrappedAdminStateCopyWithImpl<$Res>
    implements $WrappedAdminStateCopyWith<$Res> {
  _$WrappedAdminStateCopyWithImpl(this._self, this._then);

  final WrappedAdminState _self;
  final $Res Function(WrappedAdminState) _then;

/// Create a copy of WrappedAdminState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? year = null,Object? availableUntil = null,Object? campaign = freezed,Object? action = null,Object? message = freezed,}) {
  return _then(_self.copyWith(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,availableUntil: null == availableUntil ? _self.availableUntil : availableUntil // ignore: cast_nullable_to_non_nullable
as DateTime,campaign: freezed == campaign ? _self.campaign : campaign // ignore: cast_nullable_to_non_nullable
as WrappedCampaign?,action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as WrappedAdminAction,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WrappedAdminState].
extension WrappedAdminStatePatterns on WrappedAdminState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WrappedAdminState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WrappedAdminState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WrappedAdminState value)  $default,){
final _that = this;
switch (_that) {
case _WrappedAdminState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WrappedAdminState value)?  $default,){
final _that = this;
switch (_that) {
case _WrappedAdminState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int year,  DateTime availableUntil,  WrappedCampaign? campaign,  WrappedAdminAction action,  String? message)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WrappedAdminState() when $default != null:
return $default(_that.year,_that.availableUntil,_that.campaign,_that.action,_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int year,  DateTime availableUntil,  WrappedCampaign? campaign,  WrappedAdminAction action,  String? message)  $default,) {final _that = this;
switch (_that) {
case _WrappedAdminState():
return $default(_that.year,_that.availableUntil,_that.campaign,_that.action,_that.message);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int year,  DateTime availableUntil,  WrappedCampaign? campaign,  WrappedAdminAction action,  String? message)?  $default,) {final _that = this;
switch (_that) {
case _WrappedAdminState() when $default != null:
return $default(_that.year,_that.availableUntil,_that.campaign,_that.action,_that.message);case _:
  return null;

}
}

}

/// @nodoc


class _WrappedAdminState extends WrappedAdminState {
  const _WrappedAdminState({required this.year, required this.availableUntil, this.campaign, this.action = WrappedAdminAction.idle, this.message}): super._();
  

@override final  int year;
@override final  DateTime availableUntil;
@override final  WrappedCampaign? campaign;
@override@JsonKey() final  WrappedAdminAction action;
@override final  String? message;

/// Create a copy of WrappedAdminState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WrappedAdminStateCopyWith<_WrappedAdminState> get copyWith => __$WrappedAdminStateCopyWithImpl<_WrappedAdminState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WrappedAdminState&&(identical(other.year, year) || other.year == year)&&(identical(other.availableUntil, availableUntil) || other.availableUntil == availableUntil)&&(identical(other.campaign, campaign) || other.campaign == campaign)&&(identical(other.action, action) || other.action == action)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,year,availableUntil,campaign,action,message);

@override
String toString() {
  return 'WrappedAdminState(year: $year, availableUntil: $availableUntil, campaign: $campaign, action: $action, message: $message)';
}


}

/// @nodoc
abstract mixin class _$WrappedAdminStateCopyWith<$Res> implements $WrappedAdminStateCopyWith<$Res> {
  factory _$WrappedAdminStateCopyWith(_WrappedAdminState value, $Res Function(_WrappedAdminState) _then) = __$WrappedAdminStateCopyWithImpl;
@override @useResult
$Res call({
 int year, DateTime availableUntil, WrappedCampaign? campaign, WrappedAdminAction action, String? message
});




}
/// @nodoc
class __$WrappedAdminStateCopyWithImpl<$Res>
    implements _$WrappedAdminStateCopyWith<$Res> {
  __$WrappedAdminStateCopyWithImpl(this._self, this._then);

  final _WrappedAdminState _self;
  final $Res Function(_WrappedAdminState) _then;

/// Create a copy of WrappedAdminState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? year = null,Object? availableUntil = null,Object? campaign = freezed,Object? action = null,Object? message = freezed,}) {
  return _then(_WrappedAdminState(
year: null == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int,availableUntil: null == availableUntil ? _self.availableUntil : availableUntil // ignore: cast_nullable_to_non_nullable
as DateTime,campaign: freezed == campaign ? _self.campaign : campaign // ignore: cast_nullable_to_non_nullable
as WrappedCampaign?,action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as WrappedAdminAction,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
