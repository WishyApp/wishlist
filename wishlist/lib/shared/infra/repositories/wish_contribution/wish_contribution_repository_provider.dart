import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/supabase_wish_contribution_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';

final wishContributionRepositoryProvider =
    Provider<WishContributionRepository>((ref) {
  return SupabaseWishContributionRepository(ref.watch(supabaseClientProvider));
});
