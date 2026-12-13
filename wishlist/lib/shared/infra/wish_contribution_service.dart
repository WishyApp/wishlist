import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

/// Pledges of the current user towards group gifts. The server checks the
/// target, the mode and the receipt under a lock: its errors carry a user
/// message key.
class WishContributionService {
  WishContributionService(this._repository, this.ref);

  final WishContributionRepository _repository;
  final Ref ref;

  String get _currentUserId => ref.read(userServiceProvider).getCurrentUserId();

  /// Pledges [amount] in the currency of [wish], or changes the amount of
  /// the user's pledge if they already pledged towards it.
  ///
  /// Whether they did is read from the server, not from [wish]: a pledge
  /// withdrawn or made on another device would otherwise update no row (and
  /// say it worked) or hit the unique constraint.
  Future<void> contribute(Wish wish, {required double amount}) async {
    final hasPledged = await _repository.hasPledged(wishId: wish.id);
    return hasPledged
        ? _repository.updateAmount(
            wishId: wish.id,
            userId: _currentUserId,
            amount: amount,
          )
        : _repository.contribute(
            wishId: wish.id,
            userId: _currentUserId,
            amount: amount,
            currency: wish.currency,
          );
  }

  /// Withdraws the user's pledge towards [wish].
  Future<void> withdraw(Wish wish) =>
      _repository.withdraw(wishId: wish.id, userId: _currentUserId);
}

final wishContributionServiceProvider = Provider(
  (ref) => WishContributionService(
    ref.watch(wishContributionRepositoryProvider),
    ref,
  ),
);
