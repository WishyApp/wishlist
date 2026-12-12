// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'completed_wish_with_details.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CompletedWishWithDetails {
  Wish get wish;
  @JsonKey(name: 'from_wishlist_id')
  int get fromWishlistId;
  @JsonKey(name: 'from_wishlist_name')
  String get fromWishlistName;
  @JsonKey(name: 'owner_pseudo')
  String get ownerPseudo;
  @JsonKey(name: 'owner_id')
  String get ownerId;
  @JsonKey(name: 'owner_avatar_url')
  String? get ownerAvatarUrl;

  /// The day the wish was received (local midnight)
  @JsonKey(name: 'completed_at')
  DateTime get completedAt;
  @JsonKey(name: 'quantity')
  int get quantity;

  /// Who marked the wish as received: the user, or another member of a
  /// collaborative wishlist. Null once that account is deleted.
  @JsonKey(name: 'completed_by')
  String? get completedBy;

  /// The wish comes from a collaborative wishlist (an accepted
  /// collaborator): every member received it.
  @JsonKey(name: 'from_collaborative_wishlist')
  bool get isFromCollaborativeWishlist;

  /// Its wishlist has collaborators, invitations included: the database
  /// refuses to restore it to another wishlist.
  @JsonKey(name: 'from_wishlist_with_collaborators')
  bool get isFromWishlistWithCollaborators;

  /// Create a copy of CompletedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CompletedWishWithDetailsCopyWith<CompletedWishWithDetails> get copyWith =>
      _$CompletedWishWithDetailsCopyWithImpl<CompletedWishWithDetails>(
          this as CompletedWishWithDetails, _$identity);

  /// Serializes this CompletedWishWithDetails to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as CompletedWishWithDetails;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CompletedWishWithDetails &&
            (identical(other.wish, _this.wish) || other.wish == _this.wish) &&
            (identical(other.fromWishlistId, _this.fromWishlistId) ||
                other.fromWishlistId == _this.fromWishlistId) &&
            (identical(other.fromWishlistName, _this.fromWishlistName) ||
                other.fromWishlistName == _this.fromWishlistName) &&
            (identical(other.ownerPseudo, _this.ownerPseudo) ||
                other.ownerPseudo == _this.ownerPseudo) &&
            (identical(other.ownerId, _this.ownerId) ||
                other.ownerId == _this.ownerId) &&
            (identical(other.ownerAvatarUrl, _this.ownerAvatarUrl) ||
                other.ownerAvatarUrl == _this.ownerAvatarUrl) &&
            (identical(other.completedAt, _this.completedAt) ||
                other.completedAt == _this.completedAt) &&
            (identical(other.quantity, _this.quantity) ||
                other.quantity == _this.quantity) &&
            (identical(other.completedBy, _this.completedBy) ||
                other.completedBy == _this.completedBy) &&
            (identical(other.isFromCollaborativeWishlist,
                    _this.isFromCollaborativeWishlist) ||
                other.isFromCollaborativeWishlist ==
                    _this.isFromCollaborativeWishlist) &&
            (identical(other.isFromWishlistWithCollaborators,
                    _this.isFromWishlistWithCollaborators) ||
                other.isFromWishlistWithCollaborators ==
                    _this.isFromWishlistWithCollaborators));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as CompletedWishWithDetails;
    return Object.hash(
        runtimeType,
        _this.wish,
        _this.fromWishlistId,
        _this.fromWishlistName,
        _this.ownerPseudo,
        _this.ownerId,
        _this.ownerAvatarUrl,
        _this.completedAt,
        _this.quantity,
        _this.completedBy,
        _this.isFromCollaborativeWishlist,
        _this.isFromWishlistWithCollaborators);
  }

  @override
  String toString() {
    final _this = this as CompletedWishWithDetails;
    return 'CompletedWishWithDetails(wish: ${_this.wish}, fromWishlistId: ${_this.fromWishlistId}, fromWishlistName: ${_this.fromWishlistName}, ownerPseudo: ${_this.ownerPseudo}, ownerId: ${_this.ownerId}, ownerAvatarUrl: ${_this.ownerAvatarUrl}, completedAt: ${_this.completedAt}, quantity: ${_this.quantity}, completedBy: ${_this.completedBy}, isFromCollaborativeWishlist: ${_this.isFromCollaborativeWishlist}, isFromWishlistWithCollaborators: ${_this.isFromWishlistWithCollaborators})';
  }
}

