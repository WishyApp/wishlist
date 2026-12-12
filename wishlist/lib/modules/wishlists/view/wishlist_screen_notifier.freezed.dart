// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wishlist_screen_notifier.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WishlistScreenState {
  WishlistStatsCardType get statCardSelected;
  WishSort get wishSort;
  String get searchQuery;
  bool get isSelectionMode;
  Set<int> get selectedWishIds;

  /// Une action sur la sélection est en cours (voir
  /// [WishlistScreenNotifier.runOnSelection]) : la sélection est figée et ses
  /// boutons inertes jusqu'à la fin
  bool get isSelectionActionRunning;

  /// Create a copy of WishlistScreenState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $WishlistScreenStateCopyWith<WishlistScreenState> get copyWith =>
      _$WishlistScreenStateCopyWithImpl<WishlistScreenState>(
          this as WishlistScreenState, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as WishlistScreenState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is WishlistScreenState &&
            (identical(other.statCardSelected, _this.statCardSelected) ||
                other.statCardSelected == _this.statCardSelected) &&
            (identical(other.wishSort, _this.wishSort) ||
                other.wishSort == _this.wishSort) &&
            (identical(other.searchQuery, _this.searchQuery) ||
                other.searchQuery == _this.searchQuery) &&
            (identical(other.isSelectionMode, _this.isSelectionMode) ||
                other.isSelectionMode == _this.isSelectionMode) &&
            const DeepCollectionEquality()
                .equals(other.selectedWishIds, _this.selectedWishIds) &&
            (identical(other.isSelectionActionRunning,
                    _this.isSelectionActionRunning) ||
                other.isSelectionActionRunning ==
                    _this.isSelectionActionRunning));
  }

  @override
  int get hashCode {
    final _this = this as WishlistScreenState;
    return Object.hash(
        runtimeType,
        _this.statCardSelected,
        _this.wishSort,
        _this.searchQuery,
        _this.isSelectionMode,
        const DeepCollectionEquality().hash(_this.selectedWishIds),
        _this.isSelectionActionRunning);
  }

  @override
  String toString() {
    final _this = this as WishlistScreenState;
    return 'WishlistScreenState(statCardSelected: ${_this.statCardSelected}, wishSort: ${_this.wishSort}, searchQuery: ${_this.searchQuery}, isSelectionMode: ${_this.isSelectionMode}, selectedWishIds: ${_this.selectedWishIds}, isSelectionActionRunning: ${_this.isSelectionActionRunning})';
  }
}

/// @nodoc
abstract mixin class $WishlistScreenStateCopyWith<$Res> {
  factory $WishlistScreenStateCopyWith(
          WishlistScreenState value, $Res Function(WishlistScreenState) _then) =
      _$WishlistScreenStateCopyWithImpl;
  @useResult
  $Res call(
      {WishlistStatsCardType statCardSelected,
      WishSort wishSort,
      String searchQuery,
      bool isSelectionMode,
      Set<int> selectedWishIds,
      bool isSelectionActionRunning});
}

