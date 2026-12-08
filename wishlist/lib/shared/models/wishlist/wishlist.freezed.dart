// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wishlist.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Wishlist {
  @JsonKey(name: 'id')
  int get id;
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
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
  @JsonKey(name: 'updated_at')
  DateTime get updatedAt;

  /// Collaborators the current user can read: every row (pending included)
  /// for a member, the accepted ones for another reader. Read only.
  @JsonKey(name: 'collaborators', includeToJson: false)
  List<WishlistCollaborator> get collaborators;

  /// Place of the wishlist among the wishlists of the user whose list is
  /// shown, when they are a collaborator of it: [order] is the owner's.
  /// Set by the repository, never sent.
  @JsonKey(name: 'viewer_order', includeToJson: false)
  int? get viewerOrder;

  /// Serializes this Wishlist to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Wishlist;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Wishlist &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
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
                other.updatedBy == _this.updatedBy) &&
            (identical(other.updatedAt, _this.updatedAt) ||
                other.updatedAt == _this.updatedAt) &&
            const DeepCollectionEquality()
                .equals(other.collaborators, _this.collaborators) &&
            (identical(other.viewerOrder, _this.viewerOrder) ||
                other.viewerOrder == _this.viewerOrder));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Wishlist;
    return Object.hash(
        runtimeType,
        _this.id,
        _this.createdAt,
        _this.name,
        _this.idOwner,
        _this.color,
        _this.iconUrl,
        _this.isClosed,
        _this.endDate,
        _this.canOwnerSeeTakenWish,
        _this.visibility,
        _this.order,
        _this.updatedBy,
        _this.updatedAt,
        const DeepCollectionEquality().hash(_this.collaborators),
        _this.viewerOrder);
  }

  @override
  String toString() {
    final _this = this as Wishlist;
    return 'Wishlist(id: ${_this.id}, createdAt: ${_this.createdAt}, name: ${_this.name}, idOwner: ${_this.idOwner}, color: ${_this.color}, iconUrl: ${_this.iconUrl}, isClosed: ${_this.isClosed}, endDate: ${_this.endDate}, canOwnerSeeTakenWish: ${_this.canOwnerSeeTakenWish}, visibility: ${_this.visibility}, order: ${_this.order}, updatedBy: ${_this.updatedBy}, updatedAt: ${_this.updatedAt}, collaborators: ${_this.collaborators}, viewerOrder: ${_this.viewerOrder})';
  }
}

