// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booked_wish_with_details.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookedWishWithDetails {
  Wish get wish;
  @JsonKey(name: 'booked_quantity')
  int get bookedQuantity;
  @JsonKey(name: 'wishlist_name')
  String get wishlistName;
  @JsonKey(name: 'owner_pseudo')
  String get ownerPseudo;
  @JsonKey(name: 'owner_id')
  String get ownerId;
  @JsonKey(name: 'owner_avatar_url')
  String? get ownerAvatarUrl;

  /// Quantity of the wish the owner marked as received
  @JsonKey(name: 'received_quantity')
  int get receivedQuantity;

  /// When the owner last changed the received quantity: the moment the
  /// wish became given, for a given one
  @JsonKey(name: 'received_at')
  DateTime? get receivedAt;

  /// The request of this booking asking the owner to confirm they received
  /// it, if the current user sent one (set by the repository, not read
  /// from JSON).
  @JsonKey(includeFromJson: false, includeToJson: false)
  ReceiptRequest? get receiptRequest;

  /// The current user's pledge, when this entry is a pledge towards a group
  /// gift instead of a booking (set by the repository, not read from JSON).
  /// [bookedQuantity] is then 1.
  @JsonKey(includeFromJson: false, includeToJson: false)
  double? get contributionAmount;

  /// Create a copy of BookedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookedWishWithDetailsCopyWith<BookedWishWithDetails> get copyWith =>
      _$BookedWishWithDetailsCopyWithImpl<BookedWishWithDetails>(
          this as BookedWishWithDetails, _$identity);

  /// Serializes this BookedWishWithDetails to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as BookedWishWithDetails;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookedWishWithDetails &&
            (identical(other.wish, _this.wish) || other.wish == _this.wish) &&
            (identical(other.bookedQuantity, _this.bookedQuantity) ||
                other.bookedQuantity == _this.bookedQuantity) &&
            (identical(other.wishlistName, _this.wishlistName) ||
                other.wishlistName == _this.wishlistName) &&
            (identical(other.ownerPseudo, _this.ownerPseudo) ||
                other.ownerPseudo == _this.ownerPseudo) &&
            (identical(other.ownerId, _this.ownerId) ||
                other.ownerId == _this.ownerId) &&
            (identical(other.ownerAvatarUrl, _this.ownerAvatarUrl) ||
                other.ownerAvatarUrl == _this.ownerAvatarUrl) &&
            (identical(other.receivedQuantity, _this.receivedQuantity) ||
                other.receivedQuantity == _this.receivedQuantity) &&
            (identical(other.receivedAt, _this.receivedAt) ||
                other.receivedAt == _this.receivedAt) &&
            (identical(other.receiptRequest, _this.receiptRequest) ||
                other.receiptRequest == _this.receiptRequest) &&
            (identical(other.contributionAmount, _this.contributionAmount) ||
                other.contributionAmount == _this.contributionAmount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as BookedWishWithDetails;
    return Object.hash(
        runtimeType,
        _this.wish,
        _this.bookedQuantity,
        _this.wishlistName,
        _this.ownerPseudo,
        _this.ownerId,
        _this.ownerAvatarUrl,
        _this.receivedQuantity,
        _this.receivedAt,
        _this.receiptRequest,
        _this.contributionAmount);
  }

  @override
  String toString() {
    final _this = this as BookedWishWithDetails;
    return 'BookedWishWithDetails(wish: ${_this.wish}, bookedQuantity: ${_this.bookedQuantity}, wishlistName: ${_this.wishlistName}, ownerPseudo: ${_this.ownerPseudo}, ownerId: ${_this.ownerId}, ownerAvatarUrl: ${_this.ownerAvatarUrl}, receivedQuantity: ${_this.receivedQuantity}, receivedAt: ${_this.receivedAt}, receiptRequest: ${_this.receiptRequest}, contributionAmount: ${_this.contributionAmount})';
  }
}