/// @nodoc
class _$WishlistScreenStateCopyWithImpl<$Res>
    implements $WishlistScreenStateCopyWith<$Res> {
  _$WishlistScreenStateCopyWithImpl(this._self, this._then);

  final WishlistScreenState _self;
  final $Res Function(WishlistScreenState) _then;

  /// Create a copy of WishlistScreenState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? statCardSelected = null,
    Object? wishSort = null,
    Object? searchQuery = null,
    Object? isSelectionMode = null,
    Object? selectedWishIds = null,
    Object? isSelectionActionRunning = null,
  }) {
    return _then(WishlistScreenState(
      statCardSelected: null == statCardSelected
          ? _self.statCardSelected
          : statCardSelected // ignore: cast_nullable_to_non_nullable
              as WishlistStatsCardType,
      wishSort: null == wishSort
          ? _self.wishSort
          : wishSort // ignore: cast_nullable_to_non_nullable
              as WishSort,
      searchQuery: null == searchQuery
          ? _self.searchQuery
          : searchQuery // ignore: cast_nullable_to_non_nullable
              as String,
      isSelectionMode: null == isSelectionMode
          ? _self.isSelectionMode
          : isSelectionMode // ignore: cast_nullable_to_non_nullable
              as bool,
      selectedWishIds: null == selectedWishIds
          ? _self.selectedWishIds
          : selectedWishIds // ignore: cast_nullable_to_non_nullable
              as Set<int>,
      isSelectionActionRunning: null == isSelectionActionRunning
          ? _self.isSelectionActionRunning
          : isSelectionActionRunning // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

/// Adds pattern-matching-related methods to [WishlistScreenState].
extension WishlistScreenStatePatterns on WishlistScreenState {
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
    TResult Function(_WishlistScreenState value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistScreenState() when $default != null:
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
    TResult Function(_WishlistScreenState value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistScreenState():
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
    TResult? Function(_WishlistScreenState value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistScreenState() when $default != null:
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
            WishlistStatsCardType statCardSelected,
            WishSort wishSort,
            String searchQuery,
            bool isSelectionMode,
            Set<int> selectedWishIds,
            bool isSelectionActionRunning)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _WishlistScreenState() when $default != null:
        return $default(
            _that.statCardSelected,
            _that.wishSort,
            _that.searchQuery,
            _that.isSelectionMode,
            _that.selectedWishIds,
            _that.isSelectionActionRunning);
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
            WishlistStatsCardType statCardSelected,
            WishSort wishSort,
            String searchQuery,
            bool isSelectionMode,
            Set<int> selectedWishIds,
            bool isSelectionActionRunning)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistScreenState():
        return $default(
            _that.statCardSelected,
            _that.wishSort,
            _that.searchQuery,
            _that.isSelectionMode,
            _that.selectedWishIds,
            _that.isSelectionActionRunning);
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
            WishlistStatsCardType statCardSelected,
            WishSort wishSort,
            String searchQuery,
            bool isSelectionMode,
            Set<int> selectedWishIds,
            bool isSelectionActionRunning)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _WishlistScreenState() when $default != null:
        return $default(
            _that.statCardSelected,
            _that.wishSort,
            _that.searchQuery,
            _that.isSelectionMode,
            _that.selectedWishIds,
            _that.isSelectionActionRunning);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _WishlistScreenState implements WishlistScreenState {
  const _WishlistScreenState(
      {this.statCardSelected = WishlistStatsCardType.pending,
      this.wishSort = const WishSort(
          type: WishSortType.favorite, order: SortOrder.descending),
      this.searchQuery = '',
      this.isSelectionMode = false,
      Set<int> selectedWishIds = const <int>{},
      this.isSelectionActionRunning = false})
      : _selectedWishIds = selectedWishIds;

  @override
  @JsonKey()
  final WishlistStatsCardType statCardSelected;
  @override
  @JsonKey()
  final WishSort wishSort;
  @override
  @JsonKey()
  final String searchQuery;
  @override
  @JsonKey()
  final bool isSelectionMode;
  final Set<int> _selectedWishIds;
  @override
  @JsonKey()
  Set<int> get selectedWishIds {
    if (_selectedWishIds is EqualUnmodifiableSetView) return _selectedWishIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableSetView(_selectedWishIds);
  }

  /// Une action sur la sélection est en cours (voir
  /// [WishlistScreenNotifier.runOnSelection]) : la sélection est figée et ses
  /// boutons inertes jusqu'à la fin
  @override
  @JsonKey()
  final bool isSelectionActionRunning;

  /// Create a copy of WishlistScreenState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$WishlistScreenStateCopyWith<_WishlistScreenState> get copyWith =>
      __$WishlistScreenStateCopyWithImpl<_WishlistScreenState>(
          this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _WishlistScreenState &&
            (identical(other.statCardSelected, statCardSelected) ||
                other.statCardSelected == statCardSelected) &&
            (identical(other.wishSort, wishSort) ||
                other.wishSort == wishSort) &&
            (identical(other.searchQuery, searchQuery) ||
                other.searchQuery == searchQuery) &&
            (identical(other.isSelectionMode, isSelectionMode) ||
                other.isSelectionMode == isSelectionMode) &&
            const DeepCollectionEquality()
                .equals(other.selectedWishIds, _selectedWishIds) &&
            (identical(
                    other.isSelectionActionRunning, isSelectionActionRunning) ||
                other.isSelectionActionRunning == isSelectionActionRunning));
  }

  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        statCardSelected,
        wishSort,
        searchQuery,
        isSelectionMode,
        const DeepCollectionEquality().hash(_selectedWishIds),
        isSelectionActionRunning);
  }

  @override
  String toString() {
    return 'WishlistScreenState(statCardSelected: $statCardSelected, wishSort: $wishSort, searchQuery: $searchQuery, isSelectionMode: $isSelectionMode, selectedWishIds: $selectedWishIds, isSelectionActionRunning: $isSelectionActionRunning)';
  }
}

/// @nodoc
abstract mixin class _$WishlistScreenStateCopyWith<$Res>
    implements $WishlistScreenStateCopyWith<$Res> {
  factory _$WishlistScreenStateCopyWith(_WishlistScreenState value,
          $Res Function(_WishlistScreenState) _then) =
      __$WishlistScreenStateCopyWithImpl;
  @override
  @useResult
  $Res call(
      {WishlistStatsCardType statCardSelected,
      WishSort wishSort,
      String searchQuery,
      bool isSelectionMode,
      Set<int> selectedWishIds,
      bool isSelectionActionRunning});
}

/// @nodoc
class __$WishlistScreenStateCopyWithImpl<$Res>
    implements _$WishlistScreenStateCopyWith<$Res> {
  __$WishlistScreenStateCopyWithImpl(this._self, this._then);

  final _WishlistScreenState _self;
  final $Res Function(_WishlistScreenState) _then;

  /// Create a copy of WishlistScreenState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? statCardSelected = null,
    Object? wishSort = null,
    Object? searchQuery = null,
    Object? isSelectionMode = null,
    Object? selectedWishIds = null,
    Object? isSelectionActionRunning = null,
  }) {
    return _then(_WishlistScreenState(
      statCardSelected: null == statCardSelected
          ? _self.statCardSelected
          : statCardSelected // ignore: cast_nullable_to_non_nullable
              as WishlistStatsCardType,
      wishSort: null == wishSort
          ? _self.wishSort
          : wishSort // ignore: cast_nullable_to_non_nullable
              as WishSort,
      searchQuery: null == searchQuery
          ? _self.searchQuery
          : searchQuery // ignore: cast_nullable_to_non_nullable
              as String,
      isSelectionMode: null == isSelectionMode
          ? _self.isSelectionMode
          : isSelectionMode // ignore: cast_nullable_to_non_nullable
              as bool,
      selectedWishIds: null == selectedWishIds
          ? _self._selectedWishIds
          : selectedWishIds // ignore: cast_nullable_to_non_nullable
              as Set<int>,
      isSelectionActionRunning: null == isSelectionActionRunning
          ? _self.isSelectionActionRunning
          : isSelectionActionRunning // ignore: cast_nullable_to_non_nullable
              as bool,
    ));
  }
}

// dart format on
