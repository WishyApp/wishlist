import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/friendship_service.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/friendship/friendship_repository.dart';
import 'package:wishlist/shared/infra/repositories/friendship/friendship_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/user/user_repository.dart';
import 'package:wishlist/shared/infra/repositories/user/user_repository_provider.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/app_user.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/override_utils.dart';

class _MockFriendshipRepository extends Mock implements FriendshipRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

class _MockWishlistService extends Mock implements WishlistService {}

class _MockWishService extends Mock implements WishService {}

/// Signed in as 'user-1'; [set] switches user like an auth event would.
class _UserIdNotifier extends CurrentUserIdNotifier {
  @override
  String? build() => 'user-1';

  // ignore: use_setters_to_change_properties
  void set(String? id) => state = id;
}

void main() {
  test('getFriendDetails goes through when the session changes mid-call',
      () async {
    _MockFriendshipRepository newFriendships() {
      final friendships = _MockFriendshipRepository();
      when(() => friendships.getMutualFriendsIds('friend'))
          .thenAnswer((_) async => const ISet<String>.empty());
      return friendships;
    }

    final users = _MockUserRepository();
    final wishlists = _MockWishlistService();
    final wishs = _MockWishService();
    final friend = Completer<AppUser>();
    when(() => users.getAppUserById('friend')).thenAnswer((_) => friend.future);
    when(() => wishlists.getPublicWishlistsByUser('friend'))
        .thenAnswer((_) async => const IList.empty());
    when(() => wishlists.getNbWishlistsByUser('friend'))
        .thenAnswer((_) async => 2);
    when(() => wishs.getNbWishsByUser('friend')).thenAnswer((_) async => 5);

    final container = ProviderContainer(
      retry: noRetry,
      overrides: lastOverrideWins([
        currentUserIdProvider.overrideWith(_UserIdNotifier.new),
        // Keeps the dependency on the user id of the real provider: the
        // service is rebuilt when it changes (to a new repository, as the
        // Supabase one is: an equal value would not notify)
        friendshipRepositoryProvider.overrideWith((ref) {
          ref.watch(currentUserIdProvider);
          return newFriendships();
        }),
        userRepositoryProvider.overrideWithValue(users),
        wishlistServiceProvider.overrideWithValue(wishlists),
        wishServiceProvider.overrideWithValue(wishs),
      ]),
    );
    addTearDown(container.dispose);

    final service = container.read(friendshipServiceProvider);
    final details = service.getFriendDetails('friend');
    await Future<void>.delayed(Duration.zero);

    // The session changes while the first request is pending: the provider
    // holding the service is rebuilt. From riverpod 3.2 the Ref of the
    // running call is then stale and throws when used (3.1 still lets it
    // through).
    (container.read(currentUserIdProvider.notifier) as _UserIdNotifier)
        .set('user-2');
    expect(container.read(friendshipServiceProvider), isNot(same(service)));
    friend.complete(fakeFriendAppUser1);

    final result = await details;

    expect(result.appUser, fakeFriendAppUser1);
    expect(result.nbWishlists, 2);
    expect(result.nbWishs, 5);
    expect(result.mutualFriends, isEmpty);
  });
}
