import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';

class SupabaseWishContributionRepository implements WishContributionRepository {
  SupabaseWishContributionRepository(this._client);

  final SupabaseClient _client;
  static const _tableName = 'wish_contributions';

  // No select() after a write: PostgREST would read the row back, amount
  // included, which is refused.

  @override
  Future<void> contribute({
    required int wishId,
    required String userId,
    required double amount,
  }) {
    return executeSafely(
      () async {
        await _client.from(_tableName).insert({
          'wish_id': wishId,
          'user_id': userId,
          'amount': amount,
        });
      },
      errorMessage: 'Failed to contribute to the group gift',
    );
  }

  @override
  Future<void> updateAmount({
    required int wishId,
    required String userId,
    required double amount,
  }) {
    return executeSafely(
      () async {
        await _client
            .from(_tableName)
            .update({'amount': amount})
            .eq('wish_id', wishId)
            .eq('user_id', userId);
      },
      errorMessage: 'Failed to update the contribution',
    );
  }

  @override
  Future<void> withdraw({required int wishId, required String userId}) {
    return executeSafely(
      () async {
        await _client
            .from(_tableName)
            .delete()
            .eq('wish_id', wishId)
            .eq('user_id', userId);
      },
      errorMessage: 'Failed to withdraw the contribution',
    );
  }
}
