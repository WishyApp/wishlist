// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wish.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Wish {
  @JsonKey(name: 'id')
  int get id;
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
  @JsonKey(name: 'name')
  String get name;
  @JsonKey(name: 'description')
  String get description;
  @JsonKey(name: 'price')
  double? get price;
  @JsonKey(name: 'currency')
  String get currency;
  @JsonKey(name: 'link_url')
  String? get linkUrl;
  @JsonKey(name: 'icon_url')
  String? get iconUrl;
  @JsonKey(name: 'is_favourite')
  bool get isFavourite;
  @JsonKey(name: 'quantity')
  int get quantity;
  @JsonKey(name: 'wishlist_id')
  int get wishlistId;
  @JsonKey(name: 'updated_by')
  String get updatedBy;
  @JsonKey(name: 'updated_at')
  DateTime get updatedAt;

  /// Who added the wish (set by the server, never sent). Null once that
  /// account is deleted, or from a database that does not have the column.
  @JsonKey(name: 'created_by', includeToJson: false)
  String? get createdBy;
  @JsonKey(name: 'taken_by_user', includeToJson: false)
  IList<WishTakenByUser> get takenByUser;

  /// Booking, or group gift: friends pledge an amount instead of booking.
  /// An unknown value (newer database) reads as booking: the server refuses
  /// a booking that does not fit anyway.
  @JsonKey(name: 'funding_mode', unknownEnumValue: WishFundingMode.booking)
  WishFundingMode get fundingMode;

  /// Link to a pot hosted elsewhere (Wishy collects no money). Only on a
  /// group gift.
  @JsonKey(name: 'pot_url')
  String? get potUrl;

  /// Who pledged towards this group gift, without the amounts. Empty for
  /// whoever may not see them (the owner who hides the bookings).
  @JsonKey(name: 'contributions', includeToJson: false)
  IList<WishContribution> get contributions;

  /// Totals of the group gift, from `get_group_gift_progress` (set by the
  /// repository, not read from the wish row).
  @JsonKey(includeFromJson: false, includeToJson: false)
  GroupGiftProgress? get groupGiftProgress;

  /// Serializes this Wish to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Wish;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Wish &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.description, _this.description) ||
                other.description == _this.description) &&
            (identical(other.price, _this.price) ||
                other.price == _this.price) &&
            (identical(other.currency, _this.currency) ||
                other.currency == _this.currency) &&
            (identical(other.linkUrl, _this.linkUrl) ||
                other.linkUrl == _this.linkUrl) &&
            (identical(other.iconUrl, _this.iconUrl) ||
                other.iconUrl == _this.iconUrl) &&
            (identical(other.isFavourite, _this.isFavourite) ||
                other.isFavourite == _this.isFavourite) &&
            (identical(other.quantity, _this.quantity) ||
                other.quantity == _this.quantity) &&
            (identical(other.wishlistId, _this.wishlistId) ||
                other.wishlistId == _this.wishlistId) &&
            (identical(other.updatedBy, _this.updatedBy) ||
                other.updatedBy == _this.updatedBy) &&
            (identical(other.updatedAt, _this.updatedAt) ||
                other.updatedAt == _this.updatedAt) &&
            (identical(other.createdBy, _this.createdBy) ||
                other.createdBy == _this.createdBy) &&
            const DeepCollectionEquality()
                .equals(other.takenByUser, _this.takenByUser) &&
            (identical(other.fundingMode, _this.fundingMode) ||
                other.fundingMode == _this.fundingMode) &&
            (identical(other.potUrl, _this.potUrl) ||
                other.potUrl == _this.potUrl) &&
            const DeepCollectionEquality()
                .equals(other.contributions, _this.contributions) &&
            (identical(other.groupGiftProgress, _this.groupGiftProgress) ||
                other.groupGiftProgress == _this.groupGiftProgress));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Wish;
    return Object.hashAll([
      runtimeType,
      _this.id,
      _this.createdAt,
      _this.name,
      _this.description,
      _this.price,
      _this.currency,
      _this.linkUrl,
      _this.iconUrl,
      _this.isFavourite,
      _this.quantity,
      _this.wishlistId,
      _this.updatedBy,
      _this.updatedAt,
      _this.createdBy,
      const DeepCollectionEquality().hash(_this.takenByUser),
      _this.fundingMode,
      _this.potUrl,
      const DeepCollectionEquality().hash(_this.contributions),
      _this.groupGiftProgress
    ]);
  }

  @override
  String toString() {
    final _this = this as Wish;
    return 'Wish(id: ${_this.id}, createdAt: ${_this.createdAt}, name: ${_this.name}, description: ${_this.description}, price: ${_this.price}, currency: ${_this.currency}, linkUrl: ${_this.linkUrl}, iconUrl: ${_this.iconUrl}, isFavourite: ${_this.isFavourite}, quantity: ${_this.quantity}, wishlistId: ${_this.wishlistId}, updatedBy: ${_this.updatedBy}, updatedAt: ${_this.updatedAt}, createdBy: ${_this.createdBy}, takenByUser: ${_this.takenByUser}, fundingMode: ${_this.fundingMode}, potUrl: ${_this.potUrl}, contributions: ${_this.contributions}, groupGiftProgress: ${_this.groupGiftProgress})';
  }
}

