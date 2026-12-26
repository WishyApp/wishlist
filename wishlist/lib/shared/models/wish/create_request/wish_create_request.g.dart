// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wish_create_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WishCreateRequest _$WishCreateRequestFromJson(Map<String, dynamic> json) =>
    _WishCreateRequest(
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num?)?.toDouble(),
      currency: json['currency'] as String,
      linkUrl: json['link_url'] as String?,
      iconUrl: json['icon_url'] as String?,
      isFavourite: json['is_favourite'] as bool? ?? false,
      quantity: (json['quantity'] as num?)?.toInt(),
      wishlistId: (json['wishlist_id'] as num).toInt(),
      updatedBy: json['updated_by'] as String,
      fundingMode:
          $enumDecodeNullable(_$WishFundingModeEnumMap, json['funding_mode']) ??
              WishFundingMode.booking,
      potUrl: json['pot_url'] as String?,
    );

Map<String, dynamic> _$WishCreateRequestToJson(_WishCreateRequest instance) =>
    <String, dynamic>{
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
      'funding_mode': _$WishFundingModeEnumMap[instance.fundingMode]!,
      'pot_url': instance.potUrl,
    };

const _$WishFundingModeEnumMap = {
  WishFundingMode.booking: 'booking',
  WishFundingMode.groupGift: 'group_gift',
};
