import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/user_completed_wish/user_completed_wish_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/received_wishes_summary/received_wishes_summary.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

class SupabaseUserCompletedWishRepository
    implements UserCompletedWishRepository {
  SupabaseUserCompletedWishRepository(this._client);

  final SupabaseClient _client;
  static const _tableName = 'user_completed_wishs';
  static const _wishTakenByUserTableName = 'wish_taken_by_user';

  /// completed_at is a date column: a day, without time or time zone.
  static final _dateFormat = DateFormat('yyyy-MM-dd');

  @override
  Future<void> markAsCompleted({
    required String userId,
    required int wishId,
    required int fromWishlistId,
    required int quantity,
    required DateTime completedAt,
  }) async {
    return executeSafely(
      // One row per member of the wishlist (the user alone for a wishlist
      // without collaborators): created, or its quantity increased and its
      // day moved to the later one.
      () => _client.rpc<void>(
        'complete_wish',
        params: {
          'p_wish_id': wishId,
          'p_quantity': quantity,
          'p_completed_at': _dateFormat.format(completedAt),
        },
      ),
      errorMessage: 'Failed to mark wish as completed',
    );
  }

  @override
  Future<void> updateCompletedWishQuantity({
    required String userId,
    required int wishId,
    required int newQuantity,
  }) async {
    return executeSafely(
      // Every member's row: there is one gift. The function throws when the
      // user has no row any more (uncompleted on another device).
      () => _client.rpc<void>(
        'update_completed_wish',
        params: {'p_wish_id': wishId, 'p_quantity': newQuantity},
      ),
      errorMessage: 'Failed to update completed wish quantity',
    );
  }

  @override
  Future<void> updateCompletionDate({
    required String userId,
    required int wishId,
    required DateTime completedAt,
  }) async {
    return executeSafely(
      () => _client.rpc<void>(
        'update_completed_wish',
        params: {
          'p_wish_id': wishId,
          'p_completed_at': _dateFormat.format(completedAt),
        },
      ),
      errorMessage: 'Failed to update completion date',
    );
  }

  @override
  Future<void> unmarkAsCompleted({
    required String userId,
    required int wishId,
  }) async {
    return executeSafely(
      // Every member's row: the wish is in its wishlist again for all
      () => _client.rpc<void>(
        'uncomplete_wish',
        params: {'p_wish_id': wishId},
      ),
      errorMessage: 'Failed to unmark wish as completed',
    );
  }

  @override
  Future<void> restoreCompletedWish({
    required int wishId,
    required int targetWishlistId,
  }) async {
    return executeSafely(
      () async {
        await _client.rpc(
          'restore_completed_wish',
          params: {
            'p_wish_id': wishId,
            'p_target_wishlist_id': targetWishlistId,
          },
        );
      },
      errorMessage: 'Failed to restore completed wish',
    );
  }

  @override
  Future<IList<CompletedWishWithDetails>> getCompletedWishesByUser(
    String userId,
  ) async {
    return executeSafely(
      () async {
        final response = await _client
            .from(_tableName)
            .select('''
               completed_at,
               quantity,
               completed_by,
               wishs!inner(
                 *,
                 wishlist:wishlists!inner(
                   name,
                   deleted_at,
                   id_owner,
                   profiles!inner(
                     pseudo,
                     avatar_url
                   ),
                   collaborators:wishlist_collaborators(status),
                   has_accepted_collaborators
                 ),
                 taken_by_user:$_wishTakenByUserTableName(*)
               )
            ''')
            .eq('user_id', userId)
            // Several wishes received the same day: the last one first
            // completed first (completing more of a wish later does not
            // change created_at)
            .order('completed_at', ascending: false)
            .order('created_at', ascending: false);

        return response.map((item) {
          final wishData = item['wishs'] as Map<String, dynamic>;
          final wishlistData = wishData['wishlist'] as Map<String, dynamic>;
          final profileData = wishlistData['profiles'] as Map<String, dynamic>;

          return CompletedWishWithDetails(
            wish: Wish.fromJson(wishData),
            fromWishlistId: wishData['wishlist_id'] as int,
            fromWishlistName: wishlistData['deleted_at'] == null
                ? wishlistData['name'] as String
                : CompletedWishWithDetails.deletedWishlistName,
            ownerId: wishlistData['id_owner'] as String,
            ownerPseudo: profileData['pseudo'] as String,
            ownerAvatarUrl: profileData['avatar_url'] as String?,
            // A day ('2026-10-29'): parsed as local midnight
            completedAt: DateTime.parse(item['completed_at'] as String),
            quantity: (item['quantity'] as num).toInt(),
            completedBy: item['completed_by'] as String?,
            // Computed by the database: a former member no longer reads
            // the collaborators of the wishlist, but still sees that their
            // received wish comes from a collaborative one
            isFromCollaborativeWishlist:
                wishlistData['has_accepted_collaborators'] as bool? ?? false,
            // The owner's own wishlist: its collaborators, pending ones
            // included, are readable
            isFromWishlistWithCollaborators:
                (wishlistData['collaborators'] as List<dynamic>? ?? const [])
                    .isNotEmpty,
          );
        }).toIList();
      },
      errorMessage: 'Failed to get completed wishes by user',
    );
  }

  @override
  Future<ReceivedWishesSummary> getReceivedWishesSummary(String userId) async {
    return executeSafely(
      () async {
        // The same inner joins as [getCompletedWishesByUser], on their ids
        // only: the rows that are counted are the ones the list shows. The
        // count is exact (not capped by the API max rows) and only the latest
        // row is downloaded, for its date.
        final response = await _client
            .from(_tableName)
            .select('''
               completed_at,
               wishs!inner(
                 id,
                 wishlist:wishlists!inner(
                   id,
                   profiles!inner(id)
                 )
               )
            ''')
            .eq('user_id', userId)
            .order('completed_at', ascending: false)
            .limit(1)
            .count(CountOption.exact);

        return ReceivedWishesSummary(
          count: response.count,
          // A day ('2026-10-29'): parsed as local midnight
          latestCompletedAt: response.data.isEmpty
              ? null
              : DateTime.parse(response.data.first['completed_at'] as String),
        );
      },
      errorMessage: 'Failed to get received wishes summary',
    );
  }
}
