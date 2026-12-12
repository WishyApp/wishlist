// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_completed_wish.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserCompletedWish {
  @JsonKey(name: 'user_id')
  String get userId;
  @JsonKey(name: 'wish_id')
  int get wishId;
  @JsonKey(name: 'from_wishlist_id')
  int get fromWishlistId;
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
  @JsonKey(name: 'quantity')
  int get quantity;
  @JsonKey(name: 'updated_at')
  DateTime get updatedAt;

  /// Create a copy of UserCompletedWish
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $UserCompletedWishCopyWith<UserCompletedWish> get copyWith =>
      _$UserCompletedWishCopyWithImpl<UserCompletedWish>(
          this as UserCompletedWish, _$identity);

  /// Serializes this UserCompletedWish to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as UserCompletedWish;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is UserCompletedWish &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.wishId, _this.wishId) ||
                other.wishId == _this.wishId) &&
            (identical(other.fromWishlistId, _this.fromWishlistId) ||
                other.fromWishlistId == _this.fromWishlistId) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.quantity, _this.quantity) ||
                other.quantity == _this.quantity) &&
            (identical(other.updatedAt, _this.updatedAt) ||
                other.updatedAt == _this.updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as UserCompletedWish;
    return Object.hash(runtimeType, _this.userId, _this.wishId,
        _this.fromWishlistId, _this.createdAt, _this.quantity, _this.updatedAt);
  }

  @override
  String toString() {
    final _this = this as UserCompletedWish;
    return 'UserCompletedWish(userId: ${_this.userId}, wishId: ${_this.wishId}, fromWishlistId: ${_this.fromWishlistId}, createdAt: ${_this.createdAt}, quantity: ${_this.quantity}, updatedAt: ${_this.updatedAt})';
  }
}

/// @nodoc
abstract mixin class $UserCompletedWishCopyWith<$Res> {
  factory $UserCompletedWishCopyWith(
          UserCompletedWish value, $Res Function(UserCompletedWish) _then) =
      _$UserCompletedWishCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'quantity') int quantity,
      @JsonKey(name: 'updated_at') DateTime updatedAt});
}

/// @nodoc
class _$UserCompletedWishCopyWithImpl<$Res>
    implements $UserCompletedWishCopyWith<$Res> {
  _$UserCompletedWishCopyWithImpl(this._self, this._then);

  final UserCompletedWish _self;
  final $Res Function(UserCompletedWish) _then;

  /// Create a copy of UserCompletedWish
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? wishId = null,
    Object? fromWishlistId = null,
    Object? createdAt = null,
    Object? quantity = null,
    Object? updatedAt = null,
  }) {
    return _then(UserCompletedWish(
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      wishId: null == wishId
          ? _self.wishId
          : wishId // ignore: cast_nullable_to_non_nullable
              as int,
      fromWishlistId: null == fromWishlistId
          ? _self.fromWishlistId
          : fromWishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      quantity: null == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
      updatedAt: null == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// Adds pattern-matching-related methods to [UserCompletedWish].
extension UserCompletedWishPatterns on UserCompletedWish {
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
    TResult Function(_UserCompletedWish value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _UserCompletedWish() when $default != null:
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
    TResult Function(_UserCompletedWish value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserCompletedWish():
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
    TResult? Function(_UserCompletedWish value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserCompletedWish() when $default != null:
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
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'updated_at') DateTime updatedAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _UserCompletedWish() when $default != null:
        return $default(_that.userId, _that.wishId, _that.fromWishlistId,
            _that.createdAt, _that.quantity, _that.updatedAt);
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
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'updated_at') DateTime updatedAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserCompletedWish():
        return $default(_that.userId, _that.wishId, _that.fromWishlistId,
            _that.createdAt, _that.quantity, _that.updatedAt);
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
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'updated_at') DateTime updatedAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserCompletedWish() when $default != null:
        return $default(_that.userId, _that.wishId, _that.fromWishlistId,
            _that.createdAt, _that.quantity, _that.updatedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _UserCompletedWish extends UserCompletedWish {
  const _UserCompletedWish(
      {@JsonKey(name: 'user_id') required this.userId,
      @JsonKey(name: 'wish_id') required this.wishId,
      @JsonKey(name: 'from_wishlist_id') required this.fromWishlistId,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'quantity') required this.quantity,
      @JsonKey(name: 'updated_at') required this.updatedAt})
      : super._();
  factory _UserCompletedWish.fromJson(Map<String, dynamic> json) =>
      _$UserCompletedWishFromJson(json);

  @override
  @JsonKey(name: 'user_id')
  final String userId;
  @override
  @JsonKey(name: 'wish_id')
  final int wishId;
  @override
  @JsonKey(name: 'from_wishlist_id')
  final int fromWishlistId;
  @override
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @override
  @JsonKey(name: 'quantity')
  final int quantity;
  @override
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  /// Create a copy of UserCompletedWish
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$UserCompletedWishCopyWith<_UserCompletedWish> get copyWith =>
      __$UserCompletedWishCopyWithImpl<_UserCompletedWish>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$UserCompletedWishToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _UserCompletedWish &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.wishId, wishId) || other.wishId == wishId) &&
            (identical(other.fromWishlistId, fromWishlistId) ||
                other.fromWishlistId == fromWishlistId) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, userId, wishId, fromWishlistId, createdAt,
        quantity, updatedAt);
  }

  @override
  String toString() {
    return 'UserCompletedWish(userId: $userId, wishId: $wishId, fromWishlistId: $fromWishlistId, createdAt: $createdAt, quantity: $quantity, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$UserCompletedWishCopyWith<$Res>
    implements $UserCompletedWishCopyWith<$Res> {
  factory _$UserCompletedWishCopyWith(
          _UserCompletedWish value, $Res Function(_UserCompletedWish) _then) =
      __$UserCompletedWishCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'quantity') int quantity,
      @JsonKey(name: 'updated_at') DateTime updatedAt});
}

/// @nodoc
class __$UserCompletedWishCopyWithImpl<$Res>
    implements _$UserCompletedWishCopyWith<$Res> {
  __$UserCompletedWishCopyWithImpl(this._self, this._then);

  final _UserCompletedWish _self;
  final $Res Function(_UserCompletedWish) _then;

  /// Create a copy of UserCompletedWish
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? userId = null,
    Object? wishId = null,
    Object? fromWishlistId = null,
    Object? createdAt = null,
    Object? quantity = null,
    Object? updatedAt = null,
  }) {
    return _then(_UserCompletedWish(
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      wishId: null == wishId
          ? _self.wishId
          : wishId // ignore: cast_nullable_to_non_nullable
              as int,
      fromWishlistId: null == fromWishlistId
          ? _self.fromWishlistId
          : fromWishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      quantity: null == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
      updatedAt: null == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

// dart format on
