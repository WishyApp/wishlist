import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

abstract class WishlistRepository {
  Future<Wishlist> createWishlist(WishlistCreateRequest wishlist);

  /// The wishlists of [userId]: owned and collaborative (accepted), not
  /// archived, in the user's order.
  Future<IList<Wishlist>> getWishlistsByUser(String userId);

  /// The public wishlists of [userId], owned and collaborative, in the user's
  /// order.
  Future<IList<Wishlist>> getPublicWishlistsByUser(String userId);

  Future<int> getNbWishlistsByUser(String userId);

  /// Renvoie `null` si la wishlist n'existe pas ou a été archivée
  Future<Wishlist?> findWishlistById(int wishlistId);

  Future<Wishlist> updateWishlist(Wishlist wishlist);

  /// Updates what a collaborator may change: name, color and icon (plus
  /// updated_by and updated_at). The other columns are the owner's.
  Future<Wishlist> updateWishlistDetails(Wishlist wishlist);

  /// Saves the order of the current user's wishlists, owned or collaborative:
  /// [wishlistIds] in the order the user sees them.
  Future<void> reorderWishlists(List<int> wishlistIds);

  /// Deletes the wishlist, or archives it when it holds received wishes.
  ///
  /// Returns the image paths (`icon_url`) of the wishes that were deleted, for
  /// the caller to remove them from Storage. Empty when there is none.
  Future<List<String>> deleteWishlist(int wishlistId);

  /// The most recent activity (creation, wishes added or changed) of each
  /// open wishlist of the current user, by wishlist id.
  Future<Map<int, DateTime>> getLastActivityByWishlist();
}
