import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/keyed_realtime_streams.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_stream_repository.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

class SupabaseWishlistStreamRepository implements WishlistStreamRepository {
  SupabaseWishlistStreamRepository(
    this._client,
    this._wishlistRepository,
  );

  final SupabaseClient _client;
  final WishlistRepository _wishlistRepository;
  static const _wishlistsTableName = 'wishlists';
  static const _collaboratorsTableName = 'wishlist_collaborators';

  late final _streams = KeyedRealtimeStreams(
    logTag: 'wishlists',
    isSocketConnected: () => _client.realtime.isConnected,
  );

  @override
  Stream<IList<Wishlist>> watchWishlistsByUser(String userId) {
    final key = _userKey(userId);

    Future<IList<Wishlist>> fetch() =>
        _wishlistRepository.getWishlistsByUser(userId);

    return _streams.watch<IList<Wishlist>>(
      key,
      load: fetch,
      channelBuilder: (reload) => _client
          .channel('wishlists_user_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _wishlistsTableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id_owner',
              value: userId,
            ),
            callback: (payload) => reload(),
          )
          // Collaborative wishlists joined or left. A change made by its
          // owner to a collaborative wishlist shows at the next load (the
          // wishlist screen follows it live). Their order is in
          // wishlist_member_orders, outside realtime: a reorder of
          // collaborative wishlists only sends no event, so the order is
          // reloaded once saved (reloadWishlistsByUser).
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _collaboratorsTableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) => reload(),
          ),
    );
  }

  @override
  Future<IList<Wishlist>?> reloadWishlistsByUser(String userId) =>
      _streams.reload<IList<Wishlist>>(_userKey(userId));

  static String _userKey(String userId) => 'user_$userId';

  @override
  Stream<Wishlist?> watchWishlistById(int wishlistId) {
    final key = 'wishlist_$wishlistId';

    Future<Wishlist?> fetch() =>
        _wishlistRepository.findWishlistById(wishlistId);

    return _streams.watch<Wishlist?>(
      key,
      load: fetch,
      channelBuilder: (reload) => _client
          .channel('wishlist_$wishlistId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _wishlistsTableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: wishlistId,
            ),
            callback: (payload) => reload(
              () async {
                // L'archivage d'une wishlist arrive en UPDATE avec
                // deleted_at renseigné
                if (payload.eventType == PostgresChangeEvent.delete ||
                    payload.newRecord['deleted_at'] != null) {
                  return null;
                }
                return fetch();
              },
            ),
          )
          // Members invited, joined, left or removed
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _collaboratorsTableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'wishlist_id',
              value: wishlistId,
            ),
            callback: (payload) => reload(),
          ),
    );
  }

  @override
  Stream<IList<Wishlist>> watchPublicWishlistsByUser(String userId) {
    final key = 'user_public_$userId';

    Future<IList<Wishlist>> fetch() =>
        _wishlistRepository.getPublicWishlistsByUser(userId);

    // Note: Supabase Realtime ne supporte qu'un seul filtre
    // PostgresChangeFilter : on filtre par id_owner, et is_public est appliqué
    // par la requête à chaque rechargement.
    return _streams.watch<IList<Wishlist>>(
      key,
      load: fetch,
      channelBuilder: (reload) => _client
          .channel('wishlists_public_user_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _wishlistsTableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id_owner',
              value: userId,
            ),
            callback: (payload) => reload(),
          )
          // Collaborative wishlists the user joins or leaves
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: _collaboratorsTableName,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) => reload(),
          ),
    );
  }

  @override
  Future<void> dispose() => _streams.dispose();
}
