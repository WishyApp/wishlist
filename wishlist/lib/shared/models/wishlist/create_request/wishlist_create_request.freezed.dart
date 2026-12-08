// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wishlist_create_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishlistCreateRequest {
  @JsonKey(name: 'name')
  String get name;
  @JsonKey(name: 'id_owner')
  String get idOwner;
  @JsonKey(name: 'color')
  String get color;
  @JsonKey(name: 'icon_url')
  String? get iconUrl;
  @JsonKey(name: 'is_closed')
  bool get isClosed;
  @JsonKey(name: 'end_date')
  DateTime? get endDate;
  @JsonKey(name: 'can_owner_see_taken_wish')
  bool get canOwnerSeeTakenWish;
  @JsonKey(name: 'visibility')
  WishlistVisibility get visibility;
  @JsonKey(name: 'order')
  int get order;
  @JsonKey(name: 'updated_by')
  String get updatedBy;

  /// Create a copy of WishlistCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishlistCreateRequestCopyWith<WishlistCreateRequest> get copyWith =>
      _$WishlistCreateRequestCopyWithImpl<WishlistCreateRequest>(
          this as WishlistCreateRequest, _$identity);

  /// Serializes this WishlistCreateRequest to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as WishlistCreateRequest;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishlistCreateRequest &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.idOwner, _this.idOwner) ||
                other.idOwner == _this.idOwner) &&
            (identical(other.color, _this.color) ||
                other.color == _this.color) &&
            (identical(other.iconUrl, _this.iconUrl) ||
                other.iconUrl == _this.iconUrl) &&
            (identical(other.isClosed, _this.isClosed) ||
                other.isClosed == _this.isClosed) &&
            (identical(other.endDate, _this.endDate) ||
                other.endDate == _this.endDate) &&
            (identical(
                    other.canOwnerSeeTakenWish, _this.canOwnerSeeTakenWish) ||
                other.canOwnerSeeTakenWish == _this.canOwnerSeeTakenWish) &&
            (identical(other.visibility, _this.visibility) ||
                other.visibility == _this.visibility) &&
            (identical(other.order, _this.order) ||
                other.order == _this.order) &&
            (identical(other.updatedBy, _this.updatedBy) ||
                other.updatedBy == _this.updatedBy));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as WishlistCreateRequest;
    return Object.hash(
        runtimeType,
        _this.name,
        _this.idOwner,
        _this.color,
        _this.iconUrl,
        _this.isClosed,
        _this.endDate,
        _this.canOwnerSeeTakenWish,
        _this.visibility,
        _this.order,
        _this.updatedBy);
  }

  @override
  String toString() {
    final _this = this as WishlistCreateRequest;
    return 'WishlistCreateRequest(name: ${_this.name}, idOwner: ${_this.idOwner}, color: ${_this.color}, iconUrl: ${_this.iconUrl}, isClosed: ${_this.isClosed}, endDate: ${_this.endDate}, canOwnerSeeTakenWish: ${_this.canOwnerSeeTakenWish}, visibility: ${_this.visibility}, order: ${_this.order}, updatedBy: ${_this.updatedBy})';
  }
}

/// @nodoc
abstract mixin class $WishlistCreateRequestCopyWith<$Res> {
  factory $WishlistCreateRequestCopyWith(WishlistCreateRequest value,
          $Res Function(WishlistCreateRequest) _then) =
      _$WishlistCreateRequestCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'name') String name,
      @JsonKey(name: 'id_owner') String idOwner,
      @JsonKey(name: 'color') String color,
      @JsonKey(name: 'icon_url') String? iconUrl,
      @JsonKey(name: 'is_closed') bool isClosed,
      @JsonKey(name: 'end_date') DateTime? endDate,
      @JsonKey(name: 'can_owner_see_taken_wish') bool canOwnerSeeTakenWish,
      @JsonKey(name: 'visibility') WishlistVisibility visibility,
      @JsonKey(name: 'order') int order,
      @JsonKey(name: 'updated_by') String updatedBy});
}

