import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:riverpod_community_mutation/riverpod_community_mutation.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

part 'wishlist_mutations_provider.g.dart';

@riverpod
class WishlistMutations extends _$WishlistMutations with Mutation<void> {
  @override
  AsyncUpdate<void> build() {
    return const AsyncUpdate.idle();
  }

  /// Creates the wishlist, then invites [inviteUserIds] (accepted friends) to
  /// it. An invitation that fails leaves the wishlist created: the error is
  /// reported, and the owner can invite again from its settings.
  Future<void> create(
    WishlistCreateRequest request, {
    List<String> inviteUserIds = const [],
  }) async {
    await mutateAsync(
      () async {
        final service = ref.read(wishlistServiceProvider);
        final wishlist = await service.createWishlist(request);
        if (inviteUserIds.isNotEmpty) {
          await ref
              .read(wishlistCollaboratorRepositoryProvider)
              .inviteCollaborators(
                wishlistId: wishlist.id,
                userIds: inviteUserIds,
              );
        }
      },
    );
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
