// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'friend_details.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FriendDetails {
  @JsonKey(name: 'app_user')
  AppUser get appUser;
  @JsonKey(name: 'mutual_friends')
  ISet<AppUser> get mutualFriends;
  @JsonKey(name: 'public_wishlists')
  IList<Wishlist> get publicWishlists;
  @JsonKey(name: 'nb_wishlists')
  int get nbWishlists;
  @JsonKey(name: 'nb_wishs')
  int get nbWishs;

  /// Create a copy of FriendDetails
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $FriendDetailsCopyWith<FriendDetails> get copyWith =>
      _$FriendDetailsCopyWithImpl<FriendDetails>(
          this as FriendDetails, _$identity);

  /// Serializes this FriendDetails to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as FriendDetails;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is FriendDetails &&
            (identical(other.appUser, _this.appUser) ||
                other.appUser == _this.appUser) &&
            const DeepCollectionEquality()
                .equals(other.mutualFriends, _this.mutualFriends) &&
            const DeepCollectionEquality()
                .equals(other.publicWishlists, _this.publicWishlists) &&
            (identical(other.nbWishlists, _this.nbWishlists) ||
                other.nbWishlists == _this.nbWishlists) &&
            (identical(other.nbWishs, _this.nbWishs) ||
                other.nbWishs == _this.nbWishs));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as FriendDetails;
    return Object.hash(
        runtimeType,
        _this.appUser,
        const DeepCollectionEquality().hash(_this.mutualFriends),
        const DeepCollectionEquality().hash(_this.publicWishlists),
        _this.nbWishlists,
        _this.nbWishs);
  }

  @override
  String toString() {
    final _this = this as FriendDetails;
    return 'FriendDetails(appUser: ${_this.appUser}, mutualFriends: ${_this.mutualFriends}, publicWishlists: ${_this.publicWishlists}, nbWishlists: ${_this.nbWishlists}, nbWishs: ${_this.nbWishs})';
  }
}

/// @nodoc
abstract mixin class $FriendDetailsCopyWith<$Res> {
  factory $FriendDetailsCopyWith(
          FriendDetails value, $Res Function(FriendDetails) _then) =
      _$FriendDetailsCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'app_user') AppUser appUser,
      @JsonKey(name: 'mutual_friends') ISet<AppUser> mutualFriends,
      @JsonKey(name: 'public_wishlists') IList<Wishlist> publicWishlists,
      @JsonKey(name: 'nb_wishlists') int nbWishlists,
      @JsonKey(name: 'nb_wishs') int nbWishs});
}