/// @nodoc
class _$WishlistCreateRequestCopyWithImpl<$Res>
    implements $WishlistCreateRequestCopyWith<$Res> {
  _$WishlistCreateRequestCopyWithImpl(this._self, this._then);

  final WishlistCreateRequest _self;
  final $Res Function(WishlistCreateRequest) _then;

  /// Create a copy of WishlistCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? idOwner = null,
    Object? color = null,
    Object? iconUrl = freezed,
    Object? isClosed = null,
    Object? endDate = freezed,
    Object? canOwnerSeeTakenWish = null,
    Object? visibility = null,
    Object? order = null,
    Object? updatedBy = null,
  }) {
    return _then(WishlistCreateRequest(
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      idOwner: null == idOwner
          ? _self.idOwner
          : idOwner // ignore: cast_nullable_to_non_nullable
              as String,
      color: null == color
          ? _self.color
          : color // ignore: cast_nullable_to_non_nullable
              as String,
      iconUrl: freezed == iconUrl
          ? _self.iconUrl
          : iconUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      isClosed: null == isClosed
          ? _self.isClosed
          : isClosed // ignore: cast_nullable_to_non_nullable
              as bool,
      endDate: freezed == endDate
          ? _self.endDate
          : endDate // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      canOwnerSeeTakenWish: null == canOwnerSeeTakenWish
          ? _self.canOwnerSeeTakenWish
          : canOwnerSeeTakenWish // ignore: cast_nullable_to_non_nullable
              as bool,
      visibility: null == visibility
          ? _self.visibility
          : visibility // ignore: cast_nullable_to_non_nullable
              as WishlistVisibility,
      order: null == order
          ? _self.order
          : order // ignore: cast_nullable_to_non_nullable
              as int,
      updatedBy: null == updatedBy
          ? _self.updatedBy
          : updatedBy // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishlistCreateRequest].
extension WishlistCreateRequestPatterns on WishlistCreateRequest {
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
    TResult Function(_WishlistCreateRequest value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistCreateRequest() when $default != null:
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
    TResult Function(_WishlistCreateRequest value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCreateRequest():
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
    TResult? Function(_WishlistCreateRequest value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCreateRequest() when $default != null:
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
            @JsonKey(name: 'id_owner') String idOwner,
            @JsonKey(name: 'color') String color,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_closed') bool isClosed,
            @JsonKey(name: 'end_date') DateTime? endDate,
            @JsonKey(name: 'can_owner_see_taken_wish')
            bool canOwnerSeeTakenWish,
            @JsonKey(name: 'visibility') WishlistVisibility visibility,
            @JsonKey(name: 'order') int order,
            @JsonKey(name: 'updated_by') String updatedBy)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistCreateRequest() when $default != null:
        return $default(
            _that.name,
            _that.idOwner,
            _that.color,
            _that.iconUrl,
            _that.isClosed,
            _that.endDate,
            _that.canOwnerSeeTakenWish,
            _that.visibility,
            _that.order,
            _that.updatedBy);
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
            @JsonKey(name: 'id_owner') String idOwner,
            @JsonKey(name: 'color') String color,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_closed') bool isClosed,
            @JsonKey(name: 'end_date') DateTime? endDate,
            @JsonKey(name: 'can_owner_see_taken_wish')
            bool canOwnerSeeTakenWish,
            @JsonKey(name: 'visibility') WishlistVisibility visibility,
            @JsonKey(name: 'order') int order,
            @JsonKey(name: 'updated_by') String updatedBy)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCreateRequest():
        return $default(
            _that.name,
            _that.idOwner,
            _that.color,
            _that.iconUrl,
            _that.isClosed,
            _that.endDate,
            _that.canOwnerSeeTakenWish,
            _that.visibility,
            _that.order,
            _that.updatedBy);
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
            @JsonKey(name: 'id_owner') String idOwner,
            @JsonKey(name: 'color') String color,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_closed') bool isClosed,
            @JsonKey(name: 'end_date') DateTime? endDate,
            @JsonKey(name: 'can_owner_see_taken_wish')
            bool canOwnerSeeTakenWish,
            @JsonKey(name: 'visibility') WishlistVisibility visibility,
            @JsonKey(name: 'order') int order,
            @JsonKey(name: 'updated_by') String updatedBy)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistCreateRequest() when $default != null:
        return $default(
            _that.name,
            _that.idOwner,
            _that.color,
            _that.iconUrl,
            _that.isClosed,
            _that.endDate,
            _that.canOwnerSeeTakenWish,
            _that.visibility,
            _that.order,
            _that.updatedBy);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _WishlistCreateRequest extends WishlistCreateRequest {
  const _WishlistCreateRequest(
      {@JsonKey(name: 'name') required this.name,
      @JsonKey(name: 'id_owner') required this.idOwner,
      @JsonKey(name: 'color') required this.color,
      @JsonKey(name: 'icon_url') this.iconUrl,
      @JsonKey(name: 'is_closed') this.isClosed = false,
      @JsonKey(name: 'end_date') this.endDate,
      @JsonKey(name: 'can_owner_see_taken_wish')
      this.canOwnerSeeTakenWish = false,
      @JsonKey(name: 'visibility') this.visibility = WishlistVisibility.public,
      @JsonKey(name: 'order') required this.order,
      @JsonKey(name: 'updated_by') required this.updatedBy})
      : super._();
  factory _WishlistCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$WishlistCreateRequestFromJson(json);

  @override
  @JsonKey(name: 'name')
  final String name;
  @override
  @JsonKey(name: 'id_owner')
  final String idOwner;
  @override
  @JsonKey(name: 'color')
  final String color;
  @override
  @JsonKey(name: 'icon_url')
  final String? iconUrl;
  @override
  @JsonKey(name: 'is_closed')
  final bool isClosed;
  @override
  @JsonKey(name: 'end_date')
  final DateTime? endDate;
  @override
  @JsonKey(name: 'can_owner_see_taken_wish')
  final bool canOwnerSeeTakenWish;
  @override
  @JsonKey(name: 'visibility')
  final WishlistVisibility visibility;
  @override
  @JsonKey(name: 'order')
  final int order;
  @override
  @JsonKey(name: 'updated_by')
  final String updatedBy;

  /// Create a copy of WishlistCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishlistCreateRequestCopyWith<_WishlistCreateRequest> get copyWith =>
      __$WishlistCreateRequestCopyWithImpl<_WishlistCreateRequest>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$WishlistCreateRequestToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishlistCreateRequest &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.idOwner, idOwner) || other.idOwner == idOwner) &&
            (identical(other.color, color) || other.color == color) &&
            (identical(other.iconUrl, iconUrl) || other.iconUrl == iconUrl) &&
            (identical(other.isClosed, isClosed) ||
                other.isClosed == isClosed) &&
            (identical(other.endDate, endDate) || other.endDate == endDate) &&
            (identical(other.canOwnerSeeTakenWish, canOwnerSeeTakenWish) ||
                other.canOwnerSeeTakenWish == canOwnerSeeTakenWish) &&
            (identical(other.visibility, visibility) ||
                other.visibility == visibility) &&
            (identical(other.order, order) || other.order == order) &&
            (identical(other.updatedBy, updatedBy) ||
                other.updatedBy == updatedBy));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, name, idOwner, color, iconUrl, isClosed,
        endDate, canOwnerSeeTakenWish, visibility, order, updatedBy);
  }

  @override
  String toString() {
    return 'WishlistCreateRequest(name: $name, idOwner: $idOwner, color: $color, iconUrl: $iconUrl, isClosed: $isClosed, endDate: $endDate, canOwnerSeeTakenWish: $canOwnerSeeTakenWish, visibility: $visibility, order: $order, updatedBy: $updatedBy)';
  }
}

