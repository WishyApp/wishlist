/// Pledges of the current user towards group gifts (`wish_contributions`).
///
/// Nothing is read back: the amount column is not readable, the amounts come
/// from `get_group_gift_progress`.
abstract class WishContributionRepository {
  /// Whether the current user has a pledge towards [wishId], read from the
  /// server (a screen may not be up to date yet).
  Future<bool> hasPledged({required int wishId});

  /// Pledges [amount] in [currency] (the wish's, as the user saw it) towards
  /// the group gift [wishId]. The server refuses another currency than the
  /// wish's.
  Future<void> contribute({
    required int wishId,
    required String userId,
    required double amount,
    required String currency,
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
