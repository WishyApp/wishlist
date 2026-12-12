// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'year_recap.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$YearRecapLongestAwaited {
  @JsonKey(name: 'wish_id')
  int get wishId;
  @JsonKey(name: 'wish_name')
  String get wishName;
  @JsonKey(name: 'created_on')
  DateTime get createdOn;
  @JsonKey(name: 'completed_on')
  DateTime get completedOn;
  int get days;

  /// Create a copy of YearRecapLongestAwaited
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $YearRecapLongestAwaitedCopyWith<YearRecapLongestAwaited> get copyWith =>
      _$YearRecapLongestAwaitedCopyWithImpl<YearRecapLongestAwaited>(
          this as YearRecapLongestAwaited, _$identity);

  /// Serializes this YearRecapLongestAwaited to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as YearRecapLongestAwaited;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is YearRecapLongestAwaited &&
            (identical(other.wishId, _this.wishId) ||
                other.wishId == _this.wishId) &&
            (identical(other.wishName, _this.wishName) ||
                other.wishName == _this.wishName) &&
            (identical(other.createdOn, _this.createdOn) ||
                other.createdOn == _this.createdOn) &&
            (identical(other.completedOn, _this.completedOn) ||
                other.completedOn == _this.completedOn) &&
            (identical(other.days, _this.days) || other.days == _this.days));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as YearRecapLongestAwaited;
    return Object.hash(runtimeType, _this.wishId, _this.wishName,
        _this.createdOn, _this.completedOn, _this.days);
  }

  @override
  String toString() {
    final _this = this as YearRecapLongestAwaited;
    return 'YearRecapLongestAwaited(wishId: ${_this.wishId}, wishName: ${_this.wishName}, createdOn: ${_this.createdOn}, completedOn: ${_this.completedOn}, days: ${_this.days})';
  }
}

/// @nodoc
abstract mixin class $YearRecapLongestAwaitedCopyWith<$Res> {
  factory $YearRecapLongestAwaitedCopyWith(YearRecapLongestAwaited value,
          $Res Function(YearRecapLongestAwaited) _then) =
      _$YearRecapLongestAwaitedCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'wish_name') String wishName,
      @JsonKey(name: 'created_on') DateTime createdOn,
      @JsonKey(name: 'completed_on') DateTime completedOn,
      int days});
}

/// @nodoc
class _$YearRecapLongestAwaitedCopyWithImpl<$Res>
    implements $YearRecapLongestAwaitedCopyWith<$Res> {
  _$YearRecapLongestAwaitedCopyWithImpl(this._self, this._then);

  final YearRecapLongestAwaited _self;
  final $Res Function(YearRecapLongestAwaited) _then;

  /// Create a copy of YearRecapLongestAwaited
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? wishId = null,
    Object? wishName = null,
    Object? createdOn = null,
    Object? completedOn = null,
    Object? days = null,
  }) {
    return _then(YearRecapLongestAwaited(
      wishId: null == wishId
          ? _self.wishId
          : wishId // ignore: cast_nullable_to_non_nullable
              as int,
      wishName: null == wishName
          ? _self.wishName
          : wishName // ignore: cast_nullable_to_non_nullable
              as String,
      createdOn: null == createdOn
          ? _self.createdOn
          : createdOn // ignore: cast_nullable_to_non_nullable
              as DateTime,
      completedOn: null == completedOn
          ? _self.completedOn
          : completedOn // ignore: cast_nullable_to_non_nullable
              as DateTime,
      days: null == days
          ? _self.days
          : days // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// Adds pattern-matching-related methods to [YearRecapLongestAwaited].
extension YearRecapLongestAwaitedPatterns on YearRecapLongestAwaited {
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
    TResult Function(_YearRecapLongestAwaited value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapLongestAwaited() when $default != null:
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
    TResult Function(_YearRecapLongestAwaited value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapLongestAwaited():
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
    TResult? Function(_YearRecapLongestAwaited value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapLongestAwaited() when $default != null:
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
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'wish_name') String wishName,
            @JsonKey(name: 'created_on') DateTime createdOn,
            @JsonKey(name: 'completed_on') DateTime completedOn,
            int days)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapLongestAwaited() when $default != null:
        return $default(_that.wishId, _that.wishName, _that.createdOn,
            _that.completedOn, _that.days);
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
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'wish_name') String wishName,
            @JsonKey(name: 'created_on') DateTime createdOn,
            @JsonKey(name: 'completed_on') DateTime completedOn,
            int days)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapLongestAwaited():
        return $default(_that.wishId, _that.wishName, _that.createdOn,
            _that.completedOn, _that.days);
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
            @JsonKey(name: 'wish_id') int wishId,
            @JsonKey(name: 'wish_name') String wishName,
            @JsonKey(name: 'created_on') DateTime createdOn,
            @JsonKey(name: 'completed_on') DateTime completedOn,
            int days)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapLongestAwaited() when $default != null:
        return $default(_that.wishId, _that.wishName, _that.createdOn,
            _that.completedOn, _that.days);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _YearRecapLongestAwaited implements YearRecapLongestAwaited {
  const _YearRecapLongestAwaited(
      {@JsonKey(name: 'wish_id') required this.wishId,
      @JsonKey(name: 'wish_name') required this.wishName,
      @JsonKey(name: 'created_on') required this.createdOn,
      @JsonKey(name: 'completed_on') required this.completedOn,
      required this.days});
  factory _YearRecapLongestAwaited.fromJson(Map<String, dynamic> json) =>
      _$YearRecapLongestAwaitedFromJson(json);

  @override
  @JsonKey(name: 'wish_id')
  final int wishId;
  @override
  @JsonKey(name: 'wish_name')
  final String wishName;
  @override
  @JsonKey(name: 'created_on')
  final DateTime createdOn;
  @override
  @JsonKey(name: 'completed_on')
  final DateTime completedOn;
  @override
  final int days;

  /// Create a copy of YearRecapLongestAwaited
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$YearRecapLongestAwaitedCopyWith<_YearRecapLongestAwaited> get copyWith =>
      __$YearRecapLongestAwaitedCopyWithImpl<_YearRecapLongestAwaited>(
          this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$YearRecapLongestAwaitedToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _YearRecapLongestAwaited &&
            (identical(other.wishId, wishId) || other.wishId == wishId) &&
            (identical(other.wishName, wishName) ||
                other.wishName == wishName) &&
            (identical(other.createdOn, createdOn) ||
                other.createdOn == createdOn) &&
            (identical(other.completedOn, completedOn) ||
                other.completedOn == completedOn) &&
            (identical(other.days, days) || other.days == days));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType, wishId, wishName, createdOn, completedOn, days);
  }

  @override
  String toString() {
    return 'YearRecapLongestAwaited(wishId: $wishId, wishName: $wishName, createdOn: $createdOn, completedOn: $completedOn, days: $days)';
  }
}

