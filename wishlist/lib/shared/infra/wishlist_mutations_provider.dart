import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:riverpod_community_mutation/riverpod_community_mutation.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';

part 'wishlist_mutations_provider.g.dart';

@riverpod
class WishlistMutations extends _$WishlistMutations with Mutation<void> {
  @override
  AsyncUpdate<void> build() {
    return const AsyncUpdate.idle();
  }

  /// Creates the wishlist, then invites [inviteUserIds] (accepted friends) to
  /// it. Returns the id of the wishlist, to open it, and `invited: false`
  /// when the wishlist was created but the invitation failed: it is not an
  /// error of the creation, which must not be retried (a second wishlist
  /// would be created). The owner invites again from its settings.
  Future<({int? wishlistId, bool invited})> create(
    WishlistCreateRequest request, {
    List<String> inviteUserIds = const [],
  }) async {
    Wishlist? created;
    await mutateAsync(
      () async {
        created = await ref.read(wishlistServiceProvider).createWishlist(
              request,
            );
      },
    );
    final wishlist = created;
    if (inviteUserIds.isEmpty || wishlist == null) {
      return (wishlistId: wishlist?.id, invited: true);
    }
    try {
      await ref
          .read(wishlistCollaboratorRepositoryProvider)
          .inviteCollaborators(
            wishlistId: wishlist.id,
            userIds: inviteUserIds,
          );
      return (wishlistId: wishlist.id, invited: true);
    } catch (e, stackTrace) {
      // Only "not sent" is shown: a real failure (RLS, RPC) must not go
      // unnoticed behind it
      debugPrint('[Wishy] invitation after creating a wishlist failed: $e');
      reportIfUnexpected(e, stackTrace);
      return (wishlistId: wishlist.id, invited: false);
    }
  }

  Future<void> update(Wishlist wishlist) async {
    await mutateAsync(
      () async {
        final service = ref.read(wishlistServiceProvider);
        await service.updateWishlist(wishlist);
      },
    );
  }

  Future<void> delete(int wishlistId) async {
    await mutateAsync(
      () async {
        final service = ref.read(wishlistServiceProvider);
        await service.deleteWishlist(wishlistId);
      },
    );
  }
}
