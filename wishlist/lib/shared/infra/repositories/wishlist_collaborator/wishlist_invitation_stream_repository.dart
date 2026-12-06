import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';

abstract class WishlistInvitationStreamRepository {
  /// The invitations of [userId] waiting for an answer, again at each change.
  Stream<IList<WishlistInvitation>> watchPendingInvitations(String userId);

  Future<void> dispose();
}
