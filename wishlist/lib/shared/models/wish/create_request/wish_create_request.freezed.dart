// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wish_create_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishCreateRequest {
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
  int? get quantity;
  @JsonKey(name: 'wishlist_id')
  int get wishlistId;
  @JsonKey(name: 'updated_by')
  String get updatedBy;
  @JsonKey(name: 'funding_mode')
  WishFundingMode get fundingMode;
  @JsonKey(name: 'pot_url')
  String? get potUrl;

  /// Create a copy of WishCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishCreateRequestCopyWith<WishCreateRequest> get copyWith =>
      _$WishCreateRequestCopyWithImpl<WishCreateRequest>(
          this as WishCreateRequest, _$identity);

  /// Serializes this WishCreateRequest to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as WishCreateRequest;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishCreateRequest &&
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
            (identical(other.fundingMode, _this.fundingMode) ||
                other.fundingMode == _this.fundingMode) &&
            (identical(other.potUrl, _this.potUrl) ||
                other.potUrl == _this.potUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as WishCreateRequest;
    return Object.hash(
        runtimeType,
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
        _this.fundingMode,
        _this.potUrl);
  }

  @override
  String toString() {
    final _this = this as WishCreateRequest;
    return 'WishCreateRequest(name: ${_this.name}, description: ${_this.description}, price: ${_this.price}, currency: ${_this.currency}, linkUrl: ${_this.linkUrl}, iconUrl: ${_this.iconUrl}, isFavourite: ${_this.isFavourite}, quantity: ${_this.quantity}, wishlistId: ${_this.wishlistId}, updatedBy: ${_this.updatedBy}, fundingMode: ${_this.fundingMode}, potUrl: ${_this.potUrl})';
  }
}

/// @nodoc
abstract mixin class $WishCreateRequestCopyWith<$Res> {
  factory $WishCreateRequestCopyWith(
          WishCreateRequest value, $Res Function(WishCreateRequest) _then) =
      _$WishCreateRequestCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'name') String name,
      @JsonKey(name: 'description') String description,
      @JsonKey(name: 'price') double? price,
      @JsonKey(name: 'currency') String currency,
      @JsonKey(name: 'link_url') String? linkUrl,
      @JsonKey(name: 'icon_url') String? iconUrl,
      @JsonKey(name: 'is_favourite') bool isFavourite,
      @JsonKey(name: 'quantity') int? quantity,
      @JsonKey(name: 'wishlist_id') int wishlistId,
      @JsonKey(name: 'updated_by') String updatedBy,
      @JsonKey(name: 'funding_mode') WishFundingMode fundingMode,
      @JsonKey(name: 'pot_url') String? potUrl});
}

