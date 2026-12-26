import 'package:json_annotation/json_annotation.dart';

/// How friends give a wish: by booking it, or by pledging an amount towards
/// it (group gift). Column `wishs.funding_mode`.
enum WishFundingMode {
  @JsonValue('booking')
  booking,
  @JsonValue('group_gift')
  groupGift,
}
