// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'completed_wish_with_details.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CompletedWishWithDetailsImpl _$$CompletedWishWithDetailsImplFromJson(
        Map<String, dynamic> json) =>
    _$CompletedWishWithDetailsImpl(
      wish: Wish.fromJson(json['wish'] as Map<String, dynamic>),
      fromWishlistId: (json['from_wishlist_id'] as num).toInt(),
      fromWishlistName: json['from_wishlist_name'] as String,
      ownerPseudo: json['owner_pseudo'] as String,
      ownerId: json['owner_id'] as String,
      ownerAvatarUrl: json['owner_avatar_url'] as String?,
      completedAt: DateTime.parse(json['completed_at'] as String),
      quantity: (json['quantity'] as num).toInt(),
      completedBy: json['completed_by'] as String?,
      isFromCollaborativeWishlist:
          json['from_collaborative_wishlist'] as bool? ?? false,
      isFromWishlistWithCollaborators:
          json['from_wishlist_with_collaborators'] as bool? ?? false,
    );

Map<String, dynamic> _$$CompletedWishWithDetailsImplToJson(
        _$CompletedWishWithDetailsImpl instance) =>
    <String, dynamic>{
      'wish': instance.wish,
      'from_wishlist_id': instance.fromWishlistId,
      'from_wishlist_name': instance.fromWishlistName,
      'owner_pseudo': instance.ownerPseudo,
      'owner_id': instance.ownerId,
      'owner_avatar_url': instance.ownerAvatarUrl,
      'completed_at': instance.completedAt.toIso8601String(),
      'quantity': instance.quantity,
      'completed_by': instance.completedBy,
      'from_collaborative_wishlist': instance.isFromCollaborativeWishlist,
      'from_wishlist_with_collaborators':
          instance.isFromWishlistWithCollaborators,
    };