/// @nodoc
class _$WishCreateRequestCopyWithImpl<$Res>
    implements $WishCreateRequestCopyWith<$Res> {
  _$WishCreateRequestCopyWithImpl(this._self, this._then);

  final WishCreateRequest _self;
  final $Res Function(WishCreateRequest) _then;

  /// Create a copy of WishCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? description = null,
    Object? price = freezed,
    Object? currency = null,
    Object? linkUrl = freezed,
    Object? iconUrl = freezed,
    Object? isFavourite = null,
    Object? quantity = freezed,
    Object? wishlistId = null,
    Object? updatedBy = null,
    Object? fundingMode = null,
    Object? potUrl = freezed,
  }) {
    return _then(WishCreateRequest(
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      description: null == description
          ? _self.description
          : description // ignore: cast_nullable_to_non_nullable
              as String,
      price: freezed == price
          ? _self.price
          : price // ignore: cast_nullable_to_non_nullable
              as double?,
      currency: null == currency
          ? _self.currency
          : currency // ignore: cast_nullable_to_non_nullable
              as String,
      linkUrl: freezed == linkUrl
          ? _self.linkUrl
          : linkUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      iconUrl: freezed == iconUrl
          ? _self.iconUrl
          : iconUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      isFavourite: null == isFavourite
          ? _self.isFavourite
          : isFavourite // ignore: cast_nullable_to_non_nullable
              as bool,
      quantity: freezed == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int?,
      wishlistId: null == wishlistId
          ? _self.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      updatedBy: null == updatedBy
          ? _self.updatedBy
          : updatedBy // ignore: cast_nullable_to_non_nullable
              as String,
      fundingMode: null == fundingMode
          ? _self.fundingMode
          : fundingMode // ignore: cast_nullable_to_non_nullable
              as WishFundingMode,
      potUrl: freezed == potUrl
          ? _self.potUrl
          : potUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishCreateRequest].
extension WishCreateRequestPatterns on WishCreateRequest {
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
    TResult Function(_WishCreateRequest value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishCreateRequest() when $default != null:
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
    TResult Function(_WishCreateRequest value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishCreateRequest():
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
    TResult? Function(_WishCreateRequest value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishCreateRequest() when $default != null:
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
            @JsonKey(name: 'name') String name,
            @JsonKey(name: 'description') String description,
            @JsonKey(name: 'price') double? price,
            @JsonKey(name: 'currency') String currency,
            @JsonKey(name: 'link_url') String? linkUrl,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_favourite') bool isFavourite,
            @JsonKey(name: 'quantity') int? quantity,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'funding_mode') WishFundingMode fundingMode,
            @JsonKey(name: 'pot_url') String? potUrl)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishCreateRequest() when $default != null:
        return $default(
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
            _that.fundingMode,
            _that.potUrl);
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
            @JsonKey(name: 'name') String name,
            @JsonKey(name: 'description') String description,
            @JsonKey(name: 'price') double? price,
            @JsonKey(name: 'currency') String currency,
            @JsonKey(name: 'link_url') String? linkUrl,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_favourite') bool isFavourite,
            @JsonKey(name: 'quantity') int? quantity,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'funding_mode') WishFundingMode fundingMode,
            @JsonKey(name: 'pot_url') String? potUrl)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishCreateRequest():
        return $default(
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
            _that.fundingMode,
            _that.potUrl);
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
            @JsonKey(name: 'name') String name,
            @JsonKey(name: 'description') String description,
            @JsonKey(name: 'price') double? price,
            @JsonKey(name: 'currency') String currency,
            @JsonKey(name: 'link_url') String? linkUrl,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_favourite') bool isFavourite,
            @JsonKey(name: 'quantity') int? quantity,
            @JsonKey(name: 'wishlist_id') int wishlistId,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'funding_mode') WishFundingMode fundingMode,
            @JsonKey(name: 'pot_url') String? potUrl)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishCreateRequest() when $default != null:
        return $default(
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
            _that.fundingMode,
            _that.potUrl);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WishCreateRequest extends WishCreateRequest {
  const _WishCreateRequest(
      {@JsonKey(name: 'name') required this.name,
      @JsonKey(name: 'description') required this.description,
      @JsonKey(name: 'price') this.price,
      @JsonKey(name: 'currency') required this.currency,
      @JsonKey(name: 'link_url') this.linkUrl,
      @JsonKey(name: 'icon_url') this.iconUrl,
      @JsonKey(name: 'is_favourite') this.isFavourite = false,
      @JsonKey(name: 'quantity') this.quantity,
      @JsonKey(name: 'wishlist_id') required this.wishlistId,
      @JsonKey(name: 'updated_by') required this.updatedBy,
      @JsonKey(name: 'funding_mode') this.fundingMode = WishFundingMode.booking,
      @JsonKey(name: 'pot_url') this.potUrl})
      : super._();
  factory _WishCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$WishCreateRequestFromJson(json);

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
  final int? quantity;
  @override
  @JsonKey(name: 'wishlist_id')
  final int wishlistId;
  @override
  @JsonKey(name: 'updated_by')
  final String updatedBy;
  @override
  @JsonKey(name: 'funding_mode')
  final WishFundingMode fundingMode;
  @override
  @JsonKey(name: 'pot_url')
  final String? potUrl;

  /// Create a copy of WishCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishCreateRequestCopyWith<_WishCreateRequest> get copyWith =>
      __$WishCreateRequestCopyWithImpl<_WishCreateRequest>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WishCreateRequestToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishCreateRequest &&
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
            (identical(other.fundingMode, fundingMode) ||
                other.fundingMode == fundingMode) &&
            (identical(other.potUrl, potUrl) || other.potUrl == potUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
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
        fundingMode,
        potUrl);
  }

  @override
  String toString() {
    return 'WishCreateRequest(name: $name, description: $description, price: $price, currency: $currency, linkUrl: $linkUrl, iconUrl: $iconUrl, isFavourite: $isFavourite, quantity: $quantity, wishlistId: $wishlistId, updatedBy: $updatedBy, fundingMode: $fundingMode, potUrl: $potUrl)';
  }
}

