// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wishlist_invitation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishlistInvitation {
  String get id;
  int get wishlistId;
  String get wishlistName;
  String get wishlistColor;
  String? get wishlistIconUrl;
  String get ownerId;
  String get ownerPseudo;
  String? get ownerAvatarUrl;
  DateTime get createdAt;

  /// Create a copy of WishlistInvitation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishlistInvitationCopyWith<WishlistInvitation> get copyWith =>
      _$WishlistInvitationCopyWithImpl<WishlistInvitation>(
          this as WishlistInvitation, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as WishlistInvitation;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishlistInvitation &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.wishlistId, _this.wishlistId) ||
                other.wishlistId == _this.wishlistId) &&
            (identical(other.wishlistName, _this.wishlistName) ||
                other.wishlistName == _this.wishlistName) &&
            (identical(other.wishlistColor, _this.wishlistColor) ||
                other.wishlistColor == _this.wishlistColor) &&
            (identical(other.wishlistIconUrl, _this.wishlistIconUrl) ||
                other.wishlistIconUrl == _this.wishlistIconUrl) &&
            (identical(other.ownerId, _this.ownerId) ||
                other.ownerId == _this.ownerId) &&
            (identical(other.ownerPseudo, _this.ownerPseudo) ||
                other.ownerPseudo == _this.ownerPseudo) &&
            (identical(other.ownerAvatarUrl, _this.ownerAvatarUrl) ||
                other.ownerAvatarUrl == _this.ownerAvatarUrl) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt));
  }

  @override
  int get hashCode {
    final _this = this as WishlistInvitation;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.wishlistId,
        _this.wishlistName,
        _this.wishlistColor,
        _this.wishlistIconUrl,
        _this.ownerId,
        _this.ownerPseudo,
        _this.ownerAvatarUrl,
        _this.createdAt);
  }

  @override
  String toString() {
    final _this = this as WishlistInvitation;
    return 'WishlistInvitation(id: ${_this.id}, wishlistId: ${_this.wishlistId}, wishlistName: ${_this.wishlistName}, wishlistColor: ${_this.wishlistColor}, wishlistIconUrl: ${_this.wishlistIconUrl}, ownerId: ${_this.ownerId}, ownerPseudo: ${_this.ownerPseudo}, ownerAvatarUrl: ${_this.ownerAvatarUrl}, createdAt: ${_this.createdAt})';
  }
}

/// @nodoc
abstract mixin class $WishlistInvitationCopyWith<$Res> {
  factory $WishlistInvitationCopyWith(
          WishlistInvitation value, $Res Function(WishlistInvitation) _then) =
      _$WishlistInvitationCopyWithImpl;
  @useResult
  $Res call(
      {String id,
      int wishlistId,
      String wishlistName,
      String wishlistColor,
      String? wishlistIconUrl,
      String ownerId,
      String ownerPseudo,
      String? ownerAvatarUrl,
      DateTime createdAt});
}

