// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'wishlist_collaborator.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

WishlistCollaborator _$WishlistCollaboratorFromJson(Map<String, dynamic> json) {
  return _WishlistCollaborator.fromJson(json);
}

/// @nodoc
mixin _$WishlistCollaborator {
  @JsonKey(name: 'id')
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'wishlist_id')
  int get wishlistId => throw _privateConstructorUsedError;
  @JsonKey(name: 'user_id')
  String get userId => throw _privateConstructorUsedError;
  @JsonKey(name: 'role')
  WishlistRole get role => throw _privateConstructorUsedError;
  @JsonKey(name: 'status')
  WishlistInvitationStatus get status => throw _privateConstructorUsedError;
  @JsonKey(name: 'invited_by')
  String? get invitedBy => throw _privateConstructorUsedError;

  /// Place of the wishlist among the collaborator's wishlists
  @JsonKey(name: 'order')
  int get order => throw _privateConstructorUsedError;
  @JsonKey(name: 'created_at')
  DateTime get createdAt => throw _privateConstructorUsedError;
  @JsonKey(name: 'profile', includeToJson: false)
  Profile? get profile => throw _privateConstructorUsedError;

  /// Serializes this WishlistCollaborator to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $WishlistCollaboratorCopyWith<WishlistCollaborator> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $WishlistCollaboratorCopyWith<$Res> {
  factory $WishlistCollaboratorCopyWith(WishlistCollaborator value,
          $Res Function(WishlistCollaborator) then) =
      _$WishlistCollaboratorCopyWithImpl<$Res, WishlistCollaborator>;
  @useResult
  $Res call(
      {@JsonKey(name: 'id') String id,
      @JsonKey(name: 'wishlist_id') int wishlistId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'role') WishlistRole role,
      @JsonKey(name: 'status') WishlistInvitationStatus status,
      @JsonKey(name: 'invited_by') String? invitedBy,
      @JsonKey(name: 'order') int order,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'profile', includeToJson: false) Profile? profile});
}

/// @nodoc
class _$WishlistCollaboratorCopyWithImpl<$Res,
        $Val extends WishlistCollaborator>
    implements $WishlistCollaboratorCopyWith<$Res> {
  _$WishlistCollaboratorCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? wishlistId = null,
    Object? userId = null,
    Object? role = null,
    Object? status = null,
    Object? invitedBy = freezed,
    Object? order = null,
    Object? createdAt = null,
    Object? profile = freezed,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistId: null == wishlistId
          ? _value.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as WishlistRole,
      status: null == status
          ? _value.status
          : status // ignore: cast_nullable_to_non_nullable
              as WishlistInvitationStatus,
      invitedBy: freezed == invitedBy
          ? _value.invitedBy
          : invitedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      order: null == order
          ? _value.order
          : order // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      profile: freezed == profile
          ? _value.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as Profile?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$WishlistCollaboratorImplCopyWith<$Res>
    implements $WishlistCollaboratorCopyWith<$Res> {
  factory _$$WishlistCollaboratorImplCopyWith(_$WishlistCollaboratorImpl value,
          $Res Function(_$WishlistCollaboratorImpl) then) =
      __$$WishlistCollaboratorImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@JsonKey(name: 'id') String id,
      @JsonKey(name: 'wishlist_id') int wishlistId,
      @JsonKey(name: 'user_id') String userId,
      @JsonKey(name: 'role') WishlistRole role,
      @JsonKey(name: 'status') WishlistInvitationStatus status,
      @JsonKey(name: 'invited_by') String? invitedBy,
      @JsonKey(name: 'order') int order,
      @JsonKey(name: 'created_at') DateTime createdAt,
      @JsonKey(name: 'profile', includeToJson: false) Profile? profile});
}

