// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wishlist_collaborator.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WishlistCollaborator _$WishlistCollaboratorFromJson(
        Map<String, dynamic> json) =>
    _WishlistCollaborator(
      id: json['id'] as String,
      wishlistId: (json['wishlist_id'] as num).toInt(),
      userId: json['user_id'] as String,
      role: $enumDecodeNullable(_$WishlistRoleEnumMap, json['role']) ??
          WishlistRole.editor,
      status: $enumDecode(_$WishlistInvitationStatusEnumMap, json['status']),
      createdAt: DateTime.parse(json['created_at'] as String),
      profile: json['profile'] == null
          ? null
          : Profile.fromJson(json['profile'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$WishlistCollaboratorToJson(
        _WishlistCollaborator instance) =>
    <String, dynamic>{
      'id': instance.id,
      'wishlist_id': instance.wishlistId,
      'user_id': instance.userId,
      'role': _$WishlistRoleEnumMap[instance.role]!,
      'status': _$WishlistInvitationStatusEnumMap[instance.status]!,
      'created_at': instance.createdAt.toIso8601String(),
    };

const _$WishlistRoleEnumMap = {
  WishlistRole.editor: 'editor',
  WishlistRole.admin: 'admin',
};

const _$WishlistInvitationStatusEnumMap = {
  WishlistInvitationStatus.pending: 'pending',
  WishlistInvitationStatus.accepted: 'accepted',
};
