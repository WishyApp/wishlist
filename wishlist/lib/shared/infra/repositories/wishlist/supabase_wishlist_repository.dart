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
  static const _collaboratorsTableName = 'wishlist_collaborators';
  static const _memberOrdersTableName = 'wishlist_member_orders';
  static const _memberOrderKey = 'member_order';
  static const _columns = Wishlist.selectColumns;

  /// Place of a collaborative wishlist without the order of the user (the
  /// wishlists of another user): after their own ones.
  static const _unknownOrder = 1 << 15;

  /// The wishlists [userId] is an accepted collaborator of. [publicOnly]
  /// keeps the public ones, for the wishlists of another user: they come
  /// after their own ones. Otherwise they are the current user's, with their
  /// place in the user's list (`wishlist_member_orders`). The order is not
  /// asked for another user: the policy returns the row of the reader, whose
  /// place in their own list means nothing in the other's.
  Future<List<Wishlist>> _getCollaborativeWishlistsOf(
    String userId, {
    bool publicOnly = false,
  }) async {
    final memberOrder =
        publicOnly ? '' : ', $_memberOrderKey:$_memberOrdersTableName(order)';
    var query = _client
        .from(_collaboratorsTableName)
        .select('wishlist:$_wishlistsTableName!inner($_columns$memberOrder)')
        .eq('user_id', userId)
        .eq('status', 'accepted')
        .isFilter('wishlist.deleted_at', null);
    if (publicOnly) {
      query = query.eq('wishlist.visibility', 'public');
    }
    final rows = await query;
    return [
      for (final row in rows) _collaborativeWishlistFrom(row['wishlist']),
    ];
  }

  static Wishlist _collaborativeWishlistFrom(Object? json) {
    final wishlist = {...json! as Map<String, dynamic>};
    final orders = wishlist.remove(_memberOrderKey) as List<dynamic>? ?? [];
    final order = orders.isEmpty
        ? _unknownOrder
        : (orders.first as Map<String, dynamic>)['order'] as int;
    return Wishlist.fromJson({...wishlist, 'viewer_order': order});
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

  /// Owned and collaborative wishlists in one list, in the user's order (the
  /// oldest first for the same place).
  static IList<Wishlist> _merge(
    Iterable<Wishlist> owned,
    Iterable<Wishlist> collaborative,
  ) {
    final all = [...owned, ...collaborative]..sort((a, b) {
        final byOrder = a.displayOrder.compareTo(b.displayOrder);
        return byOrder != 0 ? byOrder : a.createdAt.compareTo(b.createdAt);
      });
    return all.toIList();
  }

  @override
  Future<Wishlist> createWishlist(
    WishlistCreateRequest wishlistCreateRequest,
  ) async {
    return executeSafely(
      () async {
        final wishlistJson = await _client
            .from(_wishlistsTableName)
            .insert(wishlistCreateRequest.toJson())
            .select(_columns)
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
        final (owned, collaborative) = await _bothOrFirstError(
          _client
              .from(_wishlistsTableName)
              .select(_columns)
              .eq('id_owner', userId)
              .isFilter('deleted_at', null),
          _getCollaborativeWishlistsOf(userId),
        );

        return _merge(owned.map(Wishlist.fromJson), collaborative);
      },
      errorMessage: 'Failed to get wishlists',
    );
  }

  @override
  Future<IList<Wishlist>> getPublicWishlistsByUser(String userId) async {
    return executeSafely(
      () async {
        final (owned, collaborative) = await _bothOrFirstError(
          _client
              .from(_wishlistsTableName)
              .select(_columns)
              .eq('id_owner', userId)
              .eq('visibility', 'public')
              .isFilter('deleted_at', null),
          _getCollaborativeWishlistsOf(userId, publicOnly: true),
        );

        return _merge(owned.map(Wishlist.fromJson), collaborative);
      },
      errorMessage: 'Failed to get public wishlists',
    );
  }

  @override
  Future<int> getNbWishlistsByUser(String userId) async {
    return executeSafely(
      () async {
        final (owned, collaborative) = await _bothOrFirstError(
          _client
              .from(_wishlistsTableName)
              .select('id')
              .eq('id_owner', userId)
              .isFilter('deleted_at', null)
              .count(),
          _client
              .from(_collaboratorsTableName)
              .select('id, wishlist:$_wishlistsTableName!inner(id)')
              .eq('user_id', userId)
              .eq('status', 'accepted')
              .isFilter('wishlist.deleted_at', null)
              .count(),
        );

        return owned.count + collaborative.count;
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
            .select(_columns)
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
            .select(_columns)
            .single();

        return Wishlist.fromJson(wishlistJson);
      },
      errorMessage: 'Failed to update wishlist',
    );
  }

  @override
  Future<Wishlist> updateWishlistDetails(Wishlist wishlist) async {
    return executeSafely(
      () async {
        final json = wishlist.toJson();
        final wishlistJson = await _client
            .from(_wishlistsTableName)
            .update({
              for (final key in const [
                'name',
                'color',
                'icon_url',
                'updated_by',
                'updated_at',
              ])
                key: json[key],
            })
            .eq('id', wishlist.id)
            .select(_columns)
            .single();

        return Wishlist.fromJson(wishlistJson);
      },
      errorMessage: 'Failed to update wishlist',
    );
  }

  @override
  Future<void> reorderWishlists(List<int> wishlistIds) async {
    return executeSafely(
      () async {
        await _client.rpc<void>(
          'reorder_my_wishlists',
          params: {'p_wishlist_ids': wishlistIds},
        );
      },
      errorMessage: 'Failed to reorder wishlists',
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