/// @nodoc
abstract mixin class $CompletedWishWithDetailsCopyWith<$Res> {
  factory $CompletedWishWithDetailsCopyWith(CompletedWishWithDetails value,
          $Res Function(CompletedWishWithDetails) _then) =
      _$CompletedWishWithDetailsCopyWithImpl;
  @useResult
  $Res call(
      {Wish wish,
      @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
      @JsonKey(name: 'from_wishlist_name') String fromWishlistName,
      @JsonKey(name: 'owner_pseudo') String ownerPseudo,
      @JsonKey(name: 'owner_id') String ownerId,
      @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
      @JsonKey(name: 'completed_at') DateTime completedAt,
      @JsonKey(name: 'quantity') int quantity,
      @JsonKey(name: 'completed_by') String? completedBy,
      @JsonKey(name: 'from_collaborative_wishlist')
      bool isFromCollaborativeWishlist,
      @JsonKey(name: 'from_wishlist_with_collaborators')
      bool isFromWishlistWithCollaborators});
}

/// @nodoc
class _$CompletedWishWithDetailsCopyWithImpl<$Res>
    implements $CompletedWishWithDetailsCopyWith<$Res> {
  _$CompletedWishWithDetailsCopyWithImpl(this._self, this._then);

  final CompletedWishWithDetails _self;
  final $Res Function(CompletedWishWithDetails) _then;

  /// Create a copy of CompletedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? wish = null,
    Object? fromWishlistId = null,
    Object? fromWishlistName = null,
    Object? ownerPseudo = null,
    Object? ownerId = null,
    Object? ownerAvatarUrl = freezed,
    Object? completedAt = null,
    Object? quantity = null,
    Object? completedBy = freezed,
    Object? isFromCollaborativeWishlist = null,
    Object? isFromWishlistWithCollaborators = null,
  }) {
    return _then(CompletedWishWithDetails(
      wish: null == wish
          ? _self.wish
          : wish // ignore: cast_nullable_to_non_nullable
              as Wish,
      fromWishlistId: null == fromWishlistId
          ? _self.fromWishlistId
          : fromWishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      fromWishlistName: null == fromWishlistName
          ? _self.fromWishlistName
          : fromWishlistName // ignore: cast_nullable_to_non_nullable
              as String,
      ownerPseudo: null == ownerPseudo
          ? _self.ownerPseudo
          : ownerPseudo // ignore: cast_nullable_to_non_nullable
              as String,
      ownerId: null == ownerId
          ? _self.ownerId
          : ownerId // ignore: cast_nullable_to_non_nullable
              as String,
      ownerAvatarUrl: freezed == ownerAvatarUrl
          ? _self.ownerAvatarUrl
          : ownerAvatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      completedAt: null == completedAt
          ? _self.completedAt
          : completedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      quantity: null == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
      completedBy: freezed == completedBy
          ? _self.completedBy
          : completedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      isFromCollaborativeWishlist: null == isFromCollaborativeWishlist
          ? _self.isFromCollaborativeWishlist
          : isFromCollaborativeWishlist // ignore: cast_nullable_to_non_nullable
              as bool,
      isFromWishlistWithCollaborators: null == isFromWishlistWithCollaborators
          ? _self.isFromWishlistWithCollaborators
          : isFromWishlistWithCollaborators // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// Adds pattern-matching-related methods to [CompletedWishWithDetails].
extension CompletedWishWithDetailsPatterns on CompletedWishWithDetails {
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
    TResult Function(_CompletedWishWithDetails value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _CompletedWishWithDetails() when $default != null:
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
    TResult Function(_CompletedWishWithDetails value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CompletedWishWithDetails():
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
    TResult? Function(_CompletedWishWithDetails value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CompletedWishWithDetails() when $default != null:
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
            Wish wish,
            @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
            @JsonKey(name: 'from_wishlist_name') String fromWishlistName,
            @JsonKey(name: 'owner_pseudo') String ownerPseudo,
            @JsonKey(name: 'owner_id') String ownerId,
            @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
            @JsonKey(name: 'completed_at') DateTime completedAt,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'completed_by') String? completedBy,
            @JsonKey(name: 'from_collaborative_wishlist')
            bool isFromCollaborativeWishlist,
            @JsonKey(name: 'from_wishlist_with_collaborators')
            bool isFromWishlistWithCollaborators)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _CompletedWishWithDetails() when $default != null:
        return $default(
            _that.wish,
            _that.fromWishlistId,
            _that.fromWishlistName,
            _that.ownerPseudo,
            _that.ownerId,
            _that.ownerAvatarUrl,
            _that.completedAt,
            _that.quantity,
            _that.completedBy,
            _that.isFromCollaborativeWishlist,
            _that.isFromWishlistWithCollaborators);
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
            Wish wish,
            @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
            @JsonKey(name: 'from_wishlist_name') String fromWishlistName,
            @JsonKey(name: 'owner_pseudo') String ownerPseudo,
            @JsonKey(name: 'owner_id') String ownerId,
            @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
            @JsonKey(name: 'completed_at') DateTime completedAt,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'completed_by') String? completedBy,
            @JsonKey(name: 'from_collaborative_wishlist')
            bool isFromCollaborativeWishlist,
            @JsonKey(name: 'from_wishlist_with_collaborators')
            bool isFromWishlistWithCollaborators)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CompletedWishWithDetails():
        return $default(
            _that.wish,
            _that.fromWishlistId,
            _that.fromWishlistName,
            _that.ownerPseudo,
            _that.ownerId,
            _that.ownerAvatarUrl,
            _that.completedAt,
            _that.quantity,
            _that.completedBy,
            _that.isFromCollaborativeWishlist,
            _that.isFromWishlistWithCollaborators);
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
            Wish wish,
            @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
            @JsonKey(name: 'from_wishlist_name') String fromWishlistName,
            @JsonKey(name: 'owner_pseudo') String ownerPseudo,
            @JsonKey(name: 'owner_id') String ownerId,
            @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
            @JsonKey(name: 'completed_at') DateTime completedAt,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'completed_by') String? completedBy,
            @JsonKey(name: 'from_collaborative_wishlist')
            bool isFromCollaborativeWishlist,
            @JsonKey(name: 'from_wishlist_with_collaborators')
            bool isFromWishlistWithCollaborators)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _CompletedWishWithDetails() when $default != null:
        return $default(
            _that.wish,
            _that.fromWishlistId,
            _that.fromWishlistName,
            _that.ownerPseudo,
            _that.ownerId,
            _that.ownerAvatarUrl,
            _that.completedAt,
            _that.quantity,
            _that.completedBy,
            _that.isFromCollaborativeWishlist,
            _that.isFromWishlistWithCollaborators);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _CompletedWishWithDetails extends CompletedWishWithDetails {
  const _CompletedWishWithDetails(
      {required this.wish,
      @JsonKey(name: 'from_wishlist_id') required this.fromWishlistId,
      @JsonKey(name: 'from_wishlist_name') required this.fromWishlistName,
      @JsonKey(name: 'owner_pseudo') required this.ownerPseudo,
      @JsonKey(name: 'owner_id') required this.ownerId,
      @JsonKey(name: 'owner_avatar_url') this.ownerAvatarUrl,
      @JsonKey(name: 'completed_at') required this.completedAt,
      @JsonKey(name: 'quantity') required this.quantity,
      @JsonKey(name: 'completed_by') this.completedBy,
      @JsonKey(name: 'from_collaborative_wishlist')
      this.isFromCollaborativeWishlist = false,
      @JsonKey(name: 'from_wishlist_with_collaborators')
      this.isFromWishlistWithCollaborators = false})
      : super._();
  factory _CompletedWishWithDetails.fromJson(Map<String, dynamic> json) =>
      _$CompletedWishWithDetailsFromJson(json);

  @override
  final Wish wish;
  @override
  @JsonKey(name: 'from_wishlist_id')
  final int fromWishlistId;
  @override
  @JsonKey(name: 'from_wishlist_name')
  final String fromWishlistName;
  @override
  @JsonKey(name: 'owner_pseudo')
  final String ownerPseudo;
  @override
  @JsonKey(name: 'owner_id')
  final String ownerId;
  @override
  @JsonKey(name: 'owner_avatar_url')
  final String? ownerAvatarUrl;

  /// The day the wish was received (local midnight)
  @override
  @JsonKey(name: 'completed_at')
  final DateTime completedAt;
  @override
  @JsonKey(name: 'quantity')
  final int quantity;

  /// Who marked the wish as received: the user, or another member of a
  /// collaborative wishlist. Null once that account is deleted.
  @override
  @JsonKey(name: 'completed_by')
  final String? completedBy;

  /// The wish comes from a collaborative wishlist (an accepted
  /// collaborator): every member received it.
  @override
  @JsonKey(name: 'from_collaborative_wishlist')
  final bool isFromCollaborativeWishlist;

  /// Its wishlist has collaborators, invitations included: the database
  /// refuses to restore it to another wishlist.
  @override
  @JsonKey(name: 'from_wishlist_with_collaborators')
  final bool isFromWishlistWithCollaborators;

  /// Create a copy of CompletedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CompletedWishWithDetailsCopyWith<_CompletedWishWithDetails> get copyWith =>
      __$CompletedWishWithDetailsCopyWithImpl<_CompletedWishWithDetails>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$CompletedWishWithDetailsToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CompletedWishWithDetails &&
            (identical(other.wish, wish) || other.wish == wish) &&
            (identical(other.fromWishlistId, fromWishlistId) ||
                other.fromWishlistId == fromWishlistId) &&
            (identical(other.fromWishlistName, fromWishlistName) ||
                other.fromWishlistName == fromWishlistName) &&
            (identical(other.ownerPseudo, ownerPseudo) ||
                other.ownerPseudo == ownerPseudo) &&
            (identical(other.ownerId, ownerId) || other.ownerId == ownerId) &&
            (identical(other.ownerAvatarUrl, ownerAvatarUrl) ||
                other.ownerAvatarUrl == ownerAvatarUrl) &&
            (identical(other.completedAt, completedAt) ||
                other.completedAt == completedAt) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.completedBy, completedBy) ||
                other.completedBy == completedBy) &&
            (identical(other.isFromCollaborativeWishlist,
                    isFromCollaborativeWishlist) ||
                other.isFromCollaborativeWishlist ==
                    isFromCollaborativeWishlist) &&
            (identical(other.isFromWishlistWithCollaborators,
                    isFromWishlistWithCollaborators) ||
                other.isFromWishlistWithCollaborators ==
                    isFromWishlistWithCollaborators));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        wish,
        fromWishlistId,
        fromWishlistName,
        ownerPseudo,
        ownerId,
        ownerAvatarUrl,
        completedAt,
        quantity,
        completedBy,
        isFromCollaborativeWishlist,
        isFromWishlistWithCollaborators);
  }

  @override
  String toString() {
    return 'CompletedWishWithDetails(wish: $wish, fromWishlistId: $fromWishlistId, fromWishlistName: $fromWishlistName, ownerPseudo: $ownerPseudo, ownerId: $ownerId, ownerAvatarUrl: $ownerAvatarUrl, completedAt: $completedAt, quantity: $quantity, completedBy: $completedBy, isFromCollaborativeWishlist: $isFromCollaborativeWishlist, isFromWishlistWithCollaborators: $isFromWishlistWithCollaborators)';
  }
}

