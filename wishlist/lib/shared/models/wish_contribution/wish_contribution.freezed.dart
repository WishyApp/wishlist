// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wish_contribution.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishContribution {
  @JsonKey(name: 'id')
  String get id;
  @JsonKey(name: 'user_id')
  String get userId;
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
  @JsonKey(name: 'user_pseudo', includeToJson: false)
  String? get userPseudo;
  @JsonKey(name: 'user_avatar_url', includeToJson: false)
  String? get userAvatarUrl;

  /// Create a copy of WishContribution
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishContributionCopyWith<WishContribution> get copyWith =>
      _$WishContributionCopyWithImpl<WishContribution>(
          this as WishContribution, _$identity);

  /// Serializes this WishContribution to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as WishContribution;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishContribution &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.userPseudo, _this.userPseudo) ||
                other.userPseudo == _this.userPseudo) &&
            (identical(other.userAvatarUrl, _this.userAvatarUrl) ||
                other.userAvatarUrl == _this.userAvatarUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as WishContribution;
    return Object.hash(runtimeType, _this.id, _this.userId, _this.createdAt,
        _this.userPseudo, _this.userAvatarUrl);
  }

  @override
  String toString() {
    final _this = this as WishContribution;
    return 'WishContribution(id: ${_this.id}, userId: ${_this.userId}, createdAt: ${_this.createdAt}, userPseudo: ${_this.userPseudo}, userAvatarUrl: ${_this.userAvatarUrl})';
  }
}

/// @nodoc
abstract mixin class $WishContributionCopyWith<$Res> {
  factory $WishContributionCopyWith(
          WishContribution value, $Res Function(WishContribution) _then) =
      _$WishContributionCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'id') String id,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'user_pseudo', includeToJson: false) String? userPseudo,
      @JsonKey(name: 'user_avatar_url', includeToJson: false)
      String? userAvatarUrl});
}

/// @nodoc
class _$WishContributionCopyWithImpl<$Res>
    implements $WishContributionCopyWith<$Res> {
  _$WishContributionCopyWithImpl(this._self, this._then);

  final WishContribution _self;
  final $Res Function(WishContribution) _then;

  /// Create a copy of WishContribution
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? createdAt = null,
    Object? userPseudo = freezed,
    Object? userAvatarUrl = freezed,
  }) {
    return _then(WishContribution(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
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

/// Adds pattern-matching-related methods to [WishContribution].
extension WishContributionPatterns on WishContribution {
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
    TResult Function(_WishContribution value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishContribution() when $default != null:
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
    TResult Function(_WishContribution value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishContribution():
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
    TResult? Function(_WishContribution value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishContribution() when $default != null:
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
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'user_pseudo', includeToJson: false)
            String? userPseudo,
            @JsonKey(name: 'user_avatar_url', includeToJson: false)
            String? userAvatarUrl)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishContribution() when $default != null:
        return $default(_that.id, _that.userId, _that.createdAt,
            _that.userPseudo, _that.userAvatarUrl);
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
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'user_pseudo', includeToJson: false)
            String? userPseudo,
            @JsonKey(name: 'user_avatar_url', includeToJson: false)
            String? userAvatarUrl)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishContribution():
        return $default(_that.id, _that.userId, _that.createdAt,
            _that.userPseudo, _that.userAvatarUrl);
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
            @JsonKey(name: 'user_id') String userId,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'user_pseudo', includeToJson: false)
            String? userPseudo,
            @JsonKey(name: 'user_avatar_url', includeToJson: false)
            String? userAvatarUrl)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishContribution() when $default != null:
        return $default(_that.id, _that.userId, _that.createdAt,
            _that.userPseudo, _that.userAvatarUrl);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WishContribution extends WishContribution {
  const _WishContribution(
      {@JsonKey(name: 'id') required this.id,
      @JsonKey(name: 'user_id') required this.userId,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'user_pseudo', includeToJson: false) this.userPseudo,
      @JsonKey(name: 'user_avatar_url', includeToJson: false)
      this.userAvatarUrl})
      : super._();
  factory _WishContribution.fromJson(Map<String, dynamic> json) =>
      _$WishContributionFromJson(json);

  @override
  @JsonKey(name: 'id')
  final String id;
  @override
  @JsonKey(name: 'user_id')
  final String userId;
  @override
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @override
  @JsonKey(name: 'user_pseudo', includeToJson: false)
  final String? userPseudo;
  @override
  @JsonKey(name: 'user_avatar_url', includeToJson: false)
  final String? userAvatarUrl;

  /// Create a copy of WishContribution
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishContributionCopyWith<_WishContribution> get copyWith =>
      __$WishContributionCopyWithImpl<_WishContribution>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WishContributionToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishContribution &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.userPseudo, userPseudo) ||
                other.userPseudo == userPseudo) &&
            (identical(other.userAvatarUrl, userAvatarUrl) ||
                other.userAvatarUrl == userAvatarUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType, id, userId, createdAt, userPseudo, userAvatarUrl);
  }

  @override
  String toString() {
    return 'WishContribution(id: $id, userId: $userId, createdAt: $createdAt, userPseudo: $userPseudo, userAvatarUrl: $userAvatarUrl)';
  }
}

/// @nodoc
abstract mixin class _$WishContributionCopyWith<$Res>
    implements $WishContributionCopyWith<$Res> {
  factory _$WishContributionCopyWith(
          _WishContribution value, $Res Function(_WishContribution) _then) =
      __$WishContributionCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'id') String id,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'user_pseudo', includeToJson: false) String? userPseudo,
      @JsonKey(name: 'user_avatar_url', includeToJson: false)
      String? userAvatarUrl});
}

/// @nodoc
class __$WishContributionCopyWithImpl<$Res>
    implements _$WishContributionCopyWith<$Res> {
  __$WishContributionCopyWithImpl(this._self, this._then);

  final _WishContribution _self;
  final $Res Function(_WishContribution) _then;

  /// Create a copy of WishContribution
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? createdAt = null,
    Object? userPseudo = freezed,
    Object? userAvatarUrl = freezed,
  }) {
    return _then(_WishContribution(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      userId: null == userId
          ? _self.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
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
