import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

class SupabaseWishlistRepository implements WishlistRepository {
  SupabaseWishlistRepository(this._client);
  final SupabaseClient _client;
  static const _wishlistsTableName = 'wishlists';

  @override
  Future<Wishlist> createWishlist(
    WishlistCreateRequest wishlistCreateRequest,
  ) async {
    return executeSafely(
      () async {
        final wishlistJson = await _client
            .from(_wishlistsTableName)
            .insert(wishlistCreateRequest.toJson())
            .select()
            .single();

        return Wishlist.fromJson(wishlistJson);
      },
      errorMessage: 'Failed to create wishlist',
    );
  }

  @override
  Future<IList<Wishlist>> getWishlistsByUser(String userId) async {
    return executeSafely(
      () async {
        final response = await _client
            .from(_wishlistsTableName)
            .select()
            .eq('id_owner', userId)
            .isFilter('deleted_at', null)
            .order('order', ascending: true);

        return response.map(Wishlist.fromJson).toIList();
      },
      errorMessage: 'Failed to get wishlists',
    );
  }

  @override
  Future<IList<Wishlist>> getPublicWishlistsByUser(String userId) async {
    return executeSafely(
      () async {
        final response = await _client
            .from(_wishlistsTableName)
            .select()
            .eq('id_owner', userId)
            .eq('visibility', 'public')
            .isFilter('deleted_at', null)
            .order('order', ascending: true);

        return response.map(Wishlist.fromJson).toIList();
      },
      errorMessage: 'Failed to get public wishlists',
    );
  }

  @override
  Future<int> getNbWishlistsByUser(String userId) async {
    return executeSafely(
      () async {
        final response = await _client
            .from(_wishlistsTableName)
            .select('id')
            .eq('id_owner', userId)
            .isFilter('deleted_at', null)
            .count();

        return response.count;
      },
      errorMessage: 'Failed to get number of wishlists',
    );
  }

  @override
  Future<Wishlist?> findWishlistById(int wishlistId) async {
    return executeSafely(
      () async {
        final response = await _client
            .from(_wishlistsTableName)
            .select()
            .eq('id', wishlistId)
            .isFilter('deleted_at', null)
            .maybeSingle();

        return response == null ? null : Wishlist.fromJson(response);
      },
      errorMessage: 'Failed to get wishlist',
    );
  }

  @override
  Future<Wishlist> updateWishlist(Wishlist wishlist) async {
    return executeSafely(
      () async {
        final wishlistJson = await _client
            .from(_wishlistsTableName)
            .update(wishlist.toJson())
            .eq('id', wishlist.id)
            .select()
            .single();

        return Wishlist.fromJson(wishlistJson);
      },
      errorMessage: 'Failed to update wishlist',
    );
  }

  @override
  Future<List<String>> deleteWishlist(int wishlistId) async {
    return executeSafely(
      () async {
        // dynamic: a database that still has the old `void` function answers
        // with no body (null). Then there is no image to delete.
        final paths = await _client.rpc<dynamic>(
          'delete_or_archive_wishlist',
          params: {'p_wishlist_id': wishlistId},
        );
        return paths is List ? paths.whereType<String>().toList() : <String>[];
      },
      errorMessage: 'Failed to delete wishlist',
    );
  }

  @override
  Future<Map<int, DateTime>> getLastActivityByWishlist() {
    return executeSafely(
      () async {
        final rows = await _client.rpc<List<dynamic>>(
          'get_my_wishlists_last_activity',
        );
        return {
          for (final row in rows.cast<Map<String, dynamic>>())
            row['wishlist_id'] as int:
                DateTime.parse(row['last_activity_at'] as String),
        };
      },
      errorMessage: 'Failed to get the last activity of the wishlists',
    );
  }
}