/// @nodoc
class _$FriendDetailsCopyWithImpl<$Res>
    implements $FriendDetailsCopyWith<$Res> {
  _$FriendDetailsCopyWithImpl(this._self, this._then);

  final FriendDetails _self;
  final $Res Function(FriendDetails) _then;

  /// Create a copy of FriendDetails
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? appUser = null,
    Object? mutualFriends = null,
    Object? publicWishlists = null,
    Object? nbWishlists = null,
    Object? nbWishs = null,
  }) {
    return _then(FriendDetails(
      appUser: null == appUser
          ? _self.appUser
          : appUser // ignore: cast_nullable_to_non_nullable
              as AppUser,
      mutualFriends: null == mutualFriends
          ? _self.mutualFriends
          : mutualFriends // ignore: cast_nullable_to_non_nullable
              as ISet<AppUser>,
      publicWishlists: null == publicWishlists
          ? _self.publicWishlists
          : publicWishlists // ignore: cast_nullable_to_non_nullable
              as IList<Wishlist>,
      nbWishlists: null == nbWishlists
          ? _self.nbWishlists
          : nbWishlists // ignore: cast_nullable_to_non_nullable
              as int,
      nbWishs: null == nbWishs
          ? _self.nbWishs
          : nbWishs // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// Adds pattern-matching-related methods to [FriendDetails].
extension FriendDetailsPatterns on FriendDetails {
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
    TResult Function(_FriendDetails value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _FriendDetails() when $default != null:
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
    TResult Function(_FriendDetails value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _FriendDetails():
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
    TResult? Function(_FriendDetails value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _FriendDetails() when $default != null:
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
            @JsonKey(name: 'app_user') AppUser appUser,
            @JsonKey(name: 'mutual_friends') ISet<AppUser> mutualFriends,
            @JsonKey(name: 'public_wishlists') IList<Wishlist> publicWishlists,
            @JsonKey(name: 'nb_wishlists') int nbWishlists,
            @JsonKey(name: 'nb_wishs') int nbWishs)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _FriendDetails() when $default != null:
        return $default(_that.appUser, _that.mutualFriends,
            _that.publicWishlists, _that.nbWishlists, _that.nbWishs);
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
            @JsonKey(name: 'app_user') AppUser appUser,
            @JsonKey(name: 'mutual_friends') ISet<AppUser> mutualFriends,
            @JsonKey(name: 'public_wishlists') IList<Wishlist> publicWishlists,
            @JsonKey(name: 'nb_wishlists') int nbWishlists,
            @JsonKey(name: 'nb_wishs') int nbWishs)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _FriendDetails():
        return $default(_that.appUser, _that.mutualFriends,
            _that.publicWishlists, _that.nbWishlists, _that.nbWishs);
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
            @JsonKey(name: 'app_user') AppUser appUser,
            @JsonKey(name: 'mutual_friends') ISet<AppUser> mutualFriends,
            @JsonKey(name: 'public_wishlists') IList<Wishlist> publicWishlists,
            @JsonKey(name: 'nb_wishlists') int nbWishlists,
            @JsonKey(name: 'nb_wishs') int nbWishs)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _FriendDetails() when $default != null:
        return $default(_that.appUser, _that.mutualFriends,
            _that.publicWishlists, _that.nbWishlists, _that.nbWishs);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _FriendDetails extends FriendDetails {
  const _FriendDetails(
      {@JsonKey(name: 'app_user') required this.appUser,
      @JsonKey(name: 'mutual_friends') required this.mutualFriends,
      @JsonKey(name: 'public_wishlists') required this.publicWishlists,
      @JsonKey(name: 'nb_wishlists') required this.nbWishlists,
      @JsonKey(name: 'nb_wishs') required this.nbWishs})
      : super._();
  factory _FriendDetails.fromJson(Map<String, dynamic> json) =>
      _$FriendDetailsFromJson(json);

  @override
  @JsonKey(name: 'app_user')
  final AppUser appUser;
  @override
  @JsonKey(name: 'mutual_friends')
  final ISet<AppUser> mutualFriends;
  @override
  @JsonKey(name: 'public_wishlists')
  final IList<Wishlist> publicWishlists;
  @override
  @JsonKey(name: 'nb_wishlists')
  final int nbWishlists;
  @override
  @JsonKey(name: 'nb_wishs')
  final int nbWishs;

  /// Create a copy of FriendDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$FriendDetailsCopyWith<_FriendDetails> get copyWith =>
      __$FriendDetailsCopyWithImpl<_FriendDetails>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$FriendDetailsToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _FriendDetails &&
            (identical(other.appUser, appUser) || other.appUser == appUser) &&
            const DeepCollectionEquality()
                .equals(other.mutualFriends, mutualFriends) &&
            const DeepCollectionEquality()
                .equals(other.publicWishlists, publicWishlists) &&
            (identical(other.nbWishlists, nbWishlists) ||
                other.nbWishlists == nbWishlists) &&
            (identical(other.nbWishs, nbWishs) || other.nbWishs == nbWishs));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        appUser,
        const DeepCollectionEquality().hash(mutualFriends),
        const DeepCollectionEquality().hash(publicWishlists),
        nbWishlists,
        nbWishs);
  }

  @override
  String toString() {
    return 'FriendDetails(appUser: $appUser, mutualFriends: $mutualFriends, publicWishlists: $publicWishlists, nbWishlists: $nbWishlists, nbWishs: $nbWishs)';
  }
}

/// @nodoc
abstract mixin class _$FriendDetailsCopyWith<$Res>
    implements $FriendDetailsCopyWith<$Res> {
  factory _$FriendDetailsCopyWith(
          _FriendDetails value, $Res Function(_FriendDetails) _then) =
      __$FriendDetailsCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'app_user') AppUser appUser,
      @JsonKey(name: 'mutual_friends') ISet<AppUser> mutualFriends,
      @JsonKey(name: 'public_wishlists') IList<Wishlist> publicWishlists,
      @JsonKey(name: 'nb_wishlists') int nbWishlists,
      @JsonKey(name: 'nb_wishs') int nbWishs});
}

/// @nodoc
class __$FriendDetailsCopyWithImpl<$Res>
    implements _$FriendDetailsCopyWith<$Res> {
  __$FriendDetailsCopyWithImpl(this._self, this._then);

  final _FriendDetails _self;
  final $Res Function(_FriendDetails) _then;

  /// Create a copy of FriendDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? appUser = null,
    Object? mutualFriends = null,
    Object? publicWishlists = null,
    Object? nbWishlists = null,
    Object? nbWishs = null,
  }) {
    return _then(_FriendDetails(
      appUser: null == appUser
          ? _self.appUser
          : appUser // ignore: cast_nullable_to_non_nullable
              as AppUser,
      mutualFriends: null == mutualFriends
          ? _self.mutualFriends
          : mutualFriends // ignore: cast_nullable_to_non_nullable
              as ISet<AppUser>,
      publicWishlists: null == publicWishlists
          ? _self.publicWishlists
          : publicWishlists // ignore: cast_nullable_to_non_nullable
              as IList<Wishlist>,
      nbWishlists: null == nbWishlists
          ? _self.nbWishlists
          : nbWishlists // ignore: cast_nullable_to_non_nullable
              as int,
      nbWishs: null == nbWishs
          ? _self.nbWishs
          : nbWishs // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

// dart format on
