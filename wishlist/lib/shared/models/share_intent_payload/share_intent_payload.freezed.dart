// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'share_intent_payload.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ShareIntentPayload {
  WishPrefillData? get prefill;
  String? get imagePath;

  /// Create a copy of ShareIntentPayload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ShareIntentPayloadCopyWith<ShareIntentPayload> get copyWith =>
      _$ShareIntentPayloadCopyWithImpl<ShareIntentPayload>(
          this as ShareIntentPayload, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as ShareIntentPayload;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ShareIntentPayload &&
            (identical(other.prefill, _this.prefill) ||
                other.prefill == _this.prefill) &&
            (identical(other.imagePath, _this.imagePath) ||
                other.imagePath == _this.imagePath));
  }

  @override
  int get hashCode {
    final _this = this as ShareIntentPayload;
    return Object.hash(runtimeType, _this.prefill, _this.imagePath);
  }

  @override
  String toString() {
    final _this = this as ShareIntentPayload;
    return 'ShareIntentPayload(prefill: ${_this.prefill}, imagePath: ${_this.imagePath})';
  }
}

/// @nodoc
abstract mixin class $ShareIntentPayloadCopyWith<$Res> {
  factory $ShareIntentPayloadCopyWith(
          ShareIntentPayload value, $Res Function(ShareIntentPayload) _then) =
      _$ShareIntentPayloadCopyWithImpl;
  @useResult
  $Res call({WishPrefillData? prefill, String? imagePath});

  $WishPrefillDataCopyWith<$Res>? get prefill;
}

/// @nodoc
class _$ShareIntentPayloadCopyWithImpl<$Res>
    implements $ShareIntentPayloadCopyWith<$Res> {
  _$ShareIntentPayloadCopyWithImpl(this._self, this._then);

  final ShareIntentPayload _self;
  final $Res Function(ShareIntentPayload) _then;

  /// Create a copy of ShareIntentPayload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? prefill = freezed,
    Object? imagePath = freezed,
  }) {
    return _then(ShareIntentPayload(
      prefill: freezed == prefill
          ? _self.prefill
          : prefill // ignore: cast_nullable_to_non_nullable
              as WishPrefillData?,
      imagePath: freezed == imagePath
          ? _self.imagePath
          : imagePath // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of ShareIntentPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $WishPrefillDataCopyWith<$Res>? get prefill {
    if (_self.prefill == null) {
      return null;
    }

    return $WishPrefillDataCopyWith<$Res>(_self.prefill!, (value) {
      return _then(_self.copyWith(prefill: value));
    });
  }
}

/// Adds pattern-matching-related methods to [ShareIntentPayload].
extension ShareIntentPayloadPatterns on ShareIntentPayload {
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
    TResult Function(_ShareIntentPayload value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ShareIntentPayload() when $default != null:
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
    TResult Function(_ShareIntentPayload value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ShareIntentPayload():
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
    TResult? Function(_ShareIntentPayload value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ShareIntentPayload() when $default != null:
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
    TResult Function(WishPrefillData? prefill, String? imagePath)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ShareIntentPayload() when $default != null:
        return $default(_that.prefill, _that.imagePath);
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
    TResult Function(WishPrefillData? prefill, String? imagePath) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ShareIntentPayload():
        return $default(_that.prefill, _that.imagePath);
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
    TResult? Function(WishPrefillData? prefill, String? imagePath)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ShareIntentPayload() when $default != null:
        return $default(_that.prefill, _that.imagePath);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _ShareIntentPayload implements ShareIntentPayload {
  const _ShareIntentPayload({this.prefill, this.imagePath});

  @override
  final WishPrefillData? prefill;
  @override
  final String? imagePath;

  /// Create a copy of ShareIntentPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ShareIntentPayloadCopyWith<_ShareIntentPayload> get copyWith =>
      __$ShareIntentPayloadCopyWithImpl<_ShareIntentPayload>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ShareIntentPayload &&
            (identical(other.prefill, prefill) || other.prefill == prefill) &&
            (identical(other.imagePath, imagePath) ||
                other.imagePath == imagePath));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, prefill, imagePath);
  }

  @override
  String toString() {
    return 'ShareIntentPayload(prefill: $prefill, imagePath: $imagePath)';
  }
}

/// @nodoc
abstract mixin class _$ShareIntentPayloadCopyWith<$Res>
    implements $ShareIntentPayloadCopyWith<$Res> {
  factory _$ShareIntentPayloadCopyWith(
          _ShareIntentPayload value, $Res Function(_ShareIntentPayload) _then) =
      __$ShareIntentPayloadCopyWithImpl;
  @override
  @useResult
  $Res call({WishPrefillData? prefill, String? imagePath});

  @override
  $WishPrefillDataCopyWith<$Res>? get prefill;
}

/// @nodoc
class __$ShareIntentPayloadCopyWithImpl<$Res>
    implements _$ShareIntentPayloadCopyWith<$Res> {
  __$ShareIntentPayloadCopyWithImpl(this._self, this._then);

  final _ShareIntentPayload _self;
  final $Res Function(_ShareIntentPayload) _then;

  /// Create a copy of ShareIntentPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? prefill = freezed,
    Object? imagePath = freezed,
  }) {
    return _then(_ShareIntentPayload(
      prefill: freezed == prefill
          ? _self.prefill
          : prefill // ignore: cast_nullable_to_non_nullable
              as WishPrefillData?,
      imagePath: freezed == imagePath
          ? _self.imagePath
          : imagePath // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of ShareIntentPayload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $WishPrefillDataCopyWith<$Res>? get prefill {
    if (_self.prefill == null) {
      return null;
    }

    return $WishPrefillDataCopyWith<$Res>(_self.prefill!, (value) {
      return _then(_self.copyWith(prefill: value));
    });
  }
}

// dart format on