/// @nodoc
abstract mixin class $BookedWishWithDetailsCopyWith<$Res> {
  factory $BookedWishWithDetailsCopyWith(BookedWishWithDetails value,
          $Res Function(BookedWishWithDetails) _then) =
      _$BookedWishWithDetailsCopyWithImpl;
  @useResult
  $Res call(
      {Wish wish,
      @JsonKey(name: 'booked_quantity') int bookedQuantity,
      @JsonKey(name: 'wishlist_name') String wishlistName,
      @JsonKey(name: 'owner_pseudo') String ownerPseudo,
      @JsonKey(name: 'owner_id') String ownerId,
      @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
      @JsonKey(name: 'received_quantity') int receivedQuantity,
      @JsonKey(name: 'received_at') DateTime? receivedAt,
      @JsonKey(includeFromJson: false, includeToJson: false)
      ReceiptRequest? receiptRequest,
      @JsonKey(includeFromJson: false, includeToJson: false)
      double? contributionAmount});
}

/// @nodoc
class _$BookedWishWithDetailsCopyWithImpl<$Res>
    implements $BookedWishWithDetailsCopyWith<$Res> {
  _$BookedWishWithDetailsCopyWithImpl(this._self, this._then);

  final BookedWishWithDetails _self;
  final $Res Function(BookedWishWithDetails) _then;

  /// Create a copy of BookedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? wish = null,
    Object? bookedQuantity = null,
    Object? wishlistName = null,
    Object? ownerPseudo = null,
    Object? ownerId = null,
    Object? ownerAvatarUrl = freezed,
    Object? receivedQuantity = null,
    Object? receivedAt = freezed,
    Object? receiptRequest = freezed,
    Object? contributionAmount = freezed,
  }) {
    return _then(BookedWishWithDetails(
      wish: null == wish
          ? _self.wish
          : wish // ignore: cast_nullable_to_non_nullable
              as Wish,
      bookedQuantity: null == bookedQuantity
          ? _self.bookedQuantity
          : bookedQuantity // ignore: cast_nullable_to_non_nullable
              as int,
      wishlistName: null == wishlistName
          ? _self.wishlistName
          : wishlistName // ignore: cast_nullable_to_non_nullable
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
      receivedQuantity: null == receivedQuantity
          ? _self.receivedQuantity
          : receivedQuantity // ignore: cast_nullable_to_non_nullable
              as int,
      receivedAt: freezed == receivedAt
          ? _self.receivedAt
          : receivedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      receiptRequest: freezed == receiptRequest
          ? _self.receiptRequest
          : receiptRequest // ignore: cast_nullable_to_non_nullable
              as ReceiptRequest?,
      contributionAmount: freezed == contributionAmount
          ? _self.contributionAmount
          : contributionAmount // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

/// Adds pattern-matching-related methods to [BookedWishWithDetails].
extension BookedWishWithDetailsPatterns on BookedWishWithDetails {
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
    TResult Function(_BookedWishWithDetails value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BookedWishWithDetails() when $default != null:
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
    TResult Function(_BookedWishWithDetails value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BookedWishWithDetails():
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
    TResult? Function(_BookedWishWithDetails value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BookedWishWithDetails() when $default != null:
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
            @JsonKey(name: 'booked_quantity') int bookedQuantity,
            @JsonKey(name: 'wishlist_name') String wishlistName,
            @JsonKey(name: 'owner_pseudo') String ownerPseudo,
            @JsonKey(name: 'owner_id') String ownerId,
            @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
            @JsonKey(name: 'received_quantity') int receivedQuantity,
            @JsonKey(name: 'received_at') DateTime? receivedAt,
            @JsonKey(includeFromJson: false, includeToJson: false)
            ReceiptRequest? receiptRequest,
            @JsonKey(includeFromJson: false, includeToJson: false)
            double? contributionAmount)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BookedWishWithDetails() when $default != null:
        return $default(
            _that.wish,
            _that.bookedQuantity,
            _that.wishlistName,
            _that.ownerPseudo,
            _that.ownerId,
            _that.ownerAvatarUrl,
            _that.receivedQuantity,
            _that.receivedAt,
            _that.receiptRequest,
            _that.contributionAmount);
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
            @JsonKey(name: 'booked_quantity') int bookedQuantity,
            @JsonKey(name: 'wishlist_name') String wishlistName,
            @JsonKey(name: 'owner_pseudo') String ownerPseudo,
            @JsonKey(name: 'owner_id') String ownerId,
            @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
            @JsonKey(name: 'received_quantity') int receivedQuantity,
            @JsonKey(name: 'received_at') DateTime? receivedAt,
            @JsonKey(includeFromJson: false, includeToJson: false)
            ReceiptRequest? receiptRequest,
            @JsonKey(includeFromJson: false, includeToJson: false)
            double? contributionAmount)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BookedWishWithDetails():
        return $default(
            _that.wish,
            _that.bookedQuantity,
            _that.wishlistName,
            _that.ownerPseudo,
            _that.ownerId,
            _that.ownerAvatarUrl,
            _that.receivedQuantity,
            _that.receivedAt,
            _that.receiptRequest,
            _that.contributionAmount);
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
            @JsonKey(name: 'booked_quantity') int bookedQuantity,
            @JsonKey(name: 'wishlist_name') String wishlistName,
            @JsonKey(name: 'owner_pseudo') String ownerPseudo,
            @JsonKey(name: 'owner_id') String ownerId,
            @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
            @JsonKey(name: 'received_quantity') int receivedQuantity,
            @JsonKey(name: 'received_at') DateTime? receivedAt,
            @JsonKey(includeFromJson: false, includeToJson: false)
            ReceiptRequest? receiptRequest,
            @JsonKey(includeFromJson: false, includeToJson: false)
            double? contributionAmount)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BookedWishWithDetails() when $default != null:
        return $default(
            _that.wish,
            _that.bookedQuantity,
            _that.wishlistName,
            _that.ownerPseudo,
            _that.ownerId,
            _that.ownerAvatarUrl,
            _that.receivedQuantity,
            _that.receivedAt,
            _that.receiptRequest,
            _that.contributionAmount);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _BookedWishWithDetails extends BookedWishWithDetails {
  const _BookedWishWithDetails(
      {required this.wish,
      @JsonKey(name: 'booked_quantity') required this.bookedQuantity,
      @JsonKey(name: 'wishlist_name') required this.wishlistName,
      @JsonKey(name: 'owner_pseudo') required this.ownerPseudo,
      @JsonKey(name: 'owner_id') required this.ownerId,
      @JsonKey(name: 'owner_avatar_url') this.ownerAvatarUrl,
      @JsonKey(name: 'received_quantity') this.receivedQuantity = 0,
      @JsonKey(name: 'received_at') this.receivedAt,
      @JsonKey(includeFromJson: false, includeToJson: false)
      this.receiptRequest,
      @JsonKey(includeFromJson: false, includeToJson: false)
      this.contributionAmount})
      : super._();
  factory _BookedWishWithDetails.fromJson(Map<String, dynamic> json) =>
      _$BookedWishWithDetailsFromJson(json);

  @override
  final Wish wish;
  @override
  @JsonKey(name: 'booked_quantity')
  final int bookedQuantity;
  @override
  @JsonKey(name: 'wishlist_name')
  final String wishlistName;
  @override
  @JsonKey(name: 'owner_pseudo')
  final String ownerPseudo;
  @override
  @JsonKey(name: 'owner_id')
  final String ownerId;
  @override
  @JsonKey(name: 'owner_avatar_url')
  final String? ownerAvatarUrl;

  /// Quantity of the wish the owner marked as received
  @override
  @JsonKey(name: 'received_quantity')
  final int receivedQuantity;

  /// When the owner last changed the received quantity: the moment the
  /// wish became given, for a given one
  @override
  @JsonKey(name: 'received_at')
  final DateTime? receivedAt;

  /// The request of this booking asking the owner to confirm they received
  /// it, if the current user sent one (set by the repository, not read
  /// from JSON).
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  final ReceiptRequest? receiptRequest;

  /// The current user's pledge, when this entry is a pledge towards a group
  /// gift instead of a booking (set by the repository, not read from JSON).
  /// [bookedQuantity] is then 1.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  final double? contributionAmount;

  /// Create a copy of BookedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BookedWishWithDetailsCopyWith<_BookedWishWithDetails> get copyWith =>
      __$BookedWishWithDetailsCopyWithImpl<_BookedWishWithDetails>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$BookedWishWithDetailsToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BookedWishWithDetails &&
            (identical(other.wish, wish) || other.wish == wish) &&
            (identical(other.bookedQuantity, bookedQuantity) ||
                other.bookedQuantity == bookedQuantity) &&
            (identical(other.wishlistName, wishlistName) ||
                other.wishlistName == wishlistName) &&
            (identical(other.ownerPseudo, ownerPseudo) ||
                other.ownerPseudo == ownerPseudo) &&
            (identical(other.ownerId, ownerId) || other.ownerId == ownerId) &&
            (identical(other.ownerAvatarUrl, ownerAvatarUrl) ||
                other.ownerAvatarUrl == ownerAvatarUrl) &&
            (identical(other.receivedQuantity, receivedQuantity) ||
                other.receivedQuantity == receivedQuantity) &&
            (identical(other.receivedAt, receivedAt) ||
                other.receivedAt == receivedAt) &&
            (identical(other.receiptRequest, receiptRequest) ||
                other.receiptRequest == receiptRequest) &&
            (identical(other.contributionAmount, contributionAmount) ||
                other.contributionAmount == contributionAmount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        wish,
        bookedQuantity,
        wishlistName,
        ownerPseudo,
        ownerId,
        ownerAvatarUrl,
        receivedQuantity,
        receivedAt,
        receiptRequest,
        contributionAmount);
  }

  @override
  String toString() {
    return 'BookedWishWithDetails(wish: $wish, bookedQuantity: $bookedQuantity, wishlistName: $wishlistName, ownerPseudo: $ownerPseudo, ownerId: $ownerId, ownerAvatarUrl: $ownerAvatarUrl, receivedQuantity: $receivedQuantity, receivedAt: $receivedAt, receiptRequest: $receiptRequest, contributionAmount: $contributionAmount)';
  }
}

/// @nodoc
abstract mixin class _$BookedWishWithDetailsCopyWith<$Res>
    implements $BookedWishWithDetailsCopyWith<$Res> {
  factory _$BookedWishWithDetailsCopyWith(_BookedWishWithDetails value,
          $Res Function(_BookedWishWithDetails) _then) =
      __$BookedWishWithDetailsCopyWithImpl;
  @override
  @useResult
  $Res call(
      {Wish wish,
      @JsonKey(name: 'booked_quantity') int bookedQuantity,
      @JsonKey(name: 'wishlist_name') String wishlistName,
      @JsonKey(name: 'owner_pseudo') String ownerPseudo,
      @JsonKey(name: 'owner_id') String ownerId,
      @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,
      @JsonKey(name: 'received_quantity') int receivedQuantity,
      @JsonKey(name: 'received_at') DateTime? receivedAt,
      @JsonKey(includeFromJson: false, includeToJson: false)
      ReceiptRequest? receiptRequest,
      @JsonKey(includeFromJson: false, includeToJson: false)
      double? contributionAmount});
}

/// @nodoc
class __$BookedWishWithDetailsCopyWithImpl<$Res>
    implements _$BookedWishWithDetailsCopyWith<$Res> {
  __$BookedWishWithDetailsCopyWithImpl(this._self, this._then);

  final _BookedWishWithDetails _self;
  final $Res Function(_BookedWishWithDetails) _then;

  /// Create a copy of BookedWishWithDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? wish = null,
    Object? bookedQuantity = null,
    Object? wishlistName = null,
    Object? ownerPseudo = null,
    Object? ownerId = null,
    Object? ownerAvatarUrl = freezed,
    Object? receivedQuantity = null,
    Object? receivedAt = freezed,
    Object? receiptRequest = freezed,
    Object? contributionAmount = freezed,
  }) {
    return _then(_BookedWishWithDetails(
      wish: null == wish
          ? _self.wish
          : wish // ignore: cast_nullable_to_non_nullable
              as Wish,
      bookedQuantity: null == bookedQuantity
          ? _self.bookedQuantity
          : bookedQuantity // ignore: cast_nullable_to_non_nullable
              as int,
      wishlistName: null == wishlistName
          ? _self.wishlistName
          : wishlistName // ignore: cast_nullable_to_non_nullable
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
      receivedQuantity: null == receivedQuantity
          ? _self.receivedQuantity
          : receivedQuantity // ignore: cast_nullable_to_non_nullable
              as int,
      receivedAt: freezed == receivedAt
          ? _self.receivedAt
          : receivedAt // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      receiptRequest: freezed == receiptRequest
          ? _self.receiptRequest
          : receiptRequest // ignore: cast_nullable_to_non_nullable
              as ReceiptRequest?,
      contributionAmount: freezed == contributionAmount
          ? _self.contributionAmount
          : contributionAmount // ignore: cast_nullable_to_non_nullable
              as double?,
    ));
  }
}

// dart format on