/// @nodoc
abstract mixin class _$YearRecapLongestAwaitedCopyWith<$Res>
    implements $YearRecapLongestAwaitedCopyWith<$Res> {
  factory _$YearRecapLongestAwaitedCopyWith(_YearRecapLongestAwaited value,
          $Res Function(_YearRecapLongestAwaited) _then) =
      __$YearRecapLongestAwaitedCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'wish_id') int wishId,
      @JsonKey(name: 'wish_name') String wishName,
      @JsonKey(name: 'created_on') DateTime createdOn,
      @JsonKey(name: 'completed_on') DateTime completedOn,
      int days});
}

/// @nodoc
class __$YearRecapLongestAwaitedCopyWithImpl<$Res>
    implements _$YearRecapLongestAwaitedCopyWith<$Res> {
  __$YearRecapLongestAwaitedCopyWithImpl(this._self, this._then);

  final _YearRecapLongestAwaited _self;
  final $Res Function(_YearRecapLongestAwaited) _then;

  /// Create a copy of YearRecapLongestAwaited
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? wishId = null,
    Object? wishName = null,
    Object? createdOn = null,
    Object? completedOn = null,
    Object? days = null,
  }) {
    return _then(_YearRecapLongestAwaited(
      wishId: null == wishId
          ? _self.wishId
          : wishId // ignore: cast_nullable_to_non_nullable
              as int,
      wishName: null == wishName
          ? _self.wishName
          : wishName // ignore: cast_nullable_to_non_nullable
              as String,
      createdOn: null == createdOn
          ? _self.createdOn
          : createdOn // ignore: cast_nullable_to_non_nullable
              as DateTime,
      completedOn: null == completedOn
          ? _self.completedOn
          : completedOn // ignore: cast_nullable_to_non_nullable
              as DateTime,
      days: null == days
          ? _self.days
          : days // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }
}

/// @nodoc
mixin _$YearRecapStats {
  int get received;
  int get offered;
  @JsonKey(name: 'longest_awaited')
  YearRecapLongestAwaited? get longestAwaited;
  @JsonKey(name: 'wishes_added')
  int get wishesAdded;
  @JsonKey(name: 'new_friends')
  int get newFriends;
  @JsonKey(name: 'max_offered_same_friend')
  int get maxOfferedSameFriend;
  @JsonKey(name: 'last_minute_bookings')
  int get lastMinuteBookings;
  @JsonKey(name: 'bookings_total')
  int get bookingsTotal;
  @JsonKey(name: 'last_minute_share')
  num get lastMinuteShare;
  @JsonKey(name: 'received_on_party_day')
  int get receivedOnPartyDay;

  /// Create a copy of YearRecapStats
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $YearRecapStatsCopyWith<YearRecapStats> get copyWith =>
      _$YearRecapStatsCopyWithImpl<YearRecapStats>(
          this as YearRecapStats, _$identity);

  /// Serializes this YearRecapStats to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as YearRecapStats;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is YearRecapStats &&
            (identical(other.received, _this.received) ||
                other.received == _this.received) &&
            (identical(other.offered, _this.offered) ||
                other.offered == _this.offered) &&
            (identical(other.longestAwaited, _this.longestAwaited) ||
                other.longestAwaited == _this.longestAwaited) &&
            (identical(other.wishesAdded, _this.wishesAdded) ||
                other.wishesAdded == _this.wishesAdded) &&
            (identical(other.newFriends, _this.newFriends) ||
                other.newFriends == _this.newFriends) &&
            (identical(
                    other.maxOfferedSameFriend, _this.maxOfferedSameFriend) ||
                other.maxOfferedSameFriend == _this.maxOfferedSameFriend) &&
            (identical(other.lastMinuteBookings, _this.lastMinuteBookings) ||
                other.lastMinuteBookings == _this.lastMinuteBookings) &&
            (identical(other.bookingsTotal, _this.bookingsTotal) ||
                other.bookingsTotal == _this.bookingsTotal) &&
            (identical(other.lastMinuteShare, _this.lastMinuteShare) ||
                other.lastMinuteShare == _this.lastMinuteShare) &&
            (identical(other.receivedOnPartyDay, _this.receivedOnPartyDay) ||
                other.receivedOnPartyDay == _this.receivedOnPartyDay));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as YearRecapStats;
    return Object.hash(
        runtimeType,
        _this.received,
        _this.offered,
        _this.longestAwaited,
        _this.wishesAdded,
        _this.newFriends,
        _this.maxOfferedSameFriend,
        _this.lastMinuteBookings,
        _this.bookingsTotal,
        _this.lastMinuteShare,
        _this.receivedOnPartyDay);
  }

  @override
  String toString() {
    final _this = this as YearRecapStats;
    return 'YearRecapStats(received: ${_this.received}, offered: ${_this.offered}, longestAwaited: ${_this.longestAwaited}, wishesAdded: ${_this.wishesAdded}, newFriends: ${_this.newFriends}, maxOfferedSameFriend: ${_this.maxOfferedSameFriend}, lastMinuteBookings: ${_this.lastMinuteBookings}, bookingsTotal: ${_this.bookingsTotal}, lastMinuteShare: ${_this.lastMinuteShare}, receivedOnPartyDay: ${_this.receivedOnPartyDay})';
  }
}

