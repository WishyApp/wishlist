// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'group_gift_progress.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GroupGiftProgress {
  double? get contributed;
  int? get contributors;
  double? get myAmount;

  /// Create a copy of GroupGiftProgress
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GroupGiftProgressCopyWith<GroupGiftProgress> get copyWith =>
      _$GroupGiftProgressCopyWithImpl<GroupGiftProgress>(
          this as GroupGiftProgress, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as GroupGiftProgress;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GroupGiftProgress &&
            (identical(other.contributed, _this.contributed) ||
                other.contributed == _this.contributed) &&
            (identical(other.contributors, _this.contributors) ||
                other.contributors == _this.contributors) &&
            (identical(other.myAmount, _this.myAmount) ||
                other.myAmount == _this.myAmount));
  }

  @override
  int get hashCode {
    final _this = this as GroupGiftProgress;
    return Object.hash(
        runtimeType, _this.contributed, _this.contributors, _this.myAmount);
  }

  @override
  String toString() {
    final _this = this as GroupGiftProgress;
    return 'GroupGiftProgress(contributed: ${_this.contributed}, contributors: ${_this.contributors}, myAmount: ${_this.myAmount})';
  }
}

/// @nodoc
abstract mixin class $GroupGiftProgressCopyWith<$Res> {
  factory $GroupGiftProgressCopyWith(
          GroupGiftProgress value, $Res Function(GroupGiftProgress) _then) =
      _$GroupGiftProgressCopyWithImpl;
  @useResult
  $Res call({double? contributed, int? contributors, double? myAmount});
}

/// @nodoc
class _$GroupGiftProgressCopyWithImpl<$Res>
    implements $GroupGiftProgressCopyWith<$Res> {
  _$GroupGiftProgressCopyWithImpl(this._self, this._then);

  final GroupGiftProgress _self;
  final $Res Function(GroupGiftProgress) _then;

  /// Create a copy of GroupGiftProgress
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? contributed = freezed,
    Object? contributors = freezed,
    Object? myAmount = freezed,
  }) {
    return _then(GroupGiftProgress(
      contributed: freezed == contributed
          ? _self.contributed
          : contributed // ignore: cast_nullable_to_non_nullable
              as double?,
      contributors: freezed == contributors
          ? _self.contributors
          : contributors // ignore: cast_nullable_to_non_nullable
              as int?,
      myAmount: freezed == myAmount
          ? _self.myAmount
          : myAmount // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// Adds pattern-matching-related methods to [GroupGiftProgress].
extension GroupGiftProgressPatterns on GroupGiftProgress {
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

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_GroupGiftProgress value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _GroupGiftProgress() when $default != null:
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_GroupGiftProgress value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _GroupGiftProgress():
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_GroupGiftProgress value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _GroupGiftProgress() when $default != null:
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(double? contributed, int? contributors, double? myAmount)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _GroupGiftProgress() when $default != null:
        return $default(_that.contributed, _that.contributors, _that.myAmount);
      case _:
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

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(double? contributed, int? contributors, double? myAmount)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _GroupGiftProgress():
        return $default(_that.contributed, _that.contributors, _that.myAmount);
      case _:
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

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(double? contributed, int? contributors, double? myAmount)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _GroupGiftProgress() when $default != null:
        return $default(_that.contributed, _that.contributors, _that.myAmount);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _GroupGiftProgress extends GroupGiftProgress {
  const _GroupGiftProgress({this.contributed, this.contributors, this.myAmount})
      : super._();

  @override
  final double? contributed;
  @override
  final int? contributors;
  @override
  final double? myAmount;

  /// Create a copy of GroupGiftProgress
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$GroupGiftProgressCopyWith<_GroupGiftProgress> get copyWith =>
      __$GroupGiftProgressCopyWithImpl<_GroupGiftProgress>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _GroupGiftProgress &&
            (identical(other.contributed, contributed) ||
                other.contributed == contributed) &&
            (identical(other.contributors, contributors) ||
                other.contributors == contributors) &&
            (identical(other.myAmount, myAmount) ||
                other.myAmount == myAmount));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, contributed, contributors, myAmount);
  }

  @override
  String toString() {
    return 'GroupGiftProgress(contributed: $contributed, contributors: $contributors, myAmount: $myAmount)';
  }
}

/// @nodoc
abstract mixin class _$GroupGiftProgressCopyWith<$Res>
    implements $GroupGiftProgressCopyWith<$Res> {
  factory _$GroupGiftProgressCopyWith(
          _GroupGiftProgress value, $Res Function(_GroupGiftProgress) _then) =
      __$GroupGiftProgressCopyWithImpl;
  @override
  @useResult
  $Res call({double? contributed, int? contributors, double? myAmount});
}

/// @nodoc
class __$GroupGiftProgressCopyWithImpl<$Res>
    implements _$GroupGiftProgressCopyWith<$Res> {
  __$GroupGiftProgressCopyWithImpl(this._self, this._then);

  final _GroupGiftProgress _self;
  final $Res Function(_GroupGiftProgress) _then;

  /// Create a copy of GroupGiftProgress
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? contributed = freezed,
    Object? contributors = freezed,
    Object? myAmount = freezed,
  }) {
    return _then(_GroupGiftProgress(
      contributed: freezed == contributed
          ? _self.contributed
          : contributed // ignore: cast_nullable_to_non_nullable
              as double?,
      contributors: freezed == contributors
          ? _self.contributors
          : contributors // ignore: cast_nullable_to_non_nullable
              as int?,
      myAmount: freezed == myAmount
          ? _self.myAmount
          : myAmount // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

// dart format on
