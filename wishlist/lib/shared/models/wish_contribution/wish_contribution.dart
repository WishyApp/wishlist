import 'package:freezed_annotation/freezed_annotation.dart';

part 'wish_contribution.freezed.dart';
part 'wish_contribution.g.dart';

/// A pledge towards a group gift (row of `wish_contributions`), without its
/// amount: only the user who pledged may read it, through
/// `get_group_gift_progress`.
@freezed
abstract class WishContribution with _$WishContribution {
  const factory WishContribution({
    @JsonKey(name: 'id') required String id,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    // Profile of the user who pledged (embedded, flattened by the repository)
    @JsonKey(name: 'user_pseudo', includeToJson: false) String? userPseudo,
    @JsonKey(name: 'user_avatar_url', includeToJson: false)
    String? userAvatarUrl,
  }) = _WishContribution;

  const WishContribution._();

  factory WishContribution.fromJson(Map<String, dynamic> json) =>
      _$WishContributionFromJson(json);
}
