import 'dart:async';
import 'dart:typed_data';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/utils/optional.dart';

/// Chemin d'une image de wish dans le bucket : préfixé par l'id de
/// l'utilisateur, comme les avatars (les policies storage le vérifient).
String wishImageStoragePath({
  required String userId,
  required int wishId,
  required String fileName,
}) =>
    '$userId/$wishId/$fileName';

/// Reports an error the repository recovers from.
typedef WishRepositoryErrorReporter = void Function(
  Object error,
  StackTrace stackTrace,
);

class SupabaseWishRepository implements WishRepository {
  SupabaseWishRepository(
    this._client, {
    WishRepositoryErrorReporter reportError = _reportToSentry,
  }) : _reportError = reportError;
  final SupabaseClient _client;
  final WishRepositoryErrorReporter _reportError;

  static void _reportToSentry(Object error, StackTrace stackTrace) {
    unawaited(Sentry.captureException(error, stackTrace: stackTrace));
  }

  static const _wishsTableName = 'wishs';
  static const _wishTakenByUserTableName = 'wish_taken_by_user';
  static const _userCompletedWishsTableName = 'user_completed_wishs';
  static const _receiptRequestsTableName = 'receipt_requests';
  static const _wishContributionsTableName = 'wish_contributions';
  static const _groupGiftProgressFunction = 'get_group_gift_progress';
  static const _wishImagesBucket = 'wish-images';

  /// A wish with its bookings and pledges, and the profiles of who booked or
  /// pledged. The columns of the pledges are listed: their amount is not
  /// readable, `*` would be refused.
  static const _wishWithParticipantsSelect = '''
              *,
              taken_by_user:$_wishTakenByUserTableName(
                *,
                profiles(
                  pseudo,
                  avatar_url
                )
              ),
              contributions:$_wishContributionsTableName(
                id,
                user_id,
                created_at,
                profiles(
                  pseudo,
                  avatar_url
                )
              )
            ''';

  /// The wish of a booking or a pledge of the user, with what the booked
  /// wishes screen needs.
  static const _bookedWishSelect = '''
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
            ''';

  @override
  Future<IList<Wish>> getWishsFromWishlist(int wishlistId) async {
    return executeSafely(
      () async {
        final wishsJson = await _client
            .from(_wishsTableName)
            .select(_wishWithParticipantsSelect)
            .eq('wishlist_id', wishlistId)
            .order('is_favourite', ascending: false)
            .order('created_at');

        return _withGroupGiftProgress(
          wishsJson.map(_parseWishWithProfiles).toIList(),
        );
      },
      errorMessage: 'Failed to get wishs from wishlist',
    );
  }

  @override
  Future<Wish> getWishById(int wishId) async {
    return executeSafely(
      () async {
        final wishJson = await _client
            .from(_wishsTableName)
            .select(_wishWithParticipantsSelect)
            .eq('id', wishId)
            .single();

        return (await _withGroupGiftProgress(
          [_parseWishWithProfiles(wishJson)].lock,
        ))
            .single;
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
        final (bookings, contributions) = await _bothOrFirstError(
          _client
              .from(_wishTakenByUserTableName)
              .select('''
              quantity,
              created_at,
              $_receiptRequestsTableName(*),
              $_bookedWishSelect
            ''')
              .eq('user_id', userId)
              .isFilter('wishs.wishlists.deleted_at', null)
              .order('created_at', ascending: false),
          _client
              .from(_wishContributionsTableName)
              .select('''
              id,
              created_at,
              $_bookedWishSelect
            ''')
              .eq('user_id', userId)
              .isFilter('wishs.wishlists.deleted_at', null)
              .order('created_at', ascending: false),
        );

        // The amount of a pledge is read through the progress only
        final progressByWishId = await _fetchGroupGiftProgress(
          contributions
              .map((item) => (item['wishs'] as Map<String, dynamic>)['id'])
              .cast<int>()
              .toList(),
        );

        DateTime? createdAt(Map<String, dynamic> item) =>
            DateTime.tryParse(item['created_at'] as String? ?? '');

        final entries = [
          for (final item in bookings)
            (
              createdAt: createdAt(item),
              details: _bookedWishDetails(
                item,
                bookedQuantity: item['quantity'] as int,
                receiptRequest: _embeddedReceiptRequest(item),
              ),
            ),
          for (final item in contributions)
            (
              createdAt: createdAt(item),
              details: _contributionDetails(item, progressByWishId),
            ),
        ];
        // Newest first, bookings and pledges mixed
        if (contributions.isNotEmpty) {
          final oldest = DateTime.utc(0);
          entries.sort(
            (a, b) => (b.createdAt ?? oldest).compareTo(a.createdAt ?? oldest),
          );
        }

        return entries.map((entry) => entry.details).toIList();
      },
      errorMessage: 'Failed to get booked wishes by user',
    );
  }

