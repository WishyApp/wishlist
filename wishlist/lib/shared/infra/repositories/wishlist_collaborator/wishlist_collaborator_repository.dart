import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';

/// Invitations to collaborative wishlists and their members. Every write goes
/// through a database function: the table is read-only for the app.
abstract class WishlistCollaboratorRepository {
  /// The owner invites accepted friends. A user already invited or already a
  /// member is skipped.
  Future<void> inviteCollaborators({
    required int wishlistId,
    required List<String> userIds,
  });

  /// The invitee accepts or declines.
  Future<void> respondToInvitation({
    required int wishlistId,
    required bool accept,
  });

  /// The owner cancels an invitation or removes a member.
  Future<void> removeCollaborator({
    required int wishlistId,
    required String userId,
  });

  /// A member leaves the wishlist.
  Future<void> leaveWishlist(int wishlistId);

  /// The invitations of [userId] waiting for an answer, the newest first.
  Future<IList<WishlistInvitation>> getPendingInvitations(String userId);
}