/// @nodoc
abstract mixin class $YearRecapStatsCopyWith<$Res> {
  factory $YearRecapStatsCopyWith(
          YearRecapStats value, $Res Function(YearRecapStats) _then) =
      _$YearRecapStatsCopyWithImpl;
  @useResult
  $Res call(
      {int received,
      int offered,
      @JsonKey(name: 'longest_awaited') YearRecapLongestAwaited? longestAwaited,
      @JsonKey(name: 'wishes_added') int wishesAdded,
      @JsonKey(name: 'new_friends') int newFriends,
      @JsonKey(name: 'max_offered_same_friend') int maxOfferedSameFriend,
      @JsonKey(name: 'last_minute_bookings') int lastMinuteBookings,
      @JsonKey(name: 'bookings_total') int bookingsTotal,
      @JsonKey(name: 'last_minute_share') num lastMinuteShare,
      @JsonKey(name: 'received_on_party_day') int receivedOnPartyDay});

  $YearRecapLongestAwaitedCopyWith<$Res>? get longestAwaited;
}

/// @nodoc
class _$YearRecapStatsCopyWithImpl<$Res>
    implements $YearRecapStatsCopyWith<$Res> {
  _$YearRecapStatsCopyWithImpl(this._self, this._then);

  final YearRecapStats _self;
  final $Res Function(YearRecapStats) _then;

  /// Create a copy of YearRecapStats
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? received = null,
    Object? offered = null,
    Object? longestAwaited = freezed,
    Object? wishesAdded = null,
    Object? newFriends = null,
    Object? maxOfferedSameFriend = null,
    Object? lastMinuteBookings = null,
    Object? bookingsTotal = null,
    Object? lastMinuteShare = null,
    Object? receivedOnPartyDay = null,
  }) {
    return _then(YearRecapStats(
      received: null == received
          ? _self.received
          : received // ignore: cast_nullable_to_non_nullable
              as int,
      offered: null == offered
          ? _self.offered
          : offered // ignore: cast_nullable_to_non_nullable
              as int,
      longestAwaited: freezed == longestAwaited
          ? _self.longestAwaited
          : longestAwaited // ignore: cast_nullable_to_non_nullable
              as YearRecapLongestAwaited?,
      wishesAdded: null == wishesAdded
          ? _self.wishesAdded
          : wishesAdded // ignore: cast_nullable_to_non_nullable
              as int,
      newFriends: null == newFriends
          ? _self.newFriends
          : newFriends // ignore: cast_nullable_to_non_nullable
              as int,
      maxOfferedSameFriend: null == maxOfferedSameFriend
          ? _self.maxOfferedSameFriend
          : maxOfferedSameFriend // ignore: cast_nullable_to_non_nullable
              as int,
      lastMinuteBookings: null == lastMinuteBookings
          ? _self.lastMinuteBookings
          : lastMinuteBookings // ignore: cast_nullable_to_non_nullable
              as int,
      bookingsTotal: null == bookingsTotal
          ? _self.bookingsTotal
          : bookingsTotal // ignore: cast_nullable_to_non_nullable
              as int,
      lastMinuteShare: null == lastMinuteShare
          ? _self.lastMinuteShare
          : lastMinuteShare // ignore: cast_nullable_to_non_nullable
              as num,
      receivedOnPartyDay: null == receivedOnPartyDay
          ? _self.receivedOnPartyDay
          : receivedOnPartyDay // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }

  /// Create a copy of YearRecapStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $YearRecapLongestAwaitedCopyWith<$Res>? get longestAwaited {
    if (_self.longestAwaited == null) {
      return null;
    }

    return $YearRecapLongestAwaitedCopyWith<$Res>(_self.longestAwaited!,
        (value) {
      return _then(_self.copyWith(longestAwaited: value));
    });
  }
}

/// Adds pattern-matching-related methods to [YearRecapStats].
extension YearRecapStatsPatterns on YearRecapStats {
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
    TResult Function(_YearRecapStats value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapStats() when $default != null:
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
    TResult Function(_YearRecapStats value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapStats():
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
    TResult? Function(_YearRecapStats value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapStats() when $default != null:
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
            int received,
            int offered,
            @JsonKey(name: 'longest_awaited')
            YearRecapLongestAwaited? longestAwaited,
            @JsonKey(name: 'wishes_added') int wishesAdded,
            @JsonKey(name: 'new_friends') int newFriends,
            @JsonKey(name: 'max_offered_same_friend') int maxOfferedSameFriend,
            @JsonKey(name: 'last_minute_bookings') int lastMinuteBookings,
            @JsonKey(name: 'bookings_total') int bookingsTotal,
            @JsonKey(name: 'last_minute_share') num lastMinuteShare,
            @JsonKey(name: 'received_on_party_day') int receivedOnPartyDay)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapStats() when $default != null:
        return $default(
            _that.received,
            _that.offered,
            _that.longestAwaited,
            _that.wishesAdded,
            _that.newFriends,
            _that.maxOfferedSameFriend,
            _that.lastMinuteBookings,
            _that.bookingsTotal,
            _that.lastMinuteShare,
            _that.receivedOnPartyDay);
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
            int received,
            int offered,
            @JsonKey(name: 'longest_awaited')
            YearRecapLongestAwaited? longestAwaited,
            @JsonKey(name: 'wishes_added') int wishesAdded,
            @JsonKey(name: 'new_friends') int newFriends,
            @JsonKey(name: 'max_offered_same_friend') int maxOfferedSameFriend,
            @JsonKey(name: 'last_minute_bookings') int lastMinuteBookings,
            @JsonKey(name: 'bookings_total') int bookingsTotal,
            @JsonKey(name: 'last_minute_share') num lastMinuteShare,
            @JsonKey(name: 'received_on_party_day') int receivedOnPartyDay)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapStats():
        return $default(
            _that.received,
            _that.offered,
            _that.longestAwaited,
            _that.wishesAdded,
            _that.newFriends,
            _that.maxOfferedSameFriend,
            _that.lastMinuteBookings,
            _that.bookingsTotal,
            _that.lastMinuteShare,
            _that.receivedOnPartyDay);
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
            int received,
            int offered,
            @JsonKey(name: 'longest_awaited')
            YearRecapLongestAwaited? longestAwaited,
            @JsonKey(name: 'wishes_added') int wishesAdded,
            @JsonKey(name: 'new_friends') int newFriends,
            @JsonKey(name: 'max_offered_same_friend') int maxOfferedSameFriend,
            @JsonKey(name: 'last_minute_bookings') int lastMinuteBookings,
            @JsonKey(name: 'bookings_total') int bookingsTotal,
            @JsonKey(name: 'last_minute_share') num lastMinuteShare,
            @JsonKey(name: 'received_on_party_day') int receivedOnPartyDay)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapStats() when $default != null:
        return $default(
            _that.received,
            _that.offered,
            _that.longestAwaited,
            _that.wishesAdded,
            _that.newFriends,
            _that.maxOfferedSameFriend,
            _that.lastMinuteBookings,
            _that.bookingsTotal,
            _that.lastMinuteShare,
            _that.receivedOnPartyDay);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _YearRecapStats implements YearRecapStats {
  const _YearRecapStats(
      {this.received = 0,
      this.offered = 0,
      @JsonKey(name: 'longest_awaited') this.longestAwaited,
      @JsonKey(name: 'wishes_added') this.wishesAdded = 0,
      @JsonKey(name: 'new_friends') this.newFriends = 0,
      @JsonKey(name: 'max_offered_same_friend') this.maxOfferedSameFriend = 0,
      @JsonKey(name: 'last_minute_bookings') this.lastMinuteBookings = 0,
      @JsonKey(name: 'bookings_total') this.bookingsTotal = 0,
      @JsonKey(name: 'last_minute_share') this.lastMinuteShare = 0,
      @JsonKey(name: 'received_on_party_day') this.receivedOnPartyDay = 0});
  factory _YearRecapStats.fromJson(Map<String, dynamic> json) =>
      _$YearRecapStatsFromJson(json);

  @override
  @JsonKey()
  final int received;
  @override
  @JsonKey()
  final int offered;
  @override
  @JsonKey(name: 'longest_awaited')
  final YearRecapLongestAwaited? longestAwaited;
  @override
  @JsonKey(name: 'wishes_added')
  final int wishesAdded;
  @override
  @JsonKey(name: 'new_friends')
  final int newFriends;
  @override
  @JsonKey(name: 'max_offered_same_friend')
  final int maxOfferedSameFriend;
  @override
  @JsonKey(name: 'last_minute_bookings')
  final int lastMinuteBookings;
  @override
  @JsonKey(name: 'bookings_total')
  final int bookingsTotal;
  @override
  @JsonKey(name: 'last_minute_share')
  final num lastMinuteShare;
  @override
  @JsonKey(name: 'received_on_party_day')
  final int receivedOnPartyDay;

  /// Create a copy of YearRecapStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$YearRecapStatsCopyWith<_YearRecapStats> get copyWith =>
      __$YearRecapStatsCopyWithImpl<_YearRecapStats>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$YearRecapStatsToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _YearRecapStats &&
            (identical(other.received, received) ||
                other.received == received) &&
            (identical(other.offered, offered) || other.offered == offered) &&
            (identical(other.longestAwaited, longestAwaited) ||
                other.longestAwaited == longestAwaited) &&
            (identical(other.wishesAdded, wishesAdded) ||
                other.wishesAdded == wishesAdded) &&
            (identical(other.newFriends, newFriends) ||
                other.newFriends == newFriends) &&
            (identical(other.maxOfferedSameFriend, maxOfferedSameFriend) ||
                other.maxOfferedSameFriend == maxOfferedSameFriend) &&
            (identical(other.lastMinuteBookings, lastMinuteBookings) ||
                other.lastMinuteBookings == lastMinuteBookings) &&
            (identical(other.bookingsTotal, bookingsTotal) ||
                other.bookingsTotal == bookingsTotal) &&
            (identical(other.lastMinuteShare, lastMinuteShare) ||
                other.lastMinuteShare == lastMinuteShare) &&
            (identical(other.receivedOnPartyDay, receivedOnPartyDay) ||
                other.receivedOnPartyDay == receivedOnPartyDay));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        received,
        offered,
        longestAwaited,
        wishesAdded,
        newFriends,
        maxOfferedSameFriend,
        lastMinuteBookings,
        bookingsTotal,
        lastMinuteShare,
        receivedOnPartyDay);
  }

  @override
  String toString() {
    return 'YearRecapStats(received: $received, offered: $offered, longestAwaited: $longestAwaited, wishesAdded: $wishesAdded, newFriends: $newFriends, maxOfferedSameFriend: $maxOfferedSameFriend, lastMinuteBookings: $lastMinuteBookings, bookingsTotal: $bookingsTotal, lastMinuteShare: $lastMinuteShare, receivedOnPartyDay: $receivedOnPartyDay)';
  }
}

