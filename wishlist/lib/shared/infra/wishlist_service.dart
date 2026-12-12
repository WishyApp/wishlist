import 'dart:math';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_stream_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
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

  /// Updates the wishlist. A collaborator only sends what they may change
  /// (name, color, icon): the other columns are the owner's, and a stale
  /// value of them would be refused.
  Future<Wishlist> updateWishlist(Wishlist wishlist) async {
    final userId = ref.read(userServiceProvider).getCurrentUserId();
    final wishlistUpdated = await updateEntity(
      wishlist,
      ref,
      wishlist.isOwnedBy(userId)
          ? _wishlistRepository.updateWishlist
          : _wishlistRepository.updateWishlistDetails,
    );

    return wishlistUpdated;
  }

  /// Saves the order of the user's wishlists, owned or collaborative, as
  /// [wishlists] lists them.
  ///
  /// Then reloads the user's wishlists stream, and returns its wishlists
  /// loaded after the save: a reorder of collaborative wishlists only sends
  /// no realtime event. `null` when nobody watches that stream, or when it
  /// could not be reloaded.
  Future<IList<Wishlist>?> updateWishlistsOrder(
    IList<Wishlist> wishlists,
  ) async {
    // Read before the await: Riverpod 3 throws on a Ref used after its
    // provider was rebuilt.
    final userId = ref.read(userServiceProvider).getCurrentUserId();
    final streamRepository = ref.read(wishlistStreamRepositoryProvider);
    await _wishlistRepository.reorderWishlists(
      [for (final wishlist in wishlists) wishlist.id],
    );
    return streamRepository.reloadWishlistsByUser(userId);
  }

  Future<int> getNextWishlistOrderByUser(String userId) async {
    final wishlists = await getWishlistsByUser(userId);
    if (wishlists.isEmpty) {
      return 0;
    }
    return wishlists.map((wishlist) => wishlist.displayOrder).reduce(max) + 1;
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
