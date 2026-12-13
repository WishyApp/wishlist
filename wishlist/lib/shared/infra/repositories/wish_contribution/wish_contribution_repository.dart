/// Pledges of the current user towards group gifts (`wish_contributions`).
///
/// Nothing is read back: the amount column is not readable, the amounts come
/// from `get_group_gift_progress`.
abstract class WishContributionRepository {
  /// Pledges [amount] (in the wish's currency) towards the group gift
  /// [wishId].
  Future<void> contribute({
    required int wishId,
    required String userId,
    required double amount,
  });

  /// Changes the amount of the user's pledge towards [wishId].
  Future<void> updateAmount({
    required int wishId,
    required String userId,
    required double amount,
  });

  /// Withdraws the user's pledge towards [wishId].
  Future<void> withdraw({required int wishId, required String userId});
}
