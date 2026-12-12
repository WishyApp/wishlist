// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wish_taken_by_user_create_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishTakenByUserCreateRequest {
  @JsonKey(name: 'wish_id')
  int get wishId;
  @JsonKey(name: 'user_id')
  String get userId;
  @JsonKey(name: 'quantity')
  int get quantity;

  /// Create a copy of WishTakenByUserCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishTakenByUserCreateRequestCopyWith<WishTakenByUserCreateRequest>
      get copyWith => _$WishTakenByUserCreateRequestCopyWithImpl<
              WishTakenByUserCreateRequest>(
          this as WishTakenByUserCreateRequest, _$identity);

  /// Serializes this WishTakenByUserCreateRequest to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as WishTakenByUserCreateRequest;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishTakenByUserCreateRequest &&
            (identical(other.wishId, _this.wishId) ||
                other.wishId == _this.wishId) &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.quantity, _this.quantity) ||
                other.quantity == _this.quantity));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as WishTakenByUserCreateRequest;
    return Object.hash(runtimeType, _this.wishId, _this.userId, _this.quantity);
  }

  @override
  String toString() {
    final _this = this as WishTakenByUserCreateRequest;
    return 'WishTakenByUserCreateRequest(wishId: ${_this.wishId}, userId: ${_this.userId}, quantity: ${_this.quantity})';
  }
}

/// @nodoc
abstract mixin class $WishTakenByUserCreateRequestCopyWith<$Res> {
  factory $WishTakenByUserCreateRequestCopyWith(
          WishTakenByUserCreateRequest value,
          $Res Function(WishTakenByUserCreateRequest) _then) =
      _$WishTakenByUserCreateRequestCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'quantity') int quantity});
}

/// @nodoc
class _$WishTakenByUserCreateRequestCopyWithImpl<$Res>
    implements $WishTakenByUserCreateRequestCopyWith<$Res> {
  _$WishTakenByUserCreateRequestCopyWithImpl(this._self, this._then);

  final WishTakenByUserCreateRequest _self;
  final $Res Function(WishTakenByUserCreateRequest) _then;

  /// Create a copy of WishTakenByUserCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? wishId = null,
    Object? userId = null,
    Object? quantity = null,
  }) {
    return _then(WishTakenByUserCreateRequest(
      wishId: null == wishId
          ? _self.wishId
          : wishId // ignore: cast_nullable_to_non_nullable
              as int,
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      quantity: null == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishTakenByUserCreateRequest].
extension WishTakenByUserCreateRequestPatterns on WishTakenByUserCreateRequest {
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
    TResult Function(_WishTakenByUserCreateRequest value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUserCreateRequest() when $default != null:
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
    TResult Function(_WishTakenByUserCreateRequest value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUserCreateRequest():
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
    TResult? Function(_WishTakenByUserCreateRequest value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUserCreateRequest() when $default != null:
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
    TResult Function(
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'quantity') int quantity)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUserCreateRequest() when $default != null:
        return $default(_that.wishId, _that.userId, _that.quantity);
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
    TResult Function(
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'quantity') int quantity)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUserCreateRequest():
        return $default(_that.wishId, _that.userId, _that.quantity);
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
    TResult? Function(
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'quantity') int quantity)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUserCreateRequest() when $default != null:
        return $default(_that.wishId, _that.userId, _that.quantity);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WishTakenByUserCreateRequest extends WishTakenByUserCreateRequest {
  const _WishTakenByUserCreateRequest(
      {@JsonKey(name: 'wish_id') required this.wishId,
      @JsonKey(name: 'user_id') required this.userId,
      @JsonKey(name: 'quantity') required this.quantity})
      : super._();
  factory _WishTakenByUserCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$WishTakenByUserCreateRequestFromJson(json);

  @override
  @JsonKey(name: 'wish_id')
  final int wishId;
  @override
  @JsonKey(name: 'user_id')
  final String userId;
  @override
  @JsonKey(name: 'quantity')
  final int quantity;

  /// Create a copy of WishTakenByUserCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishTakenByUserCreateRequestCopyWith<_WishTakenByUserCreateRequest>
      get copyWith => __$WishTakenByUserCreateRequestCopyWithImpl<
          _WishTakenByUserCreateRequest>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WishTakenByUserCreateRequestToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishTakenByUserCreateRequest &&
            (identical(other.wishId, wishId) || other.wishId == wishId) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, wishId, userId, quantity);
  }

  @override
  String toString() {
    return 'WishTakenByUserCreateRequest(wishId: $wishId, userId: $userId, quantity: $quantity)';
  }
}

/// @nodoc
abstract mixin class _$WishTakenByUserCreateRequestCopyWith<$Res>
    implements $WishTakenByUserCreateRequestCopyWith<$Res> {
  factory _$WishTakenByUserCreateRequestCopyWith(
          _WishTakenByUserCreateRequest value,
          $Res Function(_WishTakenByUserCreateRequest) _then) =
      __$WishTakenByUserCreateRequestCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'quantity') int quantity});
}

/// @nodoc
class __$WishTakenByUserCreateRequestCopyWithImpl<$Res>
    implements _$WishTakenByUserCreateRequestCopyWith<$Res> {
  __$WishTakenByUserCreateRequestCopyWithImpl(this._self, this._then);

  final _WishTakenByUserCreateRequest _self;
  final $Res Function(_WishTakenByUserCreateRequest) _then;

  /// Create a copy of WishTakenByUserCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? wishId = null,
    Object? userId = null,
    Object? quantity = null,
  }) {
    return _then(_WishTakenByUserCreateRequest(
      wishId: null == wishId
          ? _self.wishId
          : wishId // ignore: cast_nullable_to_non_nullable
              as int,
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      quantity: null == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

// dart format on
