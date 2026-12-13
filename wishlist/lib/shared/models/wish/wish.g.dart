// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wish.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Wish _$WishFromJson(Map<String, dynamic> json) => _Wish(
      id: (json['id'] as num).toInt(),
      createdAt: DateTime.parse(json['created_at'] as String),
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num?)?.toDouble(),
      currency: json['currency'] as String? ?? 'EUR',
      linkUrl: json['link_url'] as String?,
      iconUrl: json['icon_url'] as String?,
      isFavourite: json['is_favourite'] as bool? ?? false,
      quantity: (json['quantity'] as num).toInt(),
      wishlistId: (json['wishlist_id'] as num).toInt(),
      updatedBy: json['updated_by'] as String,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      createdBy: json['created_by'] as String?,
      takenByUser: json['taken_by_user'] == null
          ? const IListConst([])
          : IList<WishTakenByUser>.fromJson(
              json['taken_by_user'],
              (value) =>
                  WishTakenByUser.fromJson(value as Map<String, dynamic>)),
      fundingMode: $enumDecodeNullable(
              _$WishFundingModeEnumMap, json['funding_mode'],
              unknownValue: WishFundingMode.booking) ??
          WishFundingMode.booking,
      potUrl: json['pot_url'] as String?,
      contributions: json['contributions'] == null
          ? const IListConst([])
          : IList<WishContribution>.fromJson(
              json['contributions'],
              (value) =>
                  WishContribution.fromJson(value as Map<String, dynamic>)),
    );

Map<String, dynamic> _$WishToJson(_Wish instance) => <String, dynamic>{
      'id': instance.id,
      'created_at': instance.createdAt.toIso8601String(),
      'name': instance.name,
      'description': instance.description,
      'price': instance.price,
      'currency': instance.currency,
      'link_url': instance.linkUrl,
      'icon_url': instance.iconUrl,
      'is_favourite': instance.isFavourite,
      'quantity': instance.quantity,
      'wishlist_id': instance.wishlistId,
      'updated_by': instance.updatedBy,
      'updated_at': instance.updatedAt.toIso8601String(),
      'funding_mode': _$WishFundingModeEnumMap[instance.fundingMode]!,
      'pot_url': instance.potUrl,
    };

const _$WishFundingModeEnumMap = {
  WishFundingMode.booking: 'booking',
  WishFundingMode.groupGift: 'group_gift',
};