  /// The entry of a pledge, its amount read from [progressByWishId].
  BookedWishWithDetails _contributionDetails(
    Map<String, dynamic> item,
    Map<int, GroupGiftProgress> progressByWishId,
  ) {
    final wishId = (item['wishs'] as Map<String, dynamic>)['id'] as int;
    final progress = progressByWishId[wishId];
    return _bookedWishDetails(
      item,
      // A group gift has a quantity of 1
      bookedQuantity: 1,
      progress: progress,
      contributionAmount: progress?.myAmount ?? 0,
    );
  }

  /// One entry of the booked wishes screen, from a booking or a pledge
  /// embedding [_bookedWishSelect]. [progress] and [contributionAmount] are
  /// set for a pledge only.
  BookedWishWithDetails _bookedWishDetails(
    Map<String, dynamic> item, {
    required int bookedQuantity,
    ReceiptRequest? receiptRequest,
    GroupGiftProgress? progress,
    double? contributionAmount,
  }) {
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

    return BookedWishWithDetails(
      wish: Wish.fromJson(wishData).copyWith(
        groupGiftProgress: Optional.value(progress),
      ),
      bookedQuantity: bookedQuantity,
      wishlistName: wishlistData['name'] as String,
      ownerId: ownerId,
      ownerPseudo: profileData['pseudo'] as String,
      ownerAvatarUrl: profileData['avatar_url'] as String?,
      receivedQuantity: ownerReceipt?['quantity'] as int? ?? 0,
      receivedAt: receivedAt == null ? null : DateTime.parse(receivedAt),
      receiptRequest: receiptRequest,
      contributionAmount: contributionAmount,
    );
  }

  /// The receipt request embedded in a booking row, if any.
  static ReceiptRequest? _embeddedReceiptRequest(Map<String, dynamic> item) {
    // One request per booking: PostgREST embeds it as an object
    // (one-to-one through the booking key), or as a list.
    final request = switch (item[_receiptRequestsTableName]) {
      final Map<String, dynamic> row => row,
      final List<dynamic> rows when rows.isNotEmpty =>
        rows.first as Map<String, dynamic>,
      _ => null,
    };
    return request == null ? null : ReceiptRequest.fromRow(request);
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
            .select(_wishWithParticipantsSelect)
            .single();

        final wish = _parseWishWithProfiles(wishJson);
        if (!wish.isGroupGift) {
          return wish;
        }
        // The wish is saved: a failed progress read must not report the
        // update as failed (createWishWithImage would delete the new wish).
        // The edit does not change the pledges, the known progress stays.
        try {
          return (await _withGroupGiftProgress([wish].lock)).single;
        } catch (e, stackTrace) {
          _reportError(e, stackTrace);
          return wish.copyWith(
            groupGiftProgress: Optional.value(wishToUpdate.groupGiftProgress),
          );
        }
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

  /// Waits for both loads. A failure rethrows its own error (a record wait
  /// would wrap it in a ParallelWaitError), so that executeSafely still tells
  /// a network error or a PostgREST code.
  static Future<(A, B)> _bothOrFirstError<A, B>(
    Future<A> a,
    Future<B> b,
  ) async {
    final results = await Future.wait<Object?>([a, b], eagerError: true);
    return (results[0] as A, results[1] as B);
  }

  /// [wishes] with the progress of their group gifts, read in one call.
  Future<IList<Wish>> _withGroupGiftProgress(IList<Wish> wishes) async {
    final progressByWishId = await _fetchGroupGiftProgress(
      [
        for (final wish in wishes)
          if (wish.isGroupGift) wish.id,
      ],
    );
    if (progressByWishId.isEmpty) {
      return wishes;
    }
    return wishes
        .map(
          (wish) => wish.isGroupGift
              ? wish.copyWith(
                  groupGiftProgress: Optional.value(progressByWishId[wish.id]),
                )
              : wish,
        )
        .toIList();
  }

  /// Progress of the group gifts [wishIds] the user may read, by wish id. No
  /// call without a group gift.
  Future<Map<int, GroupGiftProgress>> _fetchGroupGiftProgress(
    List<int> wishIds,
  ) async {
    if (wishIds.isEmpty) {
      return const {};
    }
    final rows = await _client.rpc<List<dynamic>>(
      _groupGiftProgressFunction,
      params: {'p_wish_ids': wishIds.toSet().toList()},
    );
    return {
      for (final row in rows.cast<Map<String, dynamic>>())
        row['wish_id'] as int: GroupGiftProgress.fromRow(row),
    };
  }

  /// Parse un JSON de wish en incluant les données des profils
  /// dans les listes taken_by_user et contributions
  Wish _parseWishWithProfiles(Map<String, dynamic> json) {
    try {
      // Créer une copie du JSON pour ne pas modifier l'original
      final jsonCopy = Map<String, dynamic>.from(json);

      // Transformer les données taken_by_user et contributions pour inclure
      // pseudo et avatar_url
      for (final key in const ['taken_by_user', 'contributions']) {
        final participants = jsonCopy[key] as List<dynamic>?;
        if (participants == null || participants.isEmpty) {
          continue;
        }
        jsonCopy[key] = participants.map((item) {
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
