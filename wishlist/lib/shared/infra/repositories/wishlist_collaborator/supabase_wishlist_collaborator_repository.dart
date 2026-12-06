import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';

class SupabaseWishlistCollaboratorRepository
    implements WishlistCollaboratorRepository {
  SupabaseWishlistCollaboratorRepository(this._client);

  final SupabaseClient _client;
  static const _tableName = 'wishlist_collaborators';

  @override
  Future<void> inviteCollaborators({
    required int wishlistId,
    required List<String> userIds,
  }) {
    return executeSafely(
      () => _client.rpc<void>(
        'invite_collaborators',
        params: {'p_wishlist_id': wishlistId, 'p_user_ids': userIds},
      ),
      errorMessage: 'Failed to invite collaborators',
    );
  }

  @override
  Future<void> respondToInvitation({
    required int wishlistId,
    required bool accept,
  }) {
    return executeSafely(
      () => _client.rpc<void>(
        'respond_to_invitation',
        params: {'p_wishlist_id': wishlistId, 'p_accept': accept},
      ),
      errorMessage: 'Failed to respond to the invitation',
    );
  }

  @override
  Future<void> removeCollaborator({
    required int wishlistId,
    required String userId,
  }) {
    return executeSafely(
      () => _client.rpc<void>(
        'remove_collaborator',
        params: {'p_wishlist_id': wishlistId, 'p_user_id': userId},
      ),
      errorMessage: 'Failed to remove the collaborator',
    );
  }

  @override
  Future<void> leaveWishlist(int wishlistId) {
    return executeSafely(
      () => _client.rpc<void>(
        'leave_wishlist',
        params: {'p_wishlist_id': wishlistId},
      ),
      errorMessage: 'Failed to leave the wishlist',
    );
  }

  @override
  Future<IList<WishlistInvitation>> getPendingInvitations(String userId) {
    return executeSafely(
      () async {
        final rows = await _client
            .from(_tableName)
            .select(WishlistInvitation.selectColumns)
            .eq('user_id', userId)
            .eq('status', 'pending')
            .isFilter('wishlist.deleted_at', null)
            .order('created_at', ascending: false);

        return rows.map(WishlistInvitation.fromRow).toIList();
      },
      errorMessage: 'Failed to get the invitations',
    );
  }
}