/// @nodoc
class _$WishlistInvitationCopyWithImpl<$Res>
    implements $WishlistInvitationCopyWith<$Res> {
  _$WishlistInvitationCopyWithImpl(this._self, this._then);

  final WishlistInvitation _self;
  final $Res Function(WishlistInvitation) _then;

  /// Create a copy of WishlistInvitation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? wishlistId = null,
    Object? wishlistName = null,
    Object? wishlistColor = null,
    Object? wishlistIconUrl = freezed,
    Object? ownerId = null,
    Object? ownerPseudo = null,
    Object? ownerAvatarUrl = freezed,
    Object? createdAt = null,
  }) {
    return _then(WishlistInvitation(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistId: null == wishlistId
          ? _self.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      wishlistName: null == wishlistName
          ? _self.wishlistName
          : wishlistName // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistColor: null == wishlistColor
          ? _self.wishlistColor
          : wishlistColor // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistIconUrl: freezed == wishlistIconUrl
          ? _self.wishlistIconUrl
          : wishlistIconUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      ownerId: null == ownerId
          ? _self.ownerId
          : ownerId // ignore: cast_nullable_to_non_nullable
              as String,
      ownerPseudo: null == ownerPseudo
          ? _self.ownerPseudo
          : ownerPseudo // ignore: cast_nullable_to_non_nullable
              as String,
      ownerAvatarUrl: freezed == ownerAvatarUrl
          ? _self.ownerAvatarUrl
          : ownerAvatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishlistInvitation].
extension WishlistInvitationPatterns on WishlistInvitation {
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
    TResult Function(_WishlistInvitation value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistInvitation() when $default != null:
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
    TResult Function(_WishlistInvitation value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistInvitation():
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
    TResult? Function(_WishlistInvitation value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistInvitation() when $default != null:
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
            String id,
            int wishlistId,
            String wishlistName,
            String wishlistColor,
            String? wishlistIconUrl,
            String ownerId,
            String ownerPseudo,
            String? ownerAvatarUrl,
            DateTime createdAt)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistInvitation() when $default != null:
        return $default(
            _that.id,
            _that.wishlistId,
            _that.wishlistName,
            _that.wishlistColor,
            _that.wishlistIconUrl,
            _that.ownerId,
            _that.ownerPseudo,
            _that.ownerAvatarUrl,
            _that.createdAt);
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
            String id,
            int wishlistId,
            String wishlistName,
            String wishlistColor,
            String? wishlistIconUrl,
            String ownerId,
            String ownerPseudo,
            String? ownerAvatarUrl,
            DateTime createdAt)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistInvitation():
        return $default(
            _that.id,
            _that.wishlistId,
            _that.wishlistName,
            _that.wishlistColor,
            _that.wishlistIconUrl,
            _that.ownerId,
            _that.ownerPseudo,
            _that.ownerAvatarUrl,
            _that.createdAt);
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
            String id,
            int wishlistId,
            String wishlistName,
            String wishlistColor,
            String? wishlistIconUrl,
            String ownerId,
            String ownerPseudo,
            String? ownerAvatarUrl,
            DateTime createdAt)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistInvitation() when $default != null:
        return $default(
            _that.id,
            _that.wishlistId,
            _that.wishlistName,
            _that.wishlistColor,
            _that.wishlistIconUrl,
            _that.ownerId,
            _that.ownerPseudo,
            _that.ownerAvatarUrl,
            _that.createdAt);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _WishlistInvitation extends WishlistInvitation {
  const _WishlistInvitation(
      {required this.id,
      required this.wishlistId,
      required this.wishlistName,
      required this.wishlistColor,
      this.wishlistIconUrl,
      required this.ownerId,
      required this.ownerPseudo,
      this.ownerAvatarUrl,
      required this.createdAt})
      : super._();

  @override
  final String id;
  @override
  final int wishlistId;
  @override
  final String wishlistName;
  @override
  final String wishlistColor;
  @override
  final String? wishlistIconUrl;
  @override
  final String ownerId;
  @override
  final String ownerPseudo;
  @override
  final String? ownerAvatarUrl;
  @override
  final DateTime createdAt;

  /// Create a copy of WishlistInvitation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishlistInvitationCopyWith<_WishlistInvitation> get copyWith =>
      __$WishlistInvitationCopyWithImpl<_WishlistInvitation>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishlistInvitation &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.wishlistId, wishlistId) ||
                other.wishlistId == wishlistId) &&
            (identical(other.wishlistName, wishlistName) ||
                other.wishlistName == wishlistName) &&
            (identical(other.wishlistColor, wishlistColor) ||
                other.wishlistColor == wishlistColor) &&
            (identical(other.wishlistIconUrl, wishlistIconUrl) ||
                other.wishlistIconUrl == wishlistIconUrl) &&
            (identical(other.ownerId, ownerId) || other.ownerId == ownerId) &&
            (identical(other.ownerPseudo, ownerPseudo) ||
                other.ownerPseudo == ownerPseudo) &&
            (identical(other.ownerAvatarUrl, ownerAvatarUrl) ||
                other.ownerAvatarUrl == ownerAvatarUrl) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, id, wishlistId, wishlistName, wishlistColor,
        wishlistIconUrl, ownerId, ownerPseudo, ownerAvatarUrl, createdAt);
  }

  @override
  String toString() {
    return 'WishlistInvitation(id: $id, wishlistId: $wishlistId, wishlistName: $wishlistName, wishlistColor: $wishlistColor, wishlistIconUrl: $wishlistIconUrl, ownerId: $ownerId, ownerPseudo: $ownerPseudo, ownerAvatarUrl: $ownerAvatarUrl, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$WishlistInvitationCopyWith<$Res>
    implements $WishlistInvitationCopyWith<$Res> {
  factory _$WishlistInvitationCopyWith(
          _WishlistInvitation value, $Res Function(_WishlistInvitation) _then) =
      __$WishlistInvitationCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String id,
      int wishlistId,
      String wishlistName,
      String wishlistColor,
      String? wishlistIconUrl,
      String ownerId,
      String ownerPseudo,
      String? ownerAvatarUrl,
      DateTime createdAt});
}

/// @nodoc
class __$WishlistInvitationCopyWithImpl<$Res>
    implements _$WishlistInvitationCopyWith<$Res> {
  __$WishlistInvitationCopyWithImpl(this._self, this._then);

  final _WishlistInvitation _self;
  final $Res Function(_WishlistInvitation) _then;

  /// Create a copy of WishlistInvitation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? wishlistId = null,
    Object? wishlistName = null,
    Object? wishlistColor = null,
    Object? wishlistIconUrl = freezed,
    Object? ownerId = null,
    Object? ownerPseudo = null,
    Object? ownerAvatarUrl = freezed,
    Object? createdAt = null,
  }) {
    return _then(_WishlistInvitation(
      id: null == id
          ? _self.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistId: null == wishlistId
          ? _self.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      wishlistName: null == wishlistName
          ? _self.wishlistName
          : wishlistName // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistColor: null == wishlistColor
          ? _self.wishlistColor
          : wishlistColor // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistIconUrl: freezed == wishlistIconUrl
          ? _self.wishlistIconUrl
          : wishlistIconUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      ownerId: null == ownerId
          ? _self.ownerId
          : ownerId // ignore: cast_nullable_to_non_nullable
              as String,
      ownerPseudo: null == ownerPseudo
          ? _self.ownerPseudo
          : ownerPseudo // ignore: cast_nullable_to_non_nullable
              as String,
      ownerAvatarUrl: freezed == ownerAvatarUrl
          ? _self.ownerAvatarUrl
          : ownerAvatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      createdAt: null == createdAt
          ? _self.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

// dart format on