/// @nodoc
abstract mixin class _$YearRecapStatsCopyWith<$Res>
    implements $YearRecapStatsCopyWith<$Res> {
  factory _$YearRecapStatsCopyWith(
          _YearRecapStats value, $Res Function(_YearRecapStats) _then) =
      __$YearRecapStatsCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int received,
      int offered,
      @JsonKey(name: 'longest_awaited') YearRecapLongestAwaited? longestAwaited,
      @JsonKey(name: 'wishes_added') int wishesAdded,
      @JsonKey(name: 'new_friends') int newFriends,
      @JsonKey(name: 'max_offered_same_friend') int maxOfferedSameFriend,
      @JsonKey(name: 'last_minute_bookings') int lastMinuteBookings,
      @JsonKey(name: 'bookings_total') int bookingsTotal,
      @JsonKey(name: 'last_minute_share') num lastMinuteShare,
      @JsonKey(name: 'received_on_party_day') int receivedOnPartyDay});

  @override
  $YearRecapLongestAwaitedCopyWith<$Res>? get longestAwaited;
}

/// @nodoc
class __$YearRecapStatsCopyWithImpl<$Res>
    implements _$YearRecapStatsCopyWith<$Res> {
  __$YearRecapStatsCopyWithImpl(this._self, this._then);

  final _YearRecapStats _self;
  final $Res Function(_YearRecapStats) _then;

  /// Create a copy of YearRecapStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? received = null,
    Object? offered = null,
    Object? longestAwaited = freezed,
    Object? wishesAdded = null,
    Object? newFriends = null,
    Object? maxOfferedSameFriend = null,
    Object? lastMinuteBookings = null,
    Object? bookingsTotal = null,
    Object? lastMinuteShare = null,
    Object? receivedOnPartyDay = null,
  }) {
    return _then(_YearRecapStats(
      received: null == received
          ? _self.received
          : received // ignore: cast_nullable_to_non_nullable
              as int,
      offered: null == offered
          ? _self.offered
          : offered // ignore: cast_nullable_to_non_nullable
              as int,
      longestAwaited: freezed == longestAwaited
          ? _self.longestAwaited
          : longestAwaited // ignore: cast_nullable_to_non_nullable
              as YearRecapLongestAwaited?,
      wishesAdded: null == wishesAdded
          ? _self.wishesAdded
          : wishesAdded // ignore: cast_nullable_to_non_nullable
              as int,
      newFriends: null == newFriends
          ? _self.newFriends
          : newFriends // ignore: cast_nullable_to_non_nullable
              as int,
      maxOfferedSameFriend: null == maxOfferedSameFriend
          ? _self.maxOfferedSameFriend
          : maxOfferedSameFriend // ignore: cast_nullable_to_non_nullable
              as int,
      lastMinuteBookings: null == lastMinuteBookings
          ? _self.lastMinuteBookings
          : lastMinuteBookings // ignore: cast_nullable_to_non_nullable
              as int,
      bookingsTotal: null == bookingsTotal
          ? _self.bookingsTotal
          : bookingsTotal // ignore: cast_nullable_to_non_nullable
              as int,
      lastMinuteShare: null == lastMinuteShare
          ? _self.lastMinuteShare
          : lastMinuteShare // ignore: cast_nullable_to_non_nullable
              as num,
      receivedOnPartyDay: null == receivedOnPartyDay
          ? _self.receivedOnPartyDay
          : receivedOnPartyDay // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }

  /// Create a copy of YearRecapStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $YearRecapLongestAwaitedCopyWith<$Res>? get longestAwaited {
    if (_self.longestAwaited == null) {
      return null;
    }

    return $YearRecapLongestAwaitedCopyWith<$Res>(_self.longestAwaited!,
        (value) {
      return _then(_self.copyWith(longestAwaited: value));
    });
  }
}

/// @nodoc
mixin _$YearRecapProfile {
  @JsonKey(
      fromJson: YearRecapProfileKey.fromServerKey,
      toJson: YearRecapProfileKey.toServerKey)
  YearRecapProfileKey get key;
  num get score;

  /// Path in the public bucket `year-recap-illustrations`, null until the
  /// illustration is uploaded.
  @JsonKey(name: 'illustration_path')
  String? get illustrationPath;

  /// Create a copy of YearRecapProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $YearRecapProfileCopyWith<YearRecapProfile> get copyWith =>
      _$YearRecapProfileCopyWithImpl<YearRecapProfile>(
          this as YearRecapProfile, _$identity);

  /// Serializes this YearRecapProfile to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as YearRecapProfile;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is YearRecapProfile &&
            (identical(other.key, _this.key) || other.key == _this.key) &&
            (identical(other.score, _this.score) ||
                other.score == _this.score) &&
            (identical(other.illustrationPath, _this.illustrationPath) ||
                other.illustrationPath == _this.illustrationPath));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as YearRecapProfile;
    return Object.hash(
        runtimeType, _this.key, _this.score, _this.illustrationPath);
  }

  @override
  String toString() {
    final _this = this as YearRecapProfile;
    return 'YearRecapProfile(key: ${_this.key}, score: ${_this.score}, illustrationPath: ${_this.illustrationPath})';
  }
}

