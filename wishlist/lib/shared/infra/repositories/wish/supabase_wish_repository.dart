import 'dart:typed_data';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

/// Chemin d'une image de wish dans le bucket : préfixé par l'id de
/// l'utilisateur, comme les avatars (les policies storage le vérifient).
String wishImageStoragePath({
  required String userId,
  required int wishId,
  required String fileName,
}) =>
    '$userId/$wishId/$fileName';

class SupabaseWishRepository implements WishRepository {
  SupabaseWishRepository(this._client);
  final SupabaseClient _client;
  static const _wishsTableName = 'wishs';
  static const _wishTakenByUserTableName = 'wish_taken_by_user';
  static const _userCompletedWishsTableName = 'user_completed_wishs';
  static const _receiptRequestsTableName = 'receipt_requests';
  static const _wishImagesBucket = 'wish-images';

  @override
  Future<IList<Wish>> getWishsFromWishlist(int wishlistId) async {
    return executeSafely(
      () async {
        final wishsJson = await _client
            .from(_wishsTableName)
            .select('''
              *, 
              taken_by_user:$_wishTakenByUserTableName(
                *,
                profiles(
                  pseudo,
                  avatar_url
                )
              )
            ''')
            .eq('wishlist_id', wishlistId)
            .order('is_favourite', ascending: false)
            .order('created_at');

        return wishsJson.map(_parseWishWithProfiles).toIList();
      },
      errorMessage: 'Failed to get wishs from wishlist',
    );
  }

  @override
  Future<Wish> getWishById(int wishId) async {
    return executeSafely(
      () async {
        final wishJson = await _client.from(_wishsTableName).select('''
              *, 
              taken_by_user:$_wishTakenByUserTableName(
                *,
                profiles(
                  pseudo,
                  avatar_url
                )
              )
            ''').eq('id', wishId).single();

        return _parseWishWithProfiles(wishJson);
      },
      errorMessage: 'Failed to get wish by id',
    );
  }

  @override
  Future<int> getNbWishsByUser(String userId) async {
    return executeSafely(
      () async {
        return await _client.rpc(
          'nb_wishs_by_user',
          params: {
            'user_id': userId,
          },
        );
      },
      errorMessage: 'Failed to get number of wishs by user',
    );
  }

  @override
  Future<IList<BookedWishWithDetails>> getBookedWishesByUser(
    String userId,
  ) async {
    return executeSafely(
      () async {
        final response = await _client
            .from(_wishTakenByUserTableName)
            .select('''
              quantity,
              $_receiptRequestsTableName(*),
              wishs!inner(
                *,
                taken_by_user:$_wishTakenByUserTableName(*),
                $_userCompletedWishsTableName(
                  user_id,
                  quantity,
                  updated_at
                ),
                wishlists!inner(
                  name,
                  id_owner,
                  profiles!inner(
                    pseudo,
                    avatar_url
                  )
                )
              )
            ''')
            .eq('user_id', userId)
            .isFilter('wishs.wishlists.deleted_at', null)
            .order('created_at', ascending: false);

        return response.map((item) {
          final wishData = item['wishs'] as Map<String, dynamic>;
          final wishlistData = wishData['wishlists'] as Map<String, dynamic>;
          final profileData = wishlistData['profiles'] as Map<String, dynamic>;
          final ownerId = wishlistData['id_owner'] as String;
          // Only the owner's receipt counts, as everywhere else
          final ownerReceipt =
              (wishData[_userCompletedWishsTableName] as List<dynamic>? ?? [])
                  .cast<Map<String, dynamic>>()
                  .where((receipt) => receipt['user_id'] == ownerId)
                  .firstOrNull;
          // Last change of the received quantity: when the wish became given
          final receivedAt = ownerReceipt?['updated_at'] as String?;

          // One request per booking: PostgREST embeds it as an object
          // (one-to-one through the booking key), or as a list.
          final request = switch (item[_receiptRequestsTableName]) {
            final Map<String, dynamic> row => row,
            final List<dynamic> rows when rows.isNotEmpty =>
              rows.first as Map<String, dynamic>,
            _ => null,
          };

          return BookedWishWithDetails(
            wish: Wish.fromJson(wishData),
            bookedQuantity: item['quantity'] as int,
            wishlistName: wishlistData['name'] as String,
            ownerId: ownerId,
            ownerPseudo: profileData['pseudo'] as String,
            ownerAvatarUrl: profileData['avatar_url'] as String?,
            receivedQuantity: ownerReceipt?['quantity'] as int? ?? 0,
            receivedAt: receivedAt == null ? null : DateTime.parse(receivedAt),
            receiptRequest:
                request == null ? null : ReceiptRequest.fromRow(request),
          );
        }).toIList();
      },
      errorMessage: 'Failed to get booked wishes by user',
    );
  }

