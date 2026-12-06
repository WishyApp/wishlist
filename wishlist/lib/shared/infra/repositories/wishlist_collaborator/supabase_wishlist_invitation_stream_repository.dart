import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/keyed_realtime_streams.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_invitation_stream_repository.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';

class SupabaseWishlistInvitationStreamRepository
    implements WishlistInvitationStreamRepository {
  SupabaseWishlistInvitationStreamRepository(this._client, this._repository);

  final SupabaseClient _client;
  final WishlistCollaboratorRepository _repository;

  late final _streams = KeyedRealtimeStreams(
    logTag: 'wishlist invitations',
    isSocketConnected: () => _client.realtime.isConnected,
  );

  @override
  Stream<IList<WishlistInvitation>> watchPendingInvitations(String userId) {
    return _streams.watch<IList<WishlistInvitation>>(
      'invitations_$userId',
      load: () => _repository.getPendingInvitations(userId),
      channelBuilder: (reload) =>
          _client.channel('wishlist_invitations_$userId').onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'wishlist_collaborators',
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