/// @nodoc
abstract mixin class $YearRecapProfileCopyWith<$Res> {
  factory $YearRecapProfileCopyWith(
          YearRecapProfile value, $Res Function(YearRecapProfile) _then) =
      _$YearRecapProfileCopyWithImpl;
  @useResult
  $Res call(
      {@JsonKey(
          fromJson: YearRecapProfileKey.fromServerKey,
          toJson: YearRecapProfileKey.toServerKey)
      YearRecapProfileKey key,
      num score,
      @JsonKey(name: 'illustration_path') String? illustrationPath});
}

/// @nodoc
class _$YearRecapProfileCopyWithImpl<$Res>
    implements $YearRecapProfileCopyWith<$Res> {
  _$YearRecapProfileCopyWithImpl(this._self, this._then);

  final YearRecapProfile _self;
  final $Res Function(YearRecapProfile) _then;

  /// Create a copy of YearRecapProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? key = null,
    Object? score = null,
    Object? illustrationPath = freezed,
  }) {
    return _then(YearRecapProfile(
      key: null == key
          ? _self.key
          : key // ignore: cast_nullable_to_non_nullable
              as YearRecapProfileKey,
      score: null == score
          ? _self.score
          : score // ignore: cast_nullable_to_non_nullable
              as num,
      illustrationPath: freezed == illustrationPath
          ? _self.illustrationPath
          : illustrationPath // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [YearRecapProfile].
extension YearRecapProfilePatterns on YearRecapProfile {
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
    TResult Function(_YearRecapProfile value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapProfile() when $default != null:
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
    TResult Function(_YearRecapProfile value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapProfile():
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
    TResult? Function(_YearRecapProfile value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapProfile() when $default != null:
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
            @JsonKey(
                fromJson: YearRecapProfileKey.fromServerKey,
                toJson: YearRecapProfileKey.toServerKey)
            YearRecapProfileKey key,
            num score,
            @JsonKey(name: 'illustration_path') String? illustrationPath)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapProfile() when $default != null:
        return $default(_that.key, _that.score, _that.illustrationPath);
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
            @JsonKey(
                fromJson: YearRecapProfileKey.fromServerKey,
                toJson: YearRecapProfileKey.toServerKey)
            YearRecapProfileKey key,
            num score,
            @JsonKey(name: 'illustration_path') String? illustrationPath)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapProfile():
        return $default(_that.key, _that.score, _that.illustrationPath);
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
            @JsonKey(
                fromJson: YearRecapProfileKey.fromServerKey,
                toJson: YearRecapProfileKey.toServerKey)
            YearRecapProfileKey key,
            num score,
            @JsonKey(name: 'illustration_path') String? illustrationPath)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapProfile() when $default != null:
        return $default(_that.key, _that.score, _that.illustrationPath);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _YearRecapProfile implements YearRecapProfile {
  const _YearRecapProfile(
      {@JsonKey(
          fromJson: YearRecapProfileKey.fromServerKey,
          toJson: YearRecapProfileKey.toServerKey)
      required this.key,
      this.score = 0,
      @JsonKey(name: 'illustration_path') this.illustrationPath});
  factory _YearRecapProfile.fromJson(Map<String, dynamic> json) =>
      _$YearRecapProfileFromJson(json);

  @override
  @JsonKey(
      fromJson: YearRecapProfileKey.fromServerKey,
      toJson: YearRecapProfileKey.toServerKey)
  final YearRecapProfileKey key;
  @override
  @JsonKey()
  final num score;

  /// Path in the public bucket `year-recap-illustrations`, null until the
  /// illustration is uploaded.
  @override
  @JsonKey(name: 'illustration_path')
  final String? illustrationPath;

  /// Create a copy of YearRecapProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$YearRecapProfileCopyWith<_YearRecapProfile> get copyWith =>
      __$YearRecapProfileCopyWithImpl<_YearRecapProfile>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$YearRecapProfileToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _YearRecapProfile &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.score, score) || other.score == score) &&
            (identical(other.illustrationPath, illustrationPath) ||
                other.illustrationPath == illustrationPath));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, key, score, illustrationPath);
  }

  @override
  String toString() {
    return 'YearRecapProfile(key: $key, score: $score, illustrationPath: $illustrationPath)';
  }
}

