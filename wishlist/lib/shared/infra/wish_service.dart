import 'dart:io';
import 'dart:typed_data';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/utils/update_entity.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

class WishService {
  WishService(this._wishRepository, this.ref);
  final WishRepository _wishRepository;
  final Ref ref;

  Future<IList<Wish>> getWishsFromWishlist(int wishlistId) async {
    return _wishRepository.getWishsFromWishlist(wishlistId);
  }

  Future<Wish> getWishById(int wishId) async {
    return _wishRepository.getWishById(wishId);
  }

  Future<int> getNbWishsByUser(String userId) async {
    return _wishRepository.getNbWishsByUser(userId);
  }

  Future<Wish> createWish(WishCreateRequest wishCreateRequest) async {
    return _wishRepository.createWish(wishCreateRequest);
  }

  /// [updatedBy]: the current user, for a caller that already awaited (the
  /// Ref is then not read).
  Future<Wish> updateWish(
    Wish wishToUpdate, {
    String? updatedBy,
  }) async {
    return updateEntity(
      wishToUpdate,
      ref,
      _wishRepository.updateWish,
      updatedBy: updatedBy,
    );
  }

  Future<void> setFavourite(int wishId, {required bool isFavourite}) async {
    // Same audit values as updateEntity: the RLS requires
    // updated_by = current user.
    await _wishRepository.updateWishFavourite(
      wishId: wishId,
      isFavourite: isFavourite,
      updatedBy: ref.read(userServiceProvider).getCurrentUserId(),
      updatedAt: DateTime.now(),
    );
  }

  Future<void> deleteWish(int wishId, {String? iconUrl}) async {
    // Supprimer les images si elles existent (principale + miniature)
    if (iconUrl != null && iconUrl.isNotEmpty) {
      // Le nettoyage des images est "best effort" : une erreur de stockage ne
      // doit jamais empêcher la suppression du wish.
      try {
        await _wishRepository.deleteWishImage(iconUrl);
      } catch (e) {
        // Ignorer : l'image principale sera orpheline mais le wish est supprimé
      }

      // Supprimer la miniature
      final thumbnailPath = iconUrl.replaceAll('.webp', '_thumb.webp');
      try {
        await _wishRepository.deleteWishImage(thumbnailPath);
      } catch (e) {
        // Ignorer si la miniature n'existe pas (anciennes images)
      }
    }

    // Supprimer le wish
    return _wishRepository.deleteWish(wishId);
  }

  Future<bool> hasWishesInWishlist(int wishlistId) async {
    final wishes = await getWishsFromWishlist(wishlistId);
    return wishes.isNotEmpty;
  }

  /// Crée un wish avec upload d'image optionnel
  Future<Wish> createWishWithImage({
    required WishCreateRequest wishCreateRequest,
    File? imageFile,
  }) async {
    // Lu avant le premier await : Riverpod 3 lève une exception sur un Ref
    // utilisé après la reconstruction de son provider.
    final currentUserId = imageFile == null
        ? null
        : ref.read(userServiceProvider).getCurrentUserId();
    // 1. Créer le wish d'abord (sans image)
    final createdWish = await _wishRepository.createWish(wishCreateRequest);

    if (imageFile == null) {
      return createdWish;
    }

    // 2. Uploader l'image et mettre à jour le wish. Si l'une des deux étapes
    // échoue, le wish créé est retiré avant de relancer l'erreur : le
    // formulaire reste ouvert avec l'erreur, et l'enregistrer de nouveau ne
    // doit pas créer un second wish.
    try {
      // Upload de l'image (on laisse l'erreur remonter si ça échoue)
      final imagePath = await uploadWishImage(
        imageFile,
        createdWish.id,
        currentUserId: currentUserId,
      );

      // Mise à jour du wish avec l'URL de l'image. Si elle échoue, les images
      // uploadées seraient orphelines : on les nettoie avant de relancer.
      try {
        return await updateWish(
          createdWish.copyWith(iconUrl: imagePath),
          updatedBy: currentUserId,
        );
      } catch (_) {
        await _deleteImageAndThumbnailBestEffort(imagePath);
        rethrow;
      }
    } catch (_) {
      await _deleteWishBestEffort(createdWish.id);
      rethrow;
    }
  }

  /// Best effort: the error that led here is the one reported, not this one.
  Future<void> _deleteWishBestEffort(int wishId) async {
    try {
      await _wishRepository.deleteWish(wishId);
    } on Object {
      // The wish stays, without image: as before this cleanup existed.
    }
  }

