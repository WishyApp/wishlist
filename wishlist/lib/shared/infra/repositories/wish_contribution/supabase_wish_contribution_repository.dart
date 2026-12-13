import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';

class SupabaseWishContributionRepository implements WishContributionRepository {
  SupabaseWishContributionRepository(this._client);

  final SupabaseClient _client;
  static const _tableName = 'wish_contributions';
  static const _progressFunction = 'get_group_gift_progress';

  // No select() after a write: PostgREST would read the row back, amount
  // included, which is refused.

  @override
  Future<bool> hasPledged({required int wishId}) {
    return executeSafely(
      () async {
        final rows = await _client.rpc<List<dynamic>>(
          _progressFunction,
          params: {
            'p_wish_ids': [wishId],
          },
        );
        return rows
            .cast<Map<String, dynamic>>()
            .any((row) => row['wish_id'] == wishId && row['my_amount'] != null);
      },
      errorMessage: 'Failed to read the contribution',
    );
  }

  @override
  Future<void> contribute({
    required int wishId,
    required String userId,
    required double amount,
    required String currency,
  }) {
    return executeSafely(
      () async {
        await _client.from(_tableName).insert({
          'wish_id': wishId,
          'user_id': userId,
          'amount': amount,
          'currency': currency,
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