  @override
  Future<Wish> createWish(WishCreateRequest wishCreateRequest) async {
    return executeSafely(
      () async {
        final wishJson = await _client
            .from(_wishsTableName)
            .insert(wishCreateRequest.toJson())
            .select()
            .single();

        final wish = Wish.fromJson(wishJson);

        return wish;
      },
      errorMessage: 'Failed to create wish',
    );
  }

  @override
  Future<Wish> updateWish(Wish wishToUpdate) async {
    return executeSafely(
      () async {
        final wishJson = await _client
            .from(_wishsTableName)
            .update(wishToUpdate.toJson())
            .eq('id', wishToUpdate.id)
            .select('''
              *, 
              taken_by_user:$_wishTakenByUserTableName(
                *,
                profiles(
                  pseudo,
                  avatar_url
                )
              )
            ''').single();

        final wish = _parseWishWithProfiles(wishJson);

        return wish;
      },
      errorMessage: 'Failed to update wish',
    );
  }

  @override
  Future<void> updateWishFavourite({
    required int wishId,
    required bool isFavourite,
    required String updatedBy,
    required DateTime updatedAt,
  }) async {
    return executeSafely(
      () async {
        // select + single: an update the RLS filters out matches no row and
        // must fail instead of passing silently.
        await _client
            .from(_wishsTableName)
            .update({
              'is_favourite': isFavourite,
              'updated_by': updatedBy,
              'updated_at': updatedAt.toIso8601String(),
            })
            .eq('id', wishId)
            .select('id')
            .single();
      },
      errorMessage: 'Failed to update wish favourite',
    );
  }

  @override
  Future<void> deleteWish(int wishId) async {
    return executeSafely(
      () async {
        await _client.from(_wishsTableName).delete().eq('id', wishId);
      },
      errorMessage: 'Failed to delete wish',
    );
  }

  @override
  Future<String> uploadWishImage({
    required String userId,
    required int wishId,
    required Uint8List imageData,
    required String fileName,
  }) async {
    return executeSafely(
      () async {
        final filePath = wishImageStoragePath(
          userId: userId,
          wishId: wishId,
          fileName: fileName,
        );

        try {
          await _client.storage
              .from(_wishImagesBucket)
              .uploadBinary(filePath, imageData);

          return filePath;
        } on StorageException catch (e) {
          // 409 = fichier déjà présent : réessai en upsert (logique métier).
          // Ne pas remonter en AppException : pas une erreur à afficher.
          if (e.statusCode == '409') {
            await _client.storage.from(_wishImagesBucket).uploadBinary(
                  filePath,
                  imageData,
                  fileOptions: const FileOptions(upsert: true),
                );

            return filePath;
          }

          rethrow;
        }
      },
      errorMessage: 'Failed to upload wish image to bucket $_wishImagesBucket',
    );
  }

  @override
  String getWishImageUrl(String imagePath) {
    return _client.storage.from(_wishImagesBucket).getPublicUrl(imagePath);
  }

  @override
  Future<void> deleteWishImage(String imagePath) async {
    return executeSafely(
      () async {
        await _client.storage.from(_wishImagesBucket).remove([imagePath]);
      },
      errorMessage: 'Failed to delete wish image',
    );
  }

  @override
  Future<void> deleteWishImages(List<String> imagePaths) async {
    return executeSafely(
      () async {
        await _client.storage.from(_wishImagesBucket).remove(imagePaths);
      },
      errorMessage: 'Failed to delete wish images',
    );
  }

  /// Parse un JSON de wish en incluant les données des profils
  /// dans la liste taken_by_user
  Wish _parseWishWithProfiles(Map<String, dynamic> json) {
    try {
      // Créer une copie du JSON pour ne pas modifier l'original
      final jsonCopy = Map<String, dynamic>.from(json);

      // Transformer les données taken_by_user pour inclure pseudo et avatar_url
      final takenByUserList = jsonCopy['taken_by_user'] as List<dynamic>?;

      if (takenByUserList != null && takenByUserList.isNotEmpty) {
        jsonCopy['taken_by_user'] = takenByUserList.map((item) {
          // Créer une copie de l'item
          final itemMap =
              Map<String, dynamic>.from(item as Map<String, dynamic>);
          final profiles = itemMap['profiles'] as Map<String, dynamic>?;

          if (profiles != null) {
            // Ajouter les données du profil directement dans l'item
            itemMap['user_pseudo'] = profiles['pseudo'];
            itemMap['user_avatar_url'] = profiles['avatar_url'];
          }

          // Retirer la clé 'profiles' car elle n'est pas dans le modèle
          itemMap.remove('profiles');

          return itemMap;
        }).toList();
      }

      return Wish.fromJson(jsonCopy);
    } catch (_) {
      // En cas d'erreur, essayer de parser sans les profils
      return Wish.fromJson(json);
    }
  }
}