  /// Met à jour un wish avec gestion optionnelle de l'image
  /// - Si [imageFile] est fourni : upload de la nouvelle image
  /// - Si [deleteImage] est true : suppression de l'image existante
  /// - Sinon : mise à jour sans changement d'image
  Future<Wish> updateWishWithImage({
    required Wish wish,
    File? imageFile,
    bool deleteImage = false,
  }) async {
    final iconUrl = wish.iconUrl;
    // Lu avant le premier await, voir createWishWithImage
    final currentUserId = imageFile == null
        ? null
        : ref.read(userServiceProvider).getCurrentUserId();

    if (deleteImage && imageFile == null) {
      // Mise à jour du wish avec iconUrl vide (équivalent à null) d'abord :
      // si elle échoue, le wish ne doit pas pointer vers des fichiers
      // supprimés.
      final updatedWish = await updateWish(
        wish.copyWith(iconUrl: ''),
      );

      // Puis suppression des anciens fichiers (best effort)
      if (iconUrl != null && iconUrl.isNotEmpty) {
        await _deleteImageAndThumbnailBestEffort(iconUrl);
      }

      return updatedWish;
    }

    if (imageFile != null) {
      // 1. Upload de la nouvelle image (l'ancienne reste intacte tant que le
      // wish n'est pas à jour)
      final imagePath = await uploadWishImage(
        imageFile,
        wish.id,
        currentUserId: currentUserId,
      );

      // 2. Mise à jour du wish avec la nouvelle URL. Si elle échoue, on retire
      // les fichiers qu'on vient d'uploader et le wish garde son ancienne
      // image.
      final Wish updatedWish;
      try {
        updatedWish = await updateWish(
          wish.copyWith(iconUrl: imagePath),
          updatedBy: currentUserId,
        );
      } catch (_) {
        await _deleteImageAndThumbnailBestEffort(imagePath);
        rethrow;
      }

      // 3. Suppression de l'ancienne image si elle existe (best effort)
      if (iconUrl != null && iconUrl.isNotEmpty) {
        await _deleteImageAndThumbnailBestEffort(iconUrl);
      }

      return updatedWish;
    }

    return updateWish(wish);
  }

  /// Upload une image pour un wish. [currentUserId] : à fournir quand
  /// l'appelant est déjà passé par un await (voir [createWishWithImage]).
  Future<String> uploadWishImage(
    File imageFile,
    int wishId, {
    String? currentUserId,
  }) async {
    currentUserId ??= ref.read(userServiceProvider).getCurrentUserId();

    // Compression de l'image principale
    final processedImageData = await _processImage(imageFile);

    // Compression de la miniature
    final thumbnailData = await _processThumbnail(imageFile);

    // Utilisation d'un timestamp pour garantir un nom de fichier unique
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final baseName = 'wish_image_$timestamp';
    final fileName = '$baseName.webp';
    final thumbnailFileName = '${baseName}_thumb.webp';

    // Upload de l'image principale via le repository
    final filePath = await _wishRepository.uploadWishImage(
      userId: currentUserId,
      wishId: wishId,
      imageData: processedImageData,
      fileName: fileName,
    );

    // Upload de la miniature : si elle échoue, on retire l'image principale
    // pour ne pas laisser de fichier orphelin.
    try {
      await _wishRepository.uploadWishImage(
        userId: currentUserId,
        wishId: wishId,
        imageData: thumbnailData,
        fileName: thumbnailFileName,
      );
    } catch (_) {
      await _deleteImageAndThumbnailBestEffort(filePath);
      rethrow;
    }

    return filePath;
  }

  /// Supprime une image et sa miniature, sans jamais lever d'erreur.
  Future<void> _deleteImageAndThumbnailBestEffort(String imagePath) async {
    // Le nettoyage est "best effort" : une erreur de stockage ne doit jamais
    // faire échouer l'opération en cours.
    try {
      await _wishRepository.deleteWishImage(imagePath);
    } catch (e) {
      // Ignorer : le fichier sera orphelin mais l'opération reste valide
    }

    final thumbnailPath = imagePath.replaceAll('.webp', '_thumb.webp');
    try {
      await _wishRepository.deleteWishImage(thumbnailPath);
    } catch (e) {
      // Ignorer si la miniature n'existe pas (anciennes images)
    }
  }

  /// Récupère l'URL publique d'une image de wish
  String getWishImageUrl(String? imagePath, {bool thumbnail = false}) {
    if (imagePath == null || imagePath.isEmpty) {
      return '';
    }

    // Si on veut la miniature, on remplace .webp par _thumb.webp dans le path
    if (thumbnail) {
      // imagePath est du type: "userId/wishId/wish_image_timestamp.webp"
      // (ou "wishId/wish_image_timestamp.webp" pour les images envoyées avant
      // F010). On veut obtenir le même chemin avec "_thumb.webp".
      final thumbnailPath = imagePath.replaceFirst('.webp', '_thumb.webp');
      return _wishRepository.getWishImageUrl(thumbnailPath);
    }

    return _wishRepository.getWishImageUrl(imagePath);
  }

  /// Supprime une image de wish
  Future<void> deleteWishImage(String imagePath) async {
    if (imagePath.isNotEmpty) {
      await _wishRepository.deleteWishImage(imagePath);
    }
  }

  /// Compresse une image en WebP
  Future<Uint8List> _processImage(File imageFile) async {
    final compressedFile = await FlutterImageCompress.compressWithFile(
      imageFile.absolute.path,
      format: CompressFormat.webp,
      quality: 90,
      minWidth: 1024,
      minHeight: 1024,
    );

    if (compressedFile == null) {
      throw Exception('Failed to compress image');
    }

    return compressedFile;
  }

  /// Compresse une image en miniature (pour les listes)
  Future<Uint8List> _processThumbnail(File imageFile) async {
    final compressedFile = await FlutterImageCompress.compressWithFile(
      imageFile.absolute.path,
      format: CompressFormat.webp,
      quality: 80,
      minWidth: 256,
      minHeight: 256,
    );

    if (compressedFile == null) {
      throw Exception('Failed to compress thumbnail');
    }

    return compressedFile;
  }
}

final wishServiceProvider = Provider(
  (ref) => WishService(
    ref.watch(wishRepositoryProvider),
    ref,
  ),
);
