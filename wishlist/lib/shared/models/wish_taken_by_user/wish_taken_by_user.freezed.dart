// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wish_taken_by_user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishTakenByUser {
  @JsonKey(name: 'wish_id')
  int get wishId;
  @JsonKey(name: 'user_id')
  String get userId;
  @JsonKey(name: 'quantity')
  int get quantity;
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
  @JsonKey(name: 'updated_at')
  DateTime get updatedAt;
  @JsonKey(name: 'user_pseudo', includeToJson: false)
  String? get userPseudo;
  @JsonKey(name: 'user_avatar_url', includeToJson: false)
  String? get userAvatarUrl;

  /// Create a copy of WishTakenByUser
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishTakenByUserCopyWith<WishTakenByUser> get copyWith =>
      _$WishTakenByUserCopyWithImpl<WishTakenByUser>(
          this as WishTakenByUser, _$identity);

  /// Serializes this WishTakenByUser to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as WishTakenByUser;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishTakenByUser &&
            (identical(other.wishId, _this.wishId) ||
                other.wishId == _this.wishId) &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.quantity, _this.quantity) ||
                other.quantity == _this.quantity) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.updatedAt, _this.updatedAt) ||
                other.updatedAt == _this.updatedAt) &&
            (identical(other.userPseudo, _this.userPseudo) ||
                other.userPseudo == _this.userPseudo) &&
            (identical(other.userAvatarUrl, _this.userAvatarUrl) ||
                other.userAvatarUrl == _this.userAvatarUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as WishTakenByUser;
    return Object.hash(
        runtimeType,
        _this.wishId,
        _this.userId,
        _this.quantity,
        _this.createdAt,
        _this.updatedAt,
        _this.userPseudo,
        _this.userAvatarUrl);
  }

  @override
  String toString() {
    final _this = this as WishTakenByUser;
    return 'WishTakenByUser(wishId: ${_this.wishId}, userId: ${_this.userId}, quantity: ${_this.quantity}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, userPseudo: ${_this.userPseudo}, userAvatarUrl: ${_this.userAvatarUrl})';
  }
}

/// @nodoc
abstract mixin class $WishTakenByUserCopyWith<$Res> {
  factory $WishTakenByUserCopyWith(
          WishTakenByUser value, $Res Function(WishTakenByUser) _then) =
      _$WishTakenByUserCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'quantity') int quantity,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'updated_at') DateTime updatedAt,
      @JsonKey(name: 'user_pseudo', includeToJson: false) String? userPseudo,
      @JsonKey(name: 'user_avatar_url', includeToJson: false)
      String? userAvatarUrl});
}

