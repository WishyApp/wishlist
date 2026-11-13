import 'dart:typed_data';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

abstract class WishRepository {
  Future<IList<Wish>> getWishsFromWishlist(int wishlistId);
  Future<Wish> getWishById(int wishId);
  Future<int> getNbWishsByUser(String userId);
  Future<IList<BookedWishWithDetails>> getBookedWishesByUser(String userId);
  Future<Wish> createWish(WishCreateRequest wishlist);
  Future<Wish> updateWish(Wish wish);

  /// Writes only `is_favourite` (plus the audit columns the RLS checks), so a
  /// stale snapshot of the other fields is never written back.
  Future<void> updateWishFavourite({
    required int wishId,
    required bool isFavourite,
    required String updatedBy,
    required DateTime updatedAt,
  });
  Future<void> deleteWish(int wishId);

  // Gestion des images de wishs
  Future<String> uploadWishImage({
    required String userId,
    required int wishId,
    required Uint8List imageData,
    required String fileName,
  });

  String getWishImageUrl(String imagePath);

  Future<void> deleteWishImage(String imagePath);

  /// Deletes several images from Storage in one call.
  Future<void> deleteWishImages(List<String> imagePaths);
}