/// @nodoc
abstract mixin class _$WishCreateRequestCopyWith<$Res>
    implements $WishCreateRequestCopyWith<$Res> {
  factory _$WishCreateRequestCopyWith(
          _WishCreateRequest value, $Res Function(_WishCreateRequest) _then) =
      __$WishCreateRequestCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'name') String name,
      @JsonKey(name: 'description') String description,
      @JsonKey(name: 'price') double? price,
      @JsonKey(name: 'currency') String currency,
      @JsonKey(name: 'link_url') String? linkUrl,
      @JsonKey(name: 'icon_url') String? iconUrl,
      @JsonKey(name: 'is_favourite') bool isFavourite,
      @JsonKey(name: 'quantity') int? quantity,
      @JsonKey(name: 'wishlist_id') int wishlistId,
      @JsonKey(name: 'updated_by') String updatedBy,
      @JsonKey(name: 'funding_mode') WishFundingMode fundingMode,
      @JsonKey(name: 'pot_url') String? potUrl});
}

/// @nodoc
class __$WishCreateRequestCopyWithImpl<$Res>
    implements _$WishCreateRequestCopyWith<$Res> {
  __$WishCreateRequestCopyWithImpl(this._self, this._then);

  final _WishCreateRequest _self;
  final $Res Function(_WishCreateRequest) _then;

  /// Create a copy of WishCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = null,
    Object? description = null,
    Object? price = freezed,
    Object? currency = null,
    Object? linkUrl = freezed,
    Object? iconUrl = freezed,
    Object? isFavourite = null,
    Object? quantity = freezed,
    Object? wishlistId = null,
    Object? updatedBy = null,
    Object? fundingMode = null,
    Object? potUrl = freezed,
  }) {
    return _then(_WishCreateRequest(
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      description: null == description
          ? _self.description
          : description // ignore: cast_nullable_to_non_nullable
              as String,
      price: freezed == price
          ? _self.price
          : price // ignore: cast_nullable_to_non_nullable
              as double?,
      currency: null == currency
          ? _self.currency
          : currency // ignore: cast_nullable_to_non_nullable
              as String,
      linkUrl: freezed == linkUrl
          ? _self.linkUrl
          : linkUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      iconUrl: freezed == iconUrl
          ? _self.iconUrl
          : iconUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      isFavourite: null == isFavourite
          ? _self.isFavourite
          : isFavourite // ignore: cast_nullable_to_non_nullable
              as bool,
      quantity: freezed == quantity
          ? _self.quantity
          : quantity // ignore: cast_nullable_to_non_nullable
              as int?,
      wishlistId: null == wishlistId
          ? _self.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      updatedBy: null == updatedBy
          ? _self.updatedBy
          : updatedBy // ignore: cast_nullable_to_non_nullable
              as String,
      fundingMode: null == fundingMode
          ? _self.fundingMode
          : fundingMode // ignore: cast_nullable_to_non_nullable
              as WishFundingMode,
      potUrl: freezed == potUrl
          ? _self.potUrl
          : potUrl // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