/// @nodoc
abstract mixin class _$CompletedWishWithDetailsCopyWith<$Res>
    implements $CompletedWishWithDetailsCopyWith<$Res> {
  factory _$CompletedWishWithDetailsCopyWith(_CompletedWishWithDetails value,
          $Res Function(_CompletedWishWithDetails) _then) =
      __$CompletedWishWithDetailsCopyWithImpl;
  @override
  @useResult
  $Res call(
      {Wish wish,
      @JsonKey(name: 'from_wishlist_id') int fromWishlistId,
      @JsonKey(name: 'from_wishlist_name') String fromWishlistName,
      @JsonKey(name: 'owner_pseudo') String ownerPseudo,
      @JsonKey(name: 'owner_id') String ownerId,
      @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
      @JsonKey(name: 'completed_at') DateTime completedAt,
      @JsonKey(name: 'quantity') int quantity,
      @JsonKey(name: 'completed_by') String? completedBy,
      @JsonKey(name: 'from_collaborative_wishlist')
      bool isFromCollaborativeWishlist,
      @JsonKey(name: 'from_wishlist_with_collaborators')
      bool isFromWishlistWithCollaborators});
}

/// @nodoc
class __$CompletedWishWithDetailsCopyWithImpl<$Res>
    implements _$CompletedWishWithDetailsCopyWith<$Res> {
  __$CompletedWishWithDetailsCopyWithImpl(this._self, this._then);

  final _CompletedWishWithDetails _self;
  final $Res Function(_CompletedWishWithDetails) _then;

  /// Create a copy of CompletedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? wish = null,
    Object? fromWishlistId = null,
    Object? fromWishlistName = null,
    Object? ownerPseudo = null,
    Object? ownerId = null,
    Object? ownerAvatarUrl = freezed,
    Object? completedAt = null,
    Object? quantity = null,
    Object? completedBy = freezed,
    Object? isFromCollaborativeWishlist = null,
    Object? isFromWishlistWithCollaborators = null,
  }) {
    return _then(_CompletedWishWithDetails(
      wish: null == wish
          ? _self.wish
          : wish // ignore: cast_nullable_to_non_nullable
              as Wish,
      fromWishlistId: null == fromWishlistId
          ? _self.fromWishlistId
          : fromWishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      fromWishlistName: null == fromWishlistName
          ? _self.fromWishlistName
          : fromWishlistName // ignore: cast_nullable_to_non_nullable
              as String,
      ownerPseudo: null == ownerPseudo
          ? _self.ownerPseudo
          : ownerPseudo // ignore: cast_nullable_to_non_nullable
              as String,
      ownerId: null == ownerId
          ? _self.ownerId
          : ownerId // ignore: cast_nullable_to_non_nullable
              as String,
      ownerAvatarUrl: freezed == ownerAvatarUrl
          ? _self.ownerAvatarUrl
          : ownerAvatarUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      completedAt: null == completedAt
          ? _self.completedAt
          : completedAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      quantity: null == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int,
      completedBy: freezed == completedBy
          ? _self.completedBy
          : completedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      isFromCollaborativeWishlist: null == isFromCollaborativeWishlist
          ? _self.isFromCollaborativeWishlist
          : isFromCollaborativeWishlist // ignore: cast_nullable_to_non_nullable
              as bool,
      isFromWishlistWithCollaborators: null == isFromWishlistWithCollaborators
          ? _self.isFromWishlistWithCollaborators
          : isFromWishlistWithCollaborators // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

// dart format on
