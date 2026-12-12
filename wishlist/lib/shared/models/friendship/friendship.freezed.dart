// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'friendship.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Friendship {
  @JsonKey(name: 'status')
  FriendshipStatus get status;
  @JsonKey(name: 'requester_id')
  String get requesterId;
  @JsonKey(name: 'receiver_id')
  String get receiverId;

  /// Create a copy of Friendship
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $FriendshipCopyWith<Friendship> get copyWith =>
      _$FriendshipCopyWithImpl<Friendship>(this as Friendship, _$identity);

  /// Serializes this Friendship to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Friendship;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Friendship &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.requesterId, _this.requesterId) ||
                other.requesterId == _this.requesterId) &&
            (identical(other.receiverId, _this.receiverId) ||
                other.receiverId == _this.receiverId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Friendship;
    return Object.hash(
        runtimeType, _this.status, _this.requesterId, _this.receiverId);
  }

  @override
  String toString() {
    final _this = this as Friendship;
    return 'Friendship(status: ${_this.status}, requesterId: ${_this.requesterId}, receiverId: ${_this.receiverId})';
  }
}

/// @nodoc
abstract mixin class $FriendshipCopyWith<$Res> {
  factory $FriendshipCopyWith(
          Friendship value, $Res Function(Friendship) _then) =
      _$FriendshipCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'status') FriendshipStatus status,
      @JsonKey(name: 'requester_id') String requesterId,
      @JsonKey(name: 'receiver_id') String receiverId});
}

/// @nodoc
class _$FriendshipCopyWithImpl<$Res> implements $FriendshipCopyWith<$Res> {
  _$FriendshipCopyWithImpl(this._self, this._then);

  final Friendship _self;
  final $Res Function(Friendship) _then;

  /// Create a copy of Friendship
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? requesterId = null,
    Object? receiverId = null,
  }) {
    return _then(Friendship(
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as FriendshipStatus,
      requesterId: null == requesterId
          ? _self.requesterId
          : requesterId // ignore: cast_nullable_to_non_nullable
              as String,
      receiverId: null == receiverId
          ? _self.receiverId
          : receiverId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

/// Adds pattern-matching-related methods to [Friendship].
extension FriendshipPatterns on Friendship {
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
    TResult Function(_Friendship value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Friendship() when $default != null:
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
    TResult Function(_Friendship value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Friendship():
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
    TResult? Function(_Friendship value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Friendship() when $default != null:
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
            @JsonKey(name: 'status') FriendshipStatus status,
            @JsonKey(name: 'requester_id') String requesterId,
            @JsonKey(name: 'receiver_id') String receiverId)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Friendship() when $default != null:
        return $default(_that.status, _that.requesterId, _that.receiverId);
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
            @JsonKey(name: 'status') FriendshipStatus status,
            @JsonKey(name: 'requester_id') String requesterId,
            @JsonKey(name: 'receiver_id') String receiverId)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Friendship():
        return $default(_that.status, _that.requesterId, _that.receiverId);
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
            @JsonKey(name: 'status') FriendshipStatus status,
            @JsonKey(name: 'requester_id') String requesterId,
            @JsonKey(name: 'receiver_id') String receiverId)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Friendship() when $default != null:
        return $default(_that.status, _that.requesterId, _that.receiverId);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Friendship extends Friendship {
  const _Friendship(
      {@JsonKey(name: 'status') required this.status,
      @JsonKey(name: 'requester_id') required this.requesterId,
      @JsonKey(name: 'receiver_id') required this.receiverId})
      : super._();
  factory _Friendship.fromJson(Map<String, dynamic> json) =>
      _$FriendshipFromJson(json);

  @override
  @JsonKey(name: 'status')
  final FriendshipStatus status;
  @override
  @JsonKey(name: 'requester_id')
  final String requesterId;
  @override
  @JsonKey(name: 'receiver_id')
  final String receiverId;

  /// Create a copy of Friendship
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$FriendshipCopyWith<_Friendship> get copyWith =>
      __$FriendshipCopyWithImpl<_Friendship>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$FriendshipToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Friendship &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.requesterId, requesterId) ||
                other.requesterId == requesterId) &&
            (identical(other.receiverId, receiverId) ||
                other.receiverId == receiverId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, status, requesterId, receiverId);
  }

  @override
  String toString() {
    return 'Friendship(status: $status, requesterId: $requesterId, receiverId: $receiverId)';
  }
}

/// @nodoc
abstract mixin class _$FriendshipCopyWith<$Res>
    implements $FriendshipCopyWith<$Res> {
  factory _$FriendshipCopyWith(
          _Friendship value, $Res Function(_Friendship) _then) =
      __$FriendshipCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'status') FriendshipStatus status,
      @JsonKey(name: 'requester_id') String requesterId,
      @JsonKey(name: 'receiver_id') String receiverId});
}

/// @nodoc
class __$FriendshipCopyWithImpl<$Res> implements _$FriendshipCopyWith<$Res> {
  __$FriendshipCopyWithImpl(this._self, this._then);

  final _Friendship _self;
  final $Res Function(_Friendship) _then;

  /// Create a copy of Friendship
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? status = null,
    Object? requesterId = null,
    Object? receiverId = null,
  }) {
    return _then(_Friendship(
      status: null == status
          ? _self.status
          : status // ignore: cast_nullable_to_non_nullable
              as FriendshipStatus,
      requesterId: null == requesterId
          ? _self.requesterId
          : requesterId // ignore: cast_nullable_to_non_nullable
              as String,
      receiverId: null == receiverId
          ? _self.receiverId
          : receiverId // ignore: cast_nullable_to_non_nullable
              as String,
    ));
  }
}

// dart format on