/// Adds pattern-matching-related methods to [Wishlist].
extension WishlistPatterns on Wishlist {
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
    TResult Function(_Wishlist value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Wishlist() when $default != null:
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
    TResult Function(_Wishlist value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wishlist():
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
    TResult? Function(_Wishlist value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wishlist() when $default != null:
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
            @JsonKey(name: 'id_owner') String idOwner,
            @JsonKey(name: 'color') String color,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_closed') bool isClosed,
            @JsonKey(name: 'end_date') DateTime? endDate,
            @JsonKey(name: 'can_owner_see_taken_wish')
            bool canOwnerSeeTakenWish,
            @JsonKey(name: 'visibility') WishlistVisibility visibility,
            @JsonKey(name: 'order') int order,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'collaborators', includeToJson: false)
            List<WishlistCollaborator> collaborators,
            @JsonKey(name: 'viewer_order', includeToJson: false)
            int? viewerOrder)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Wishlist() when $default != null:
        return $default(
            _that.id,
            _that.createdAt,
            _that.name,
            _that.idOwner,
            _that.color,
            _that.iconUrl,
            _that.isClosed,
            _that.endDate,
            _that.canOwnerSeeTakenWish,
            _that.visibility,
            _that.order,
            _that.updatedBy,
            _that.updatedAt,
            _that.collaborators,
            _that.viewerOrder);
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
            @JsonKey(name: 'id_owner') String idOwner,
            @JsonKey(name: 'color') String color,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_closed') bool isClosed,
            @JsonKey(name: 'end_date') DateTime? endDate,
            @JsonKey(name: 'can_owner_see_taken_wish')
            bool canOwnerSeeTakenWish,
            @JsonKey(name: 'visibility') WishlistVisibility visibility,
            @JsonKey(name: 'order') int order,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'collaborators', includeToJson: false)
            List<WishlistCollaborator> collaborators,
            @JsonKey(name: 'viewer_order', includeToJson: false)
            int? viewerOrder)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wishlist():
        return $default(
            _that.id,
            _that.createdAt,
            _that.name,
            _that.idOwner,
            _that.color,
            _that.iconUrl,
            _that.isClosed,
            _that.endDate,
            _that.canOwnerSeeTakenWish,
            _that.visibility,
            _that.order,
            _that.updatedBy,
            _that.updatedAt,
            _that.collaborators,
            _that.viewerOrder);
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
            @JsonKey(name: 'id_owner') String idOwner,
            @JsonKey(name: 'color') String color,
            @JsonKey(name: 'icon_url') String? iconUrl,
            @JsonKey(name: 'is_closed') bool isClosed,
            @JsonKey(name: 'end_date') DateTime? endDate,
            @JsonKey(name: 'can_owner_see_taken_wish')
            bool canOwnerSeeTakenWish,
            @JsonKey(name: 'visibility') WishlistVisibility visibility,
            @JsonKey(name: 'order') int order,
            @JsonKey(name: 'updated_by') String updatedBy,
            @JsonKey(name: 'updated_at') DateTime updatedAt,
            @JsonKey(name: 'collaborators', includeToJson: false)
            List<WishlistCollaborator> collaborators,
            @JsonKey(name: 'viewer_order', includeToJson: false)
            int? viewerOrder)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Wishlist() when $default != null:
        return $default(
            _that.id,
            _that.createdAt,
            _that.name,
            _that.idOwner,
            _that.color,
            _that.iconUrl,
            _that.isClosed,
            _that.endDate,
            _that.canOwnerSeeTakenWish,
            _that.visibility,
            _that.order,
            _that.updatedBy,
            _that.updatedAt,
            _that.collaborators,
            _that.viewerOrder);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Wishlist extends Wishlist {
  const _Wishlist(
      {@JsonKey(name: 'id') required this.id,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'name') required this.name,
      @JsonKey(name: 'id_owner') required this.idOwner,
      @JsonKey(name: 'color') required this.color,
      @JsonKey(name: 'icon_url') this.iconUrl,
      @JsonKey(name: 'is_closed') this.isClosed = false,
      @JsonKey(name: 'end_date') this.endDate,
      @JsonKey(name: 'can_owner_see_taken_wish')
      this.canOwnerSeeTakenWish = false,
      @JsonKey(name: 'visibility') this.visibility = WishlistVisibility.private,
      @JsonKey(name: 'order') required this.order,
      @JsonKey(name: 'updated_by') required this.updatedBy,
      @JsonKey(name: 'updated_at') required this.updatedAt,
      @JsonKey(name: 'collaborators', includeToJson: false)
      List<WishlistCollaborator> collaborators = const <WishlistCollaborator>[],
      @JsonKey(name: 'viewer_order', includeToJson: false) this.viewerOrder})
      : _collaborators = collaborators,
        super._();
  factory _Wishlist.fromJson(Map<String, dynamic> json) =>
      _$WishlistFromJson(json);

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
  @override
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  /// Collaborators the current user can read: every row (pending included)
  /// for a member, the accepted ones for another reader. Read only.
  final List<WishlistCollaborator> _collaborators;

  /// Collaborators the current user can read: every row (pending included)
  /// for a member, the accepted ones for another reader. Read only.
  @override
  @JsonKey(name: 'collaborators', includeToJson: false)
  List<WishlistCollaborator> get collaborators {
    if (_collaborators is EqualUnmodifiableListView) return _collaborators;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_collaborators);
  }

  /// Place of the wishlist among the wishlists of the user whose list is
  /// shown, when they are a collaborator of it: [order] is the owner's.
  /// Set by the repository, never sent.
  @override
  @JsonKey(name: 'viewer_order', includeToJson: false)
  final int? viewerOrder;

  @override
  Map<String, dynamic> toJson() {
    return _$WishlistToJson(
      this,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Wishlist &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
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
                other.updatedBy == updatedBy) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            const DeepCollectionEquality()
                .equals(other.collaborators, _collaborators) &&
            (identical(other.viewerOrder, viewerOrder) ||
                other.viewerOrder == viewerOrder));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
        runtimeType,
        id,
        createdAt,
        name,
        idOwner,
        color,
        iconUrl,
        isClosed,
        endDate,
        canOwnerSeeTakenWish,
        visibility,
        order,
        updatedBy,
        updatedAt,
        const DeepCollectionEquality().hash(_collaborators),
        viewerOrder);
  }

  @override
  String toString() {
    return 'Wishlist(id: $id, createdAt: $createdAt, name: $name, idOwner: $idOwner, color: $color, iconUrl: $iconUrl, isClosed: $isClosed, endDate: $endDate, canOwnerSeeTakenWish: $canOwnerSeeTakenWish, visibility: $visibility, order: $order, updatedBy: $updatedBy, updatedAt: $updatedAt, collaborators: $collaborators, viewerOrder: $viewerOrder)';
  }
}

// dart format on