/// @nodoc
class __$$WishlistCollaboratorImplCopyWithImpl<$Res>
    extends _$WishlistCollaboratorCopyWithImpl<$Res, _$WishlistCollaboratorImpl>
    implements _$$WishlistCollaboratorImplCopyWith<$Res> {
  __$$WishlistCollaboratorImplCopyWithImpl(_$WishlistCollaboratorImpl _value,
      $Res Function(_$WishlistCollaboratorImpl) _then)
      : super(_value, _then);

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? wishlistId = null,
    Object? userId = null,
    Object? role = null,
    Object? status = null,
    Object? invitedBy = freezed,
    Object? order = null,
    Object? createdAt = null,
    Object? profile = freezed,
  }) {
    return _then(_$WishlistCollaboratorImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      wishlistId: null == wishlistId
          ? _value.wishlistId
          : wishlistId // ignore: cast_nullable_to_non_nullable
              as int,
      userId: null == userId
          ? _value.userId
          : userId // ignore: cast_nullable_to_non_nullable
              as String,
      role: null == role
          ? _value.role
          : role // ignore: cast_nullable_to_non_nullable
              as WishlistRole,
      status: null == status
          ? _value.status
          : status // ignore: cast_nullable_to_non_nullable
              as WishlistInvitationStatus,
      invitedBy: freezed == invitedBy
          ? _value.invitedBy
          : invitedBy // ignore: cast_nullable_to_non_nullable
              as String?,
      order: null == order
          ? _value.order
          : order // ignore: cast_nullable_to_non_nullable
              as int,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      profile: freezed == profile
          ? _value.profile
          : profile // ignore: cast_nullable_to_non_nullable
              as Profile?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
class _$WishlistCollaboratorImpl extends _WishlistCollaborator {
  const _$WishlistCollaboratorImpl(
      {@JsonKey(name: 'id') required this.id,
      @JsonKey(name: 'wishlist_id') required this.wishlistId,
      @JsonKey(name: 'user_id') required this.userId,
      @JsonKey(name: 'role') this.role = WishlistRole.editor,
      @JsonKey(name: 'status') required this.status,
      @JsonKey(name: 'invited_by') this.invitedBy,
      @JsonKey(name: 'order') this.order = 0,
      @JsonKey(name: 'created_at') required this.createdAt,
      @JsonKey(name: 'profile', includeToJson: false) this.profile})
      : super._();

  factory _$WishlistCollaboratorImpl.fromJson(Map<String, dynamic> json) =>
      _$$WishlistCollaboratorImplFromJson(json);

  @override
  @JsonKey(name: 'id')
  final String id;
  @override
  @JsonKey(name: 'wishlist_id')
  final int wishlistId;
  @override
  @JsonKey(name: 'user_id')
  final String userId;
  @override
  @JsonKey(name: 'role')
  final WishlistRole role;
  @override
  @JsonKey(name: 'status')
  final WishlistInvitationStatus status;
  @override
  @JsonKey(name: 'invited_by')
  final String? invitedBy;

  /// Place of the wishlist among the collaborator's wishlists
  @override
  @JsonKey(name: 'order')
  final int order;
  @override
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @override
  @JsonKey(name: 'profile', includeToJson: false)
  final Profile? profile;

  @override
  String toString() {
    return 'WishlistCollaborator(id: $id, wishlistId: $wishlistId, userId: $userId, role: $role, status: $status, invitedBy: $invitedBy, order: $order, createdAt: $createdAt, profile: $profile)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$WishlistCollaboratorImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.wishlistId, wishlistId) ||
                other.wishlistId == wishlistId) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.role, role) || other.role == role) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.invitedBy, invitedBy) ||
                other.invitedBy == invitedBy) &&
            (identical(other.order, order) || other.order == order) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.profile, profile) || other.profile == profile));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, id, wishlistId, userId, role,
      status, invitedBy, order, createdAt, profile);

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$WishlistCollaboratorImplCopyWith<_$WishlistCollaboratorImpl>
      get copyWith =>
          __$$WishlistCollaboratorImplCopyWithImpl<_$WishlistCollaboratorImpl>(
              this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$WishlistCollaboratorImplToJson(
      this,
    );
  }
}

abstract class _WishlistCollaborator extends WishlistCollaborator {
  const factory _WishlistCollaborator(
      {@JsonKey(name: 'id') required final String id,
      @JsonKey(name: 'wishlist_id') required final int wishlistId,
      @JsonKey(name: 'user_id') required final String userId,
      @JsonKey(name: 'role') final WishlistRole role,
      @JsonKey(name: 'status') required final WishlistInvitationStatus status,
      @JsonKey(name: 'invited_by') final String? invitedBy,
      @JsonKey(name: 'order') final int order,
      @JsonKey(name: 'created_at') required final DateTime createdAt,
      @JsonKey(name: 'profile', includeToJson: false)
      final Profile? profile}) = _$WishlistCollaboratorImpl;
  const _WishlistCollaborator._() : super._();

  factory _WishlistCollaborator.fromJson(Map<String, dynamic> json) =
      _$WishlistCollaboratorImpl.fromJson;

  @override
  @JsonKey(name: 'id')
  String get id;
  @override
  @JsonKey(name: 'wishlist_id')
  int get wishlistId;
  @override
  @JsonKey(name: 'user_id')
  String get userId;
  @override
  @JsonKey(name: 'role')
  WishlistRole get role;
  @override
  @JsonKey(name: 'status')
  WishlistInvitationStatus get status;
  @override
  @JsonKey(name: 'invited_by')
  String? get invitedBy;

  /// Place of the wishlist among the collaborator's wishlists
  @override
  @JsonKey(name: 'order')
  int get order;
  @override
  @JsonKey(name: 'created_at')
  DateTime get createdAt;
  @override
  @JsonKey(name: 'profile', includeToJson: false)
  Profile? get profile;

  /// Create a copy of WishlistCollaborator
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$WishlistCollaboratorImplCopyWith<_$WishlistCollaboratorImpl>
      get copyWith => throw _privateConstructorUsedError;
}
