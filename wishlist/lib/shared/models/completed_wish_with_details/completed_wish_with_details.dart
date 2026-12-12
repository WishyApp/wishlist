import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

part 'completed_wish_with_details.freezed.dart';
part 'completed_wish_with_details.g.dart';

@freezed
abstract class CompletedWishWithDetails with _$CompletedWishWithDetails {
  const factory CompletedWishWithDetails({
    required Wish wish,
    @JsonKey(name: 'from_wishlist_id') required int fromWishlistId,
    @JsonKey(name: 'from_wishlist_name') required String fromWishlistName,
    @JsonKey(name: 'owner_pseudo') required String ownerPseudo,
    @JsonKey(name: 'owner_id') required String ownerId,
    @JsonKey(name: 'owner_avatar_url') String? ownerAvatarUrl,

    /// The day the wish was received (local midnight)
    @JsonKey(name: 'completed_at') required DateTime completedAt,
    @JsonKey(name: 'quantity') required int quantity,

    /// Who marked the wish as received: the user, or another member of a
    /// collaborative wishlist. Null once that account is deleted.
    @JsonKey(name: 'completed_by') String? completedBy,

    /// The wish comes from a collaborative wishlist (an accepted
    /// collaborator): every member received it.
    @JsonKey(name: 'from_collaborative_wishlist')
    @Default(false)
    bool isFromCollaborativeWishlist,

    /// Its wishlist has collaborators, invitations included: the database
    /// refuses to restore it to another wishlist.
    @JsonKey(name: 'from_wishlist_with_collaborators')
    @Default(false)
    bool isFromWishlistWithCollaborators,
  }) = _CompletedWishWithDetails;

  const CompletedWishWithDetails._();

  factory CompletedWishWithDetails.fromJson(Map<String, dynamic> json) =>
      _$CompletedWishWithDetailsFromJson(json);

  static const deletedWishlistName = '';

  bool get isFromDeletedWishlist => fromWishlistName == deletedWishlistName;
}
