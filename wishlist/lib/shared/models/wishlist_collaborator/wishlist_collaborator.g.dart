// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wishlist_collaborator.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$WishlistCollaboratorImpl _$$WishlistCollaboratorImplFromJson(
        Map<String, dynamic> json) =>
    _$WishlistCollaboratorImpl(
      id: json['id'] as String,
      wishlistId: (json['wishlist_id'] as num).toInt(),
      userId: json['user_id'] as String,
      role: $enumDecodeNullable(_$WishlistRoleEnumMap, json['role']) ??
          WishlistRole.editor,
      status: $enumDecode(_$WishlistInvitationStatusEnumMap, json['status']),
      invitedBy: json['invited_by'] as String?,
      order: (json['order'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      profile: json['profile'] == null
          ? null
          : Profile.fromJson(json['profile'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$WishlistCollaboratorImplToJson(
        _$WishlistCollaboratorImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'wishlist_id': instance.wishlistId,
      'user_id': instance.userId,
      'role': _$WishlistRoleEnumMap[instance.role]!,
      'status': _$WishlistInvitationStatusEnumMap[instance.status]!,
      'invited_by': instance.invitedBy,
      'order': instance.order,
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