/// Adds pattern-matching-related methods to [Wish].
extension WishPatterns on Wish {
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
    TResult Function(_Wish value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Wish() when $default != null:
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
    TResult Function(_Wish value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wish():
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
    TResult? Function(_Wish value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wish() when $default != null:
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
            @JsonKey(name: 'id') int id,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'name') String name,
            @JsonKey(name: 'description') String description,
            @JsonKey(name: 'price') double? price,
            @JsonKey(name: 'currency') String currency,
            @JsonKey(name: 'link_url') String? linkUrl,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_favourite') bool isFavourite,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'created_by', includeToJson: false)
            String? createdBy,
            @JsonKey(name: 'taken_by_user', includeToJson: false)
            IList<WishTakenByUser> takenByUser,
            @JsonKey(
                name: 'funding_mode', unknownEnumValue: WishFundingMode.booking)
            WishFundingMode fundingMode,
            @JsonKey(name: 'pot_url') String? potUrl,
            @JsonKey(name: 'contributions', includeToJson: false)
            IList<WishContribution> contributions,
            @JsonKey(includeFromJson: false, includeToJson: false)
            GroupGiftProgress? groupGiftProgress)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Wish() when $default != null:
        return $default(
            _that.id,
            _that.createdAt,
            _that.name,
            _that.description,
            _that.price,
            _that.currency,
            _that.linkUrl,
            _that.iconUrl,
            _that.isFavourite,
            _that.quantity,
            _that.wishlistId,
            _that.updatedBy,
            _that.updatedAt,
            _that.createdBy,
            _that.takenByUser,
            _that.fundingMode,
            _that.potUrl,
            _that.contributions,
            _that.groupGiftProgress);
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
            @JsonKey(name: 'id') int id,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'name') String name,
            @JsonKey(name: 'description') String description,
            @JsonKey(name: 'price') double? price,
            @JsonKey(name: 'currency') String currency,
            @JsonKey(name: 'link_url') String? linkUrl,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_favourite') bool isFavourite,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'created_by', includeToJson: false)
            String? createdBy,
            @JsonKey(name: 'taken_by_user', includeToJson: false)
            IList<WishTakenByUser> takenByUser,
            @JsonKey(
                name: 'funding_mode', unknownEnumValue: WishFundingMode.booking)
            WishFundingMode fundingMode,
            @JsonKey(name: 'pot_url') String? potUrl,
            @JsonKey(name: 'contributions', includeToJson: false)
            IList<WishContribution> contributions,
            @JsonKey(includeFromJson: false, includeToJson: false)
            GroupGiftProgress? groupGiftProgress)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wish():
        return $default(
            _that.id,
            _that.createdAt,
            _that.name,
            _that.description,
            _that.price,
            _that.currency,
            _that.linkUrl,
            _that.iconUrl,
            _that.isFavourite,
            _that.quantity,
            _that.wishlistId,
            _that.updatedBy,
            _that.updatedAt,
            _that.createdBy,
            _that.takenByUser,
            _that.fundingMode,
            _that.potUrl,
            _that.contributions,
            _that.groupGiftProgress);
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
            @JsonKey(name: 'id') int id,
            @JsonKey(name: 'created_at') DateTime createdAt,
            @JsonKey(name: 'name') String name,
            @JsonKey(name: 'description') String description,
            @JsonKey(name: 'price') double? price,
            @JsonKey(name: 'currency') String currency,
            @JsonKey(name: 'link_url') String? linkUrl,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_favourite') bool isFavourite,
            @JsonKey(name: 'quantity') int quantity,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'created_by', includeToJson: false)
            String? createdBy,
            @JsonKey(name: 'taken_by_user', includeToJson: false)
            IList<WishTakenByUser> takenByUser,
            @JsonKey(
                name: 'funding_mode', unknownEnumValue: WishFundingMode.booking)
            WishFundingMode fundingMode,
            @JsonKey(name: 'pot_url') String? potUrl,
            @JsonKey(name: 'contributions', includeToJson: false)
            IList<WishContribution> contributions,
            @JsonKey(includeFromJson: false, includeToJson: false)
            GroupGiftProgress? groupGiftProgress)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wish() when $default != null:
        return $default(
            _that.id,
            _that.createdAt,
            _that.name,
            _that.description,
            _that.price,
            _that.currency,
            _that.linkUrl,
            _that.iconUrl,
            _that.isFavourite,
            _that.quantity,
            _that.wishlistId,
            _that.updatedBy,
            _that.updatedAt,
            _that.createdBy,
            _that.takenByUser,
            _that.fundingMode,
            _that.potUrl,
            _that.contributions,
            _that.groupGiftProgress);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Wish extends Wish {
  const _Wish(
      {@JsonKey(name: 'id') required this.id,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'name') required this.name,
      @JsonKey(name: 'description') required this.description,
      @JsonKey(name: 'price') this.price,
      @JsonKey(name: 'currency') this.currency = 'EUR',
      @JsonKey(name: 'link_url') this.linkUrl,
      @JsonKey(name: 'icon_url') this.iconUrl,
      @JsonKey(name: 'is_favourite') this.isFavourite = false,
      @JsonKey(name: 'quantity') required this.quantity,
      @JsonKey(name: 'wishlist_id') required this.wishlistId,
      @JsonKey(name: 'updated_by') required this.updatedBy,
      @JsonKey(name: 'updated_at') required this.updatedAt,
      @JsonKey(name: 'created_by', includeToJson: false) this.createdBy,
      @JsonKey(name: 'taken_by_user', includeToJson: false)
      this.takenByUser = const IListConst([]),
      @JsonKey(name: 'funding_mode', unknownEnumValue: WishFundingMode.booking)
      this.fundingMode = WishFundingMode.booking,
      @JsonKey(name: 'pot_url') this.potUrl,
      @JsonKey(name: 'contributions', includeToJson: false)
      this.contributions = const IListConst([]),
      @JsonKey(includeFromJson: false, includeToJson: false)
      this.groupGiftProgress})
      : super._();
  factory _Wish.fromJson(Map<String, dynamic> json) => _$WishFromJson(json);

  @override
  @JsonKey(name: 'id')
  final int id;
  @override
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @override
  @JsonKey(name: 'name')
  final String name;
  @override
  @JsonKey(name: 'description')
  final String description;
  @override
  @JsonKey(name: 'price')
  final double? price;
  @override
  @JsonKey(name: 'currency')
  final String currency;
  @override
  @JsonKey(name: 'link_url')
  final String? linkUrl;
  @override
  @JsonKey(name: 'icon_url')
  final String? iconUrl;
  @override
  @JsonKey(name: 'is_favourite')
  final bool isFavourite;
  @override
  @JsonKey(name: 'quantity')
  final int quantity;
  @override
  @JsonKey(name: 'wishlist_id')
  final int wishlistId;
  @override
  @JsonKey(name: 'updated_by')
  final String updatedBy;
  @override
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  /// Who added the wish (set by the server, never sent). Null once that
  /// account is deleted, or from a database that does not have the column.
  @override
  @JsonKey(name: 'created_by', includeToJson: false)
  final String? createdBy;
  @override
  @JsonKey(name: 'taken_by_user', includeToJson: false)
  final IList<WishTakenByUser> takenByUser;

  /// Booking, or group gift: friends pledge an amount instead of booking.
  /// An unknown value (newer database) reads as booking: the server refuses
  /// a booking that does not fit anyway.
  @override
  @JsonKey(name: 'funding_mode', unknownEnumValue: WishFundingMode.booking)
  final WishFundingMode fundingMode;

  /// Link to a pot hosted elsewhere (Wishy collects no money). Only on a
  /// group gift.
  @override
  @JsonKey(name: 'pot_url')
  final String? potUrl;

  /// Who pledged towards this group gift, without the amounts. Empty for
  /// whoever may not see them (the owner who hides the bookings).
  @override
  @JsonKey(name: 'contributions', includeToJson: false)
  final IList<WishContribution> contributions;

  /// Totals of the group gift, from `get_group_gift_progress` (set by the
  /// repository, not read from the wish row).
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  final GroupGiftProgress? groupGiftProgress;

  @override
  Map<String, dynamic> toJson() {
    return _$WishToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Wish &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.currency, currency) ||
                other.currency == currency) &&
            (identical(other.linkUrl, linkUrl) || other.linkUrl == linkUrl) &&
            (identical(other.iconUrl, iconUrl) || other.iconUrl == iconUrl) &&
            (identical(other.isFavourite, isFavourite) ||
                other.isFavourite == isFavourite) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            (identical(other.wishlistId, wishlistId) ||
                other.wishlistId == wishlistId) &&
            (identical(other.updatedBy, updatedBy) ||
                other.updatedBy == updatedBy) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
            const DeepCollectionEquality()
                .equals(other.takenByUser, takenByUser) &&
            (identical(other.fundingMode, fundingMode) ||
                other.fundingMode == fundingMode) &&
            (identical(other.potUrl, potUrl) || other.potUrl == potUrl) &&
            const DeepCollectionEquality()
                .equals(other.contributions, contributions) &&
            (identical(other.groupGiftProgress, groupGiftProgress) ||
                other.groupGiftProgress == groupGiftProgress));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hashAll([
      runtimeType,
      id,
      createdAt,
      name,
      description,
      price,
      currency,
      linkUrl,
      iconUrl,
      isFavourite,
      quantity,
      wishlistId,
      updatedBy,
      updatedAt,
      createdBy,
      const DeepCollectionEquality().hash(takenByUser),
      fundingMode,
      potUrl,
      const DeepCollectionEquality().hash(contributions),
      groupGiftProgress
    ]);
  }

  @override
  String toString() {
    return 'Wish(id: $id, createdAt: $createdAt, name: $name, description: $description, price: $price, currency: $currency, linkUrl: $linkUrl, iconUrl: $iconUrl, isFavourite: $isFavourite, quantity: $quantity, wishlistId: $wishlistId, updatedBy: $updatedBy, updatedAt: $updatedAt, createdBy: $createdBy, takenByUser: $takenByUser, fundingMode: $fundingMode, potUrl: $potUrl, contributions: $contributions, groupGiftProgress: $groupGiftProgress)';
  }
}

// dart format on
