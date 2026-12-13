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

  /// Pledges [amount], or changes the amount of the user's pledge if they
  /// already pledged towards [wish].
  Future<void> contribute(Wish wish, {required double amount}) {
    final hasPledged = wish.groupGiftProgress?.myAmount != null ||
        wish.contributions.any((c) => c.userId == _currentUserId);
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