/// @nodoc
class _$WishTakenByUserCopyWithImpl<$Res>
    implements $WishTakenByUserCopyWith<$Res> {
  _$WishTakenByUserCopyWithImpl(this._self, this._then);

  final WishTakenByUser _self;
  final $Res Function(WishTakenByUser) _then;

  /// Create a copy of WishTakenByUser
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? wishId = null,
    Object? userId = null,
    Object? quantity = null,
    Object? createdAt = null,
    Object? updatedAt = null,
    Object? userPseudo = freezed,
    Object? userAvatarUrl = freezed,
  }) {
    return _then(WishTakenByUser(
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
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      updatedAt: null == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      userPseudo: freezed == userPseudo
          ? _self.userPseudo
          : userPseudo // ignore: cast_nullable_to_non_nullable
              as String?,
      userAvatarUrl: freezed == userAvatarUrl
          ? _self.userAvatarUrl
          : userAvatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishTakenByUser].
extension WishTakenByUserPatterns on WishTakenByUser {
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
    TResult Function(_WishTakenByUser value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUser() when $default != null:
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
    TResult Function(_WishTakenByUser value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUser():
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
    TResult? Function(_WishTakenByUser value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUser() when $default != null:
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
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'user_pseudo', includeToJson: false)
            String? userPseudo,
            @JsonKey(name: 'user_avatar_url', includeToJson: false)
            String? userAvatarUrl)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUser() when $default != null:
        return $default(
            _that.wishId,
            _that.userId,
            _that.quantity,
            _that.createdAt,
            _that.updatedAt,
            _that.userPseudo,
            _that.userAvatarUrl);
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
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'user_pseudo', includeToJson: false)
            String? userPseudo,
            @JsonKey(name: 'user_avatar_url', includeToJson: false)
            String? userAvatarUrl)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUser():
        return $default(
            _that.wishId,
            _that.userId,
            _that.quantity,
            _that.createdAt,
            _that.updatedAt,
            _that.userPseudo,
            _that.userAvatarUrl);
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
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'user_pseudo', includeToJson: false)
            String? userPseudo,
            @JsonKey(name: 'user_avatar_url', includeToJson: false)
            String? userAvatarUrl)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishTakenByUser() when $default != null:
        return $default(
            _that.wishId,
            _that.userId,
            _that.quantity,
            _that.createdAt,
            _that.updatedAt,
            _that.userPseudo,
            _that.userAvatarUrl);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WishTakenByUser extends WishTakenByUser {
  const _WishTakenByUser(
      {@JsonKey(name: 'wish_id') required this.wishId,
      @JsonKey(name: 'user_id') required this.userId,
      @JsonKey(name: 'quantity') required this.quantity,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'updated_at') required this.updatedAt,
      @JsonKey(name: 'user_pseudo', includeToJson: false) this.userPseudo,
      @JsonKey(name: 'user_avatar_url', includeToJson: false)
      this.userAvatarUrl})
      : super._();
  factory _WishTakenByUser.fromJson(Map<String, dynamic> json) =>
      _$WishTakenByUserFromJson(json);

  @override
  @JsonKey(name: 'wish_id')
  final int wishId;
  @override
  @JsonKey(name: 'user_id')
  final String userId;
  @override
  @JsonKey(name: 'quantity')
  final int quantity;
  @override
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @override
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;
  @override
  @JsonKey(name: 'user_pseudo', includeToJson: false)
  final String? userPseudo;
  @override
  @JsonKey(name: 'user_avatar_url', includeToJson: false)
  final String? userAvatarUrl;

  /// Create a copy of WishTakenByUser
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishTakenByUserCopyWith<_WishTakenByUser> get copyWith =>
      __$WishTakenByUserCopyWithImpl<_WishTakenByUser>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WishTakenByUserToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishTakenByUser &&
            (identical(other.wishId, wishId) || other.wishId == wishId) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.userPseudo, userPseudo) ||
                other.userPseudo == userPseudo) &&
            (identical(other.userAvatarUrl, userAvatarUrl) ||
                other.userAvatarUrl == userAvatarUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, wishId, userId, quantity, createdAt,
        updatedAt, userPseudo, userAvatarUrl);
  }

  @override
  String toString() {
    return 'WishTakenByUser(wishId: $wishId, userId: $userId, quantity: $quantity, createdAt: $createdAt, updatedAt: $updatedAt, userPseudo: $userPseudo, userAvatarUrl: $userAvatarUrl)';
  }
}

/// @nodoc
abstract mixin class _$WishTakenByUserCopyWith<$Res>
    implements $WishTakenByUserCopyWith<$Res> {
  factory _$WishTakenByUserCopyWith(
          _WishTakenByUser value, $Res Function(_WishTakenByUser) _then) =
      __$WishTakenByUserCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'quantity') int quantity,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'updated_at') DateTime updatedAt,
      @JsonKey(name: 'user_pseudo', includeToJson: false) String? userPseudo,
      @JsonKey(name: 'user_avatar_url', includeToJson: false)
      String? userAvatarUrl});
}

/// @nodoc
class __$WishTakenByUserCopyWithImpl<$Res>
    implements _$WishTakenByUserCopyWith<$Res> {
  __$WishTakenByUserCopyWithImpl(this._self, this._then);

  final _WishTakenByUser _self;
  final $Res Function(_WishTakenByUser) _then;

  /// Create a copy of WishTakenByUser
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? wishId = null,
    Object? userId = null,
    Object? quantity = null,
    Object? createdAt = null,
    Object? updatedAt = null,
    Object? userPseudo = freezed,
    Object? userAvatarUrl = freezed,
  }) {
    return _then(_WishTakenByUser(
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
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      updatedAt: null == updatedAt
          ? _self.updatedAt
          : updatedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      userPseudo: freezed == userPseudo
          ? _self.userPseudo
          : userPseudo // ignore: cast_nullable_to_non_nullable
              as String?,
      userAvatarUrl: freezed == userAvatarUrl
          ? _self.userAvatarUrl
          : userAvatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
