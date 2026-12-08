// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wishlist_collaborator.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishlistCollaborator {
  @JsonKey(name: 'id')
  String get id;
  @JsonKey(name: 'wishlist_id')
  int get wishlistId;
  @JsonKey(name: 'user_id')
  String get userId;
  @JsonKey(name: 'role')
  WishlistRole get role;
  @JsonKey(name: 'status')
  WishlistInvitationStatus get status;
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
  @JsonKey(name: 'profile', includeToJson: false)
  Profile? get profile;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishlistCollaboratorCopyWith<WishlistCollaborator> get copyWith =>
      _$WishlistCollaboratorCopyWithImpl<WishlistCollaborator>(
          this as WishlistCollaborator, _$identity);

  /// Serializes this WishlistCollaborator to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as WishlistCollaborator;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishlistCollaborator &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.wishlistId, _this.wishlistId) ||
                other.wishlistId == _this.wishlistId) &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.role, _this.role) || other.role == _this.role) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.profile, _this.profile) ||
                other.profile == _this.profile));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as WishlistCollaborator;
    return Object.hash(runtimeType, _this.id, _this.wishlistId, _this.userId,
        _this.role, _this.status, _this.createdAt, _this.profile);
  }

  @override
  String toString() {
    final _this = this as WishlistCollaborator;
    return 'WishlistCollaborator(id: ${_this.id}, wishlistId: ${_this.wishlistId}, userId: ${_this.userId}, role: ${_this.role}, status: ${_this.status}, createdAt: ${_this.createdAt}, profile: ${_this.profile})';
  }
}

/// @nodoc
abstract mixin class $WishlistCollaboratorCopyWith<$Res> {
  factory $WishlistCollaboratorCopyWith(WishlistCollaborator value,
          $Res Function(WishlistCollaborator) _then) =
      _$WishlistCollaboratorCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'id') String id,
      @JsonKey(name: 'wishlist_id') int wishlistId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'role') WishlistRole role,
      @JsonKey(name: 'status') WishlistInvitationStatus status,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'profile', includeToJson: false) Profile? profile});
}

/// @nodoc
class _$WishlistCollaboratorCopyWithImpl<$Res>
    implements $WishlistCollaboratorCopyWith<$Res> {
  _$WishlistCollaboratorCopyWithImpl(this._self, this._then);

  final WishlistCollaborator _self;
  final $Res Function(WishlistCollaborator) _then;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? wishlistId = null,
    Object? userId = null,
    Object? role = null,
    Object? status = null,
    Object? createdAt = null,
    Object? profile = freezed,
  }) {
    return _then(WishlistCollaborator(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistId: null == wishlistId
          ? _self.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _self.role
          : role // ignore: cast_nullable_to_non_nullable
              as WishlistRole,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as WishlistInvitationStatus,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      profile: freezed == profile
          ? _self.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as Profile?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishlistCollaborator].
extension WishlistCollaboratorPatterns on WishlistCollaborator {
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
    TResult Function(_WishlistCollaborator value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistCollaborator() when $default != null:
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
    TResult Function(_WishlistCollaborator value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCollaborator():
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
    TResult? Function(_WishlistCollaborator value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCollaborator() when $default != null:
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
            @JsonKey(name: 'id') String id,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'role') WishlistRole role,
            @JsonKey(name: 'status') WishlistInvitationStatus status,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'profile', includeToJson: false) Profile? profile)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistCollaborator() when $default != null:
        return $default(_that.id, _that.wishlistId, _that.userId, _that.role,
            _that.status, _that.createdAt, _that.profile);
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
            @JsonKey(name: 'id') String id,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'role') WishlistRole role,
            @JsonKey(name: 'status') WishlistInvitationStatus status,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'profile', includeToJson: false) Profile? profile)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCollaborator():
        return $default(_that.id, _that.wishlistId, _that.userId, _that.role,
            _that.status, _that.createdAt, _that.profile);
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
            @JsonKey(name: 'id') String id,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'role') WishlistRole role,
            @JsonKey(name: 'status') WishlistInvitationStatus status,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'profile', includeToJson: false) Profile? profile)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCollaborator() when $default != null:
        return $default(_that.id, _that.wishlistId, _that.userId, _that.role,
            _that.status, _that.createdAt, _that.profile);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WishlistCollaborator extends WishlistCollaborator {
  const _WishlistCollaborator(
      {@JsonKey(name: 'id') required this.id,
      @JsonKey(name: 'wishlist_id') required this.wishlistId,
      @JsonKey(name: 'user_id') required this.userId,
      @JsonKey(name: 'role') this.role = WishlistRole.editor,
      @JsonKey(name: 'status') required this.status,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'profile', includeToJson: false) this.profile})
      : super._();
  factory _WishlistCollaborator.fromJson(Map<String, dynamic> json) =>
      _$WishlistCollaboratorFromJson(json);

  @override
  @JsonKey(name: 'id')
  final String id;
  @override
  @JsonKey(name: 'wishlist_id')
  final int wishlistId;
  @override
  @JsonKey(name: 'user_id')
  final String userId;
  @override
  @JsonKey(name: 'role')
  final WishlistRole role;
  @override
  @JsonKey(name: 'status')
  final WishlistInvitationStatus status;
  @override
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @override
  @JsonKey(name: 'profile', includeToJson: false)
  final Profile? profile;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishlistCollaboratorCopyWith<_WishlistCollaborator> get copyWith =>
      __$WishlistCollaboratorCopyWithImpl<_WishlistCollaborator>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WishlistCollaboratorToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishlistCollaborator &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.wishlistId, wishlistId) ||
                other.wishlistId == wishlistId) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.role, role) || other.role == role) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.profile, profile) || other.profile == profile));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType, id, wishlistId, userId, role, status, createdAt, profile);
  }

  @override
  String toString() {
    return 'WishlistCollaborator(id: $id, wishlistId: $wishlistId, userId: $userId, role: $role, status: $status, createdAt: $createdAt, profile: $profile)';
  }
}

/// @nodoc
abstract mixin class _$WishlistCollaboratorCopyWith<$Res>
    implements $WishlistCollaboratorCopyWith<$Res> {
  factory _$WishlistCollaboratorCopyWith(_WishlistCollaborator value,
          $Res Function(_WishlistCollaborator) _then) =
      __$WishlistCollaboratorCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'id') String id,
      @JsonKey(name: 'wishlist_id') int wishlistId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'role') WishlistRole role,
      @JsonKey(name: 'status') WishlistInvitationStatus status,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'profile', includeToJson: false) Profile? profile});
}

/// @nodoc
class __$WishlistCollaboratorCopyWithImpl<$Res>
    implements _$WishlistCollaboratorCopyWith<$Res> {
  __$WishlistCollaboratorCopyWithImpl(this._self, this._then);

  final _WishlistCollaborator _self;
  final $Res Function(_WishlistCollaborator) _then;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? wishlistId = null,
    Object? userId = null,
    Object? role = null,
    Object? status = null,
    Object? createdAt = null,
    Object? profile = freezed,
  }) {
    return _then(_WishlistCollaborator(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistId: null == wishlistId
          ? _self.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _self.role
          : role // ignore: cast_nullable_to_non_nullable
              as WishlistRole,
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as WishlistInvitationStatus,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      profile: freezed == profile
          ? _self.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as Profile?,
    ));
  }
}

// dart format on
