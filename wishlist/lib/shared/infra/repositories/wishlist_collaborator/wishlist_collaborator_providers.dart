import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/supabase_wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/supabase_wishlist_invitation_stream_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_invitation_stream_repository.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';
import 'package:wishlist/shared/utils/first_event_timeout.dart';

final wishlistCollaboratorRepositoryProvider =
    Provider<WishlistCollaboratorRepository>((ref) {
  return SupabaseWishlistCollaboratorRepository(
    ref.watch(supabaseClientProvider),
  );
});

final wishlistInvitationStreamRepositoryProvider =
    Provider.autoDispose<WishlistInvitationStreamRepository>((ref) {
  final repository = SupabaseWishlistInvitationStreamRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(wishlistCollaboratorRepositoryProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

/// The current user's invitations to collaborative wishlists, waiting for an
/// answer.
final pendingWishlistInvitationsProvider =
    StreamProvider.autoDispose<IList<WishlistInvitation>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    // Signed out: an empty value replaces the previous user's one.
    return Stream.value(const IListConst([]));
  }
  return ref
      .watch(wishlistInvitationStreamRepositoryProvider)
      .watchPendingInvitations(userId)
      .timeoutFirstEvent();
});
