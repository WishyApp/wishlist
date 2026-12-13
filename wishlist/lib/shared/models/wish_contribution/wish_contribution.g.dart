// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wish_contribution.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WishContribution _$WishContributionFromJson(Map<String, dynamic> json) =>
    _WishContribution(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      userPseudo: json['user_pseudo'] as String?,
      userAvatarUrl: json['user_avatar_url'] as String?,
    );

Map<String, dynamic> _$WishContributionToJson(_WishContribution instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'created_at': instance.createdAt.toIso8601String(),
    };
