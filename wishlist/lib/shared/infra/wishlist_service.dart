import 'dart:math';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository_provider.dart';
import 'package:wishlist/shared/infra/utils/update_entity.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

class WishlistService {
  WishlistService(this._wishlistRepository, this._wishRepository, this.ref);
  final WishlistRepository _wishlistRepository;
  final WishRepository _wishRepository;
  final Ref ref;

  Future<Wishlist> createWishlist(WishlistCreateRequest wishlist) async {
    return _wishlistRepository.createWishlist(wishlist);
  }

  Future<IList<Wishlist>> getWishlistsByUser(String userId) async {
    return _wishlistRepository.getWishlistsByUser(userId);
  }

  Future<IList<Wishlist>> getPublicWishlistsByUser(String userId) async {
    return _wishlistRepository.getPublicWishlistsByUser(userId);
  }

  Future<int> getNbWishlistsByUser(String userId) async {
    return _wishlistRepository.getNbWishlistsByUser(userId);
  }

  Future<Wishlist?> findWishlistById(int wishlistId) async {
    return _wishlistRepository.findWishlistById(wishlistId);
  }

  Future<Wishlist> updateWishlist(Wishlist wishlist) async {
    final wishlistUpdated = await updateEntity(
      wishlist,
      ref,
      _wishlistRepository.updateWishlist,
    );

    return wishlistUpdated;
  }

  Future<void> updateWishlistsOrder(IList<Wishlist> wishlists) async {
    for (final wishlist in wishlists) {
      final wishlistUpdated =
          wishlist.copyWith(order: wishlists.indexOf(wishlist));
      await updateEntity(
        wishlistUpdated,
        ref,
        _wishlistRepository.updateWishlist,
      );
    }
  }

  Future<int> getNextWishlistOrderByUser(String userId) async {
    final wishlists = await getWishlistsByUser(userId);
    if (wishlists.isEmpty) {
      return 0;
    }
    return wishlists.map((wishlist) => wishlist.order).reduce(max) + 1;
  }

  Future<void> deleteWishlist(int wishlistId) async {
    final imagePaths = await _wishlistRepository.deleteWishlist(wishlistId);

    // Le nettoyage des images est "best effort" (comme dans
    // WishService.deleteWish) : une erreur de stockage ne doit jamais faire
    // échouer la suppression, déjà faite. Un seul appel pour toutes les
    // images, l'utilisateur n'attend pas N allers-retours.
    //
    // Les chemins à l'ancien format (`<wish id>/...`, premier segment qui n'est
    // pas un UUID) sont ignorés : la policy du bucket ne les autorise que tant
    // que le wish existe, et il vient d'être supprimé. Ils resteraient refusés
    // : ces images restent orphelines (à balayer à part).
    final paths = [
      for (final imagePath in imagePaths)
        if (_hasUserIdPrefix(imagePath)) ...[
          imagePath,
          imagePath.replaceAll('.webp', '_thumb.webp'),
        ],
    ];
    if (paths.isEmpty) {
      return;
    }
    try {
      await _wishRepository.deleteWishImages(paths);
    } catch (e) {
      // Ignorer : au pire des images orphelines, la wishlist est supprimée.
    }
  }

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  bool _hasUserIdPrefix(String path) => _uuid.hasMatch(path.split('/').first);
}

final wishlistServiceProvider = Provider(
  (ref) => WishlistService(
    ref.watch(wishlistRepositoryProvider),
    ref.watch(wishRepositoryProvider),
    ref,
  ),
);