/// @nodoc
abstract mixin class _$WishlistCreateRequestCopyWith<$Res>
    implements $WishlistCreateRequestCopyWith<$Res> {
  factory _$WishlistCreateRequestCopyWith(_WishlistCreateRequest value,
          $Res Function(_WishlistCreateRequest) _then) =
      __$WishlistCreateRequestCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'name') String name,
      @JsonKey(name: 'id_owner') String idOwner,
      @JsonKey(name: 'color') String color,
      @JsonKey(name: 'icon_url') String? iconUrl,
      @JsonKey(name: 'is_closed') bool isClosed,
      @JsonKey(name: 'end_date') DateTime? endDate,
      @JsonKey(name: 'can_owner_see_taken_wish') bool canOwnerSeeTakenWish,
      @JsonKey(name: 'visibility') WishlistVisibility visibility,
      @JsonKey(name: 'order') int order,
      @JsonKey(name: 'updated_by') String updatedBy});
}

/// @nodoc
class __$WishlistCreateRequestCopyWithImpl<$Res>
    implements _$WishlistCreateRequestCopyWith<$Res> {
  __$WishlistCreateRequestCopyWithImpl(this._self, this._then);

  final _WishlistCreateRequest _self;
  final $Res Function(_WishlistCreateRequest) _then;

  /// Create a copy of WishlistCreateRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = null,
    Object? idOwner = null,
    Object? color = null,
    Object? iconUrl = freezed,
    Object? isClosed = null,
    Object? endDate = freezed,
    Object? canOwnerSeeTakenWish = null,
    Object? visibility = null,
    Object? order = null,
    Object? updatedBy = null,
  }) {
    return _then(_WishlistCreateRequest(
      name: null == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String,
      idOwner: null == idOwner
          ? _self.idOwner
          : idOwner // ignore: cast_nullable_to_non_nullable
              as String,
      color: null == color
          ? _self.color
          : color // ignore: cast_nullable_to_non_nullable
              as String,
      iconUrl: freezed == iconUrl
          ? _self.iconUrl
          : iconUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      isClosed: null == isClosed
          ? _self.isClosed
          : isClosed // ignore: cast_nullable_to_non_nullable
              as bool,
      endDate: freezed == endDate
          ? _self.endDate
          : endDate // ignore: cast_nullable_to_non_nullable
              as DateTime?,
      canOwnerSeeTakenWish: null == canOwnerSeeTakenWish
          ? _self.canOwnerSeeTakenWish
          : canOwnerSeeTakenWish // ignore: cast_nullable_to_non_nullable
              as bool,
      visibility: null == visibility
          ? _self.visibility
          : visibility // ignore: cast_nullable_to_non_nullable
              as WishlistVisibility,
      order: null == order
          ? _self.order
          : order // ignore: cast_nullable_to_non_nullable
              as int,
      updatedBy: null == updatedBy
          ? _self.updatedBy
          : updatedBy // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

// dart format on