/// @nodoc
abstract mixin class _$YearRecapProfileCopyWith<$Res>
    implements $YearRecapProfileCopyWith<$Res> {
  factory _$YearRecapProfileCopyWith(
          _YearRecapProfile value, $Res Function(_YearRecapProfile) _then) =
      __$YearRecapProfileCopyWithImpl;
  @override
  @useResult
  $Res call(
      {@JsonKey(
          fromJson: YearRecapProfileKey.fromServerKey,
          toJson: YearRecapProfileKey.toServerKey)
      YearRecapProfileKey key,
      num score,
      @JsonKey(name: 'illustration_path') String? illustrationPath});
}

/// @nodoc
class __$YearRecapProfileCopyWithImpl<$Res>
    implements _$YearRecapProfileCopyWith<$Res> {
  __$YearRecapProfileCopyWithImpl(this._self, this._then);

  final _YearRecapProfile _self;
  final $Res Function(_YearRecapProfile) _then;

  /// Create a copy of YearRecapProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? key = null,
    Object? score = null,
    Object? illustrationPath = freezed,
  }) {
    return _then(_YearRecapProfile(
      key: null == key
          ? _self.key
          : key // ignore: cast_nullable_to_non_nullable
              as YearRecapProfileKey,
      score: null == score
          ? _self.score
          : score // ignore: cast_nullable_to_non_nullable
              as num,
      illustrationPath: freezed == illustrationPath
          ? _self.illustrationPath
          : illustrationPath // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc
mixin _$YearRecapData {
  int get year;
  YearRecapStats get stats;
  YearRecapProfile get profile;

  /// The pseudo of the friend the user offered the most to, null when nothing
  /// was offered or when several friends tie.
  @JsonKey(name: 'most_gifted_friend')
  String? get mostGiftedFriend;

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $YearRecapDataCopyWith<YearRecapData> get copyWith =>
      _$YearRecapDataCopyWithImpl<YearRecapData>(
          this as YearRecapData, _$identity);

  /// Serializes this YearRecapData to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as YearRecapData;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is YearRecapData &&
            (identical(other.year, _this.year) || other.year == _this.year) &&
            (identical(other.stats, _this.stats) ||
                other.stats == _this.stats) &&
            (identical(other.profile, _this.profile) ||
                other.profile == _this.profile) &&
            (identical(other.mostGiftedFriend, _this.mostGiftedFriend) ||
                other.mostGiftedFriend == _this.mostGiftedFriend));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as YearRecapData;
    return Object.hash(runtimeType, _this.year, _this.stats, _this.profile,
        _this.mostGiftedFriend);
  }

  @override
  String toString() {
    final _this = this as YearRecapData;
    return 'YearRecapData(year: ${_this.year}, stats: ${_this.stats}, profile: ${_this.profile}, mostGiftedFriend: ${_this.mostGiftedFriend})';
  }
}

/// @nodoc
abstract mixin class $YearRecapDataCopyWith<$Res> {
  factory $YearRecapDataCopyWith(
          YearRecapData value, $Res Function(YearRecapData) _then) =
      _$YearRecapDataCopyWithImpl;
  @useResult
  $Res call(
      {int year,
      YearRecapStats stats,
      YearRecapProfile profile,
      @JsonKey(name: 'most_gifted_friend') String? mostGiftedFriend});

  $YearRecapStatsCopyWith<$Res> get stats;
  $YearRecapProfileCopyWith<$Res> get profile;
}

/// @nodoc
class _$YearRecapDataCopyWithImpl<$Res>
    implements $YearRecapDataCopyWith<$Res> {
  _$YearRecapDataCopyWithImpl(this._self, this._then);

  final YearRecapData _self;
  final $Res Function(YearRecapData) _then;

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? year = null,
    Object? stats = null,
    Object? profile = null,
    Object? mostGiftedFriend = freezed,
  }) {
    return _then(YearRecapData(
      year: null == year
          ? _self.year
          : year // ignore: cast_nullable_to_non_nullable
              as int,
      stats: null == stats
          ? _self.stats
          : stats // ignore: cast_nullable_to_non_nullable
              as YearRecapStats,
      profile: null == profile
          ? _self.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as YearRecapProfile,
      mostGiftedFriend: freezed == mostGiftedFriend
          ? _self.mostGiftedFriend
          : mostGiftedFriend // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $YearRecapStatsCopyWith<$Res> get stats {
    return $YearRecapStatsCopyWith<$Res>(_self.stats, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $YearRecapProfileCopyWith<$Res> get profile {
    return $YearRecapProfileCopyWith<$Res>(_self.profile, (value) {
      return _then(_self.copyWith(profile: value));
    });
  }
}

/// Adds pattern-matching-related methods to [YearRecapData].
extension YearRecapDataPatterns on YearRecapData {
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
    TResult Function(_YearRecapData value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapData() when $default != null:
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
    TResult Function(_YearRecapData value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapData():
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
    TResult? Function(_YearRecapData value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapData() when $default != null:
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
    TResult Function(int year, YearRecapStats stats, YearRecapProfile profile,
            @JsonKey(name: 'most_gifted_friend') String? mostGiftedFriend)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _YearRecapData() when $default != null:
        return $default(
            _that.year, _that.stats, _that.profile, _that.mostGiftedFriend);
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
    TResult Function(int year, YearRecapStats stats, YearRecapProfile profile,
            @JsonKey(name: 'most_gifted_friend') String? mostGiftedFriend)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapData():
        return $default(
            _that.year, _that.stats, _that.profile, _that.mostGiftedFriend);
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
    TResult? Function(int year, YearRecapStats stats, YearRecapProfile profile,
            @JsonKey(name: 'most_gifted_friend') String? mostGiftedFriend)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _YearRecapData() when $default != null:
        return $default(
            _that.year, _that.stats, _that.profile, _that.mostGiftedFriend);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _YearRecapData implements YearRecapData {
  const _YearRecapData(
      {required this.year,
      required this.stats,
      required this.profile,
      @JsonKey(name: 'most_gifted_friend') this.mostGiftedFriend});
  factory _YearRecapData.fromJson(Map<String, dynamic> json) =>
      _$YearRecapDataFromJson(json);

  @override
  final int year;
  @override
  final YearRecapStats stats;
  @override
  final YearRecapProfile profile;

  /// The pseudo of the friend the user offered the most to, null when nothing
  /// was offered or when several friends tie.
  @override
  @JsonKey(name: 'most_gifted_friend')
  final String? mostGiftedFriend;

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$YearRecapDataCopyWith<_YearRecapData> get copyWith =>
      __$YearRecapDataCopyWithImpl<_YearRecapData>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$YearRecapDataToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _YearRecapData &&
            (identical(other.year, year) || other.year == year) &&
            (identical(other.stats, stats) || other.stats == stats) &&
            (identical(other.profile, profile) || other.profile == profile) &&
            (identical(other.mostGiftedFriend, mostGiftedFriend) ||
                other.mostGiftedFriend == mostGiftedFriend));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, year, stats, profile, mostGiftedFriend);
  }

  @override
  String toString() {
    return 'YearRecapData(year: $year, stats: $stats, profile: $profile, mostGiftedFriend: $mostGiftedFriend)';
  }
}

/// @nodoc
abstract mixin class _$YearRecapDataCopyWith<$Res>
    implements $YearRecapDataCopyWith<$Res> {
  factory _$YearRecapDataCopyWith(
          _YearRecapData value, $Res Function(_YearRecapData) _then) =
      __$YearRecapDataCopyWithImpl;
  @override
  @useResult
  $Res call(
      {int year,
      YearRecapStats stats,
      YearRecapProfile profile,
      @JsonKey(name: 'most_gifted_friend') String? mostGiftedFriend});

  @override
  $YearRecapStatsCopyWith<$Res> get stats;
  @override
  $YearRecapProfileCopyWith<$Res> get profile;
}

/// @nodoc
class __$YearRecapDataCopyWithImpl<$Res>
    implements _$YearRecapDataCopyWith<$Res> {
  __$YearRecapDataCopyWithImpl(this._self, this._then);

  final _YearRecapData _self;
  final $Res Function(_YearRecapData) _then;

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? year = null,
    Object? stats = null,
    Object? profile = null,
    Object? mostGiftedFriend = freezed,
  }) {
    return _then(_YearRecapData(
      year: null == year
          ? _self.year
          : year // ignore: cast_nullable_to_non_nullable
              as int,
      stats: null == stats
          ? _self.stats
          : stats // ignore: cast_nullable_to_non_nullable
              as YearRecapStats,
      profile: null == profile
          ? _self.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as YearRecapProfile,
      mostGiftedFriend: freezed == mostGiftedFriend
          ? _self.mostGiftedFriend
          : mostGiftedFriend // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $YearRecapStatsCopyWith<$Res> get stats {
    return $YearRecapStatsCopyWith<$Res>(_self.stats, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }

  /// Create a copy of YearRecapData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $YearRecapProfileCopyWith<$Res> get profile {
    return $YearRecapProfileCopyWith<$Res>(_self.profile, (value) {
      return _then(_self.copyWith(profile: value));
    });
  }
}

// dart format on
