// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wish_prefill_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishPrefillData {
  String? get name;
  String? get linkUrl;
  String? get description;
  double? get price;

  /// ISO 4217 code, only a supported one (see [isSupportedCurrency]).
  String? get currency;

  /// Create a copy of WishPrefillData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishPrefillDataCopyWith<WishPrefillData> get copyWith =>
      _$WishPrefillDataCopyWithImpl<WishPrefillData>(
          this as WishPrefillData, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as WishPrefillData;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishPrefillData &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.linkUrl, _this.linkUrl) ||
                other.linkUrl == _this.linkUrl) &&
            (identical(other.description, _this.description) ||
                other.description == _this.description) &&
            (identical(other.price, _this.price) ||
                other.price == _this.price) &&
            (identical(other.currency, _this.currency) ||
                other.currency == _this.currency));
  }

  @override
  int get hashCode {
    final _this = this as WishPrefillData;
    return Object.hash(runtimeType, _this.name, _this.linkUrl,
        _this.description, _this.price, _this.currency);
  }

  @override
  String toString() {
    final _this = this as WishPrefillData;
    return 'WishPrefillData(name: ${_this.name}, linkUrl: ${_this.linkUrl}, description: ${_this.description}, price: ${_this.price}, currency: ${_this.currency})';
  }
}

/// @nodoc
abstract mixin class $WishPrefillDataCopyWith<$Res> {
  factory $WishPrefillDataCopyWith(
          WishPrefillData value, $Res Function(WishPrefillData) _then) =
      _$WishPrefillDataCopyWithImpl;
  @useResult
  $Res call(
      {String? name,
      String? linkUrl,
      String? description,
      double? price,
      String? currency});
}

/// @nodoc
class _$WishPrefillDataCopyWithImpl<$Res>
    implements $WishPrefillDataCopyWith<$Res> {
  _$WishPrefillDataCopyWithImpl(this._self, this._then);

  final WishPrefillData _self;
  final $Res Function(WishPrefillData) _then;

  /// Create a copy of WishPrefillData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = freezed,
    Object? linkUrl = freezed,
    Object? description = freezed,
    Object? price = freezed,
    Object? currency = freezed,
  }) {
    return _then(WishPrefillData(
      name: freezed == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String?,
      linkUrl: freezed == linkUrl
          ? _self.linkUrl
          : linkUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      description: freezed == description
          ? _self.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      price: freezed == price
          ? _self.price
          : price // ignore: cast_nullable_to_non_nullable
              as double?,
      currency: freezed == currency
          ? _self.currency
          : currency // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishPrefillData].
extension WishPrefillDataPatterns on WishPrefillData {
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
    TResult Function(_WishPrefillData value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishPrefillData() when $default != null:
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
    TResult Function(_WishPrefillData value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishPrefillData():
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
    TResult? Function(_WishPrefillData value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishPrefillData() when $default != null:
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
    TResult Function(String? name, String? linkUrl, String? description,
            double? price, String? currency)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishPrefillData() when $default != null:
        return $default(_that.name, _that.linkUrl, _that.description,
            _that.price, _that.currency);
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
    TResult Function(String? name, String? linkUrl, String? description,
            double? price, String? currency)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishPrefillData():
        return $default(_that.name, _that.linkUrl, _that.description,
            _that.price, _that.currency);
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
    TResult? Function(String? name, String? linkUrl, String? description,
            double? price, String? currency)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishPrefillData() when $default != null:
        return $default(_that.name, _that.linkUrl, _that.description,
            _that.price, _that.currency);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _WishPrefillData extends WishPrefillData {
  const _WishPrefillData(
      {this.name, this.linkUrl, this.description, this.price, this.currency})
      : super._();

  @override
  final String? name;
  @override
  final String? linkUrl;
  @override
  final String? description;
  @override
  final double? price;

  /// ISO 4217 code, only a supported one (see [isSupportedCurrency]).
  @override
  final String? currency;

  /// Create a copy of WishPrefillData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishPrefillDataCopyWith<_WishPrefillData> get copyWith =>
      __$WishPrefillDataCopyWithImpl<_WishPrefillData>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishPrefillData &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.linkUrl, linkUrl) || other.linkUrl == linkUrl) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.currency, currency) ||
                other.currency == currency));
  }

  @override
  int get hashCode {
    return Object.hash(
        runtimeType, name, linkUrl, description, price, currency);
  }

  @override
  String toString() {
    return 'WishPrefillData(name: $name, linkUrl: $linkUrl, description: $description, price: $price, currency: $currency)';
  }
}

/// @nodoc
abstract mixin class _$WishPrefillDataCopyWith<$Res>
    implements $WishPrefillDataCopyWith<$Res> {
  factory _$WishPrefillDataCopyWith(
          _WishPrefillData value, $Res Function(_WishPrefillData) _then) =
      __$WishPrefillDataCopyWithImpl;
  @override
  @useResult
  $Res call(
      {String? name,
      String? linkUrl,
      String? description,
      double? price,
      String? currency});
}

/// @nodoc
class __$WishPrefillDataCopyWithImpl<$Res>
    implements _$WishPrefillDataCopyWith<$Res> {
  __$WishPrefillDataCopyWithImpl(this._self, this._then);

  final _WishPrefillData _self;
  final $Res Function(_WishPrefillData) _then;

  /// Create a copy of WishPrefillData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = freezed,
    Object? linkUrl = freezed,
    Object? description = freezed,
    Object? price = freezed,
    Object? currency = freezed,
  }) {
    return _then(_WishPrefillData(
      name: freezed == name
          ? _self.name
          : name // ignore: cast_nullable_to_non_nullable
              as String?,
      linkUrl: freezed == linkUrl
          ? _self.linkUrl
          : linkUrl // ignore: cast_nullable_to_non_nullable
              as String?,
      description: freezed == description
          ? _self.description
          : description // ignore: cast_nullable_to_non_nullable
              as String?,
      price: freezed == price
          ? _self.price
          : price // ignore: cast_nullable_to_non_nullable
              as double?,
      currency: freezed == currency
          ? _self.currency
          : currency // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
