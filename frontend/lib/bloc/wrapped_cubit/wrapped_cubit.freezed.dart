// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wrapped_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WrappedState {

 UserWrapped? get wrapped; bool get seenLocally;
/// Create a copy of WrappedState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WrappedStateCopyWith<WrappedState> get copyWith => _$WrappedStateCopyWithImpl<WrappedState>(this as WrappedState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WrappedState&&(identical(other.wrapped, wrapped) || other.wrapped == wrapped)&&(identical(other.seenLocally, seenLocally) || other.seenLocally == seenLocally));
}


@override
int get hashCode => Object.hash(runtimeType,wrapped,seenLocally);

@override
String toString() {
  return 'WrappedState(wrapped: $wrapped, seenLocally: $seenLocally)';
}


}

/// @nodoc
abstract mixin class $WrappedStateCopyWith<$Res>  {
  factory $WrappedStateCopyWith(WrappedState value, $Res Function(WrappedState) _then) = _$WrappedStateCopyWithImpl;
@useResult
$Res call({
 UserWrapped? wrapped, bool seenLocally
});




}
/// @nodoc
class _$WrappedStateCopyWithImpl<$Res>
    implements $WrappedStateCopyWith<$Res> {
  _$WrappedStateCopyWithImpl(this._self, this._then);

  final WrappedState _self;
  final $Res Function(WrappedState) _then;

/// Create a copy of WrappedState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? wrapped = freezed,Object? seenLocally = null,}) {
  return _then(_self.copyWith(
wrapped: freezed == wrapped ? _self.wrapped : wrapped // ignore: cast_nullable_to_non_nullable
as UserWrapped?,seenLocally: null == seenLocally ? _self.seenLocally : seenLocally // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [WrappedState].
extension WrappedStatePatterns on WrappedState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WrappedState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WrappedState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WrappedState value)  $default,){
final _that = this;
switch (_that) {
case _WrappedState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WrappedState value)?  $default,){
final _that = this;
switch (_that) {
case _WrappedState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( UserWrapped? wrapped,  bool seenLocally)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WrappedState() when $default != null:
return $default(_that.wrapped,_that.seenLocally);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( UserWrapped? wrapped,  bool seenLocally)  $default,) {final _that = this;
switch (_that) {
case _WrappedState():
return $default(_that.wrapped,_that.seenLocally);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( UserWrapped? wrapped,  bool seenLocally)?  $default,) {final _that = this;
switch (_that) {
case _WrappedState() when $default != null:
return $default(_that.wrapped,_that.seenLocally);case _:
  return null;

}
}

}

/// @nodoc


class _WrappedState extends WrappedState {
  const _WrappedState({this.wrapped, this.seenLocally = false}): super._();
  

@override final  UserWrapped? wrapped;
@override@JsonKey() final  bool seenLocally;

/// Create a copy of WrappedState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WrappedStateCopyWith<_WrappedState> get copyWith => __$WrappedStateCopyWithImpl<_WrappedState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WrappedState&&(identical(other.wrapped, wrapped) || other.wrapped == wrapped)&&(identical(other.seenLocally, seenLocally) || other.seenLocally == seenLocally));
}


@override
int get hashCode => Object.hash(runtimeType,wrapped,seenLocally);

@override
String toString() {
  return 'WrappedState(wrapped: $wrapped, seenLocally: $seenLocally)';
}


}

/// @nodoc
abstract mixin class _$WrappedStateCopyWith<$Res> implements $WrappedStateCopyWith<$Res> {
  factory _$WrappedStateCopyWith(_WrappedState value, $Res Function(_WrappedState) _then) = __$WrappedStateCopyWithImpl;
@override @useResult
$Res call({
 UserWrapped? wrapped, bool seenLocally
});




}
/// @nodoc
class __$WrappedStateCopyWithImpl<$Res>
    implements _$WrappedStateCopyWith<$Res> {
  __$WrappedStateCopyWithImpl(this._self, this._then);

  final _WrappedState _self;
  final $Res Function(_WrappedState) _then;

/// Create a copy of WrappedState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? wrapped = freezed,Object? seenLocally = null,}) {
  return _then(_WrappedState(
wrapped: freezed == wrapped ? _self.wrapped : wrapped // ignore: cast_nullable_to_non_nullable
as UserWrapped?,seenLocally: null == seenLocally ? _self.seenLocally : seenLocally // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
