import 'package:freezed_annotation/freezed_annotation.dart';

part 'wishlist_invitation.freezed.dart';

/// An invitation of the current user to a collaborative wishlist, waiting for
/// an answer.
@freezed
abstract class WishlistInvitation with _$WishlistInvitation {
  const factory WishlistInvitation({
    required String id,
    required int wishlistId,
    required String wishlistName,
    required String wishlistColor,
    String? wishlistIconUrl,
    required String ownerId,
    required String ownerPseudo,
    String? ownerAvatarUrl,
    required DateTime createdAt,
  }) = _WishlistInvitation;

  const WishlistInvitation._();

  factory WishlistInvitation.fromRow(Map<String, dynamic> row) {
    final wishlist = row['wishlist'] as Map<String, dynamic>;
    final owner = wishlist['owner'] as Map<String, dynamic>;
    return WishlistInvitation(
      id: row['id'] as String,
      wishlistId: row['wishlist_id'] as int,
      wishlistName: wishlist['name'] as String,
      wishlistColor: wishlist['color'] as String,
      wishlistIconUrl: wishlist['icon_url'] as String?,
      ownerId: wishlist['id_owner'] as String,
      ownerPseudo: owner['pseudo'] as String,
      ownerAvatarUrl: owner['avatar_url'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }

  /// Columns to select on `wishlist_collaborators`: the invitation, its
  /// wishlist and the wishlist owner (an invitee reads both).
  static const selectColumns = 'id, wishlist_id, created_at, '
      'wishlist:wishlists!inner(name, color, icon_url, id_owner, '
      'owner:profiles!inner(pseudo, avatar_url))';
}
