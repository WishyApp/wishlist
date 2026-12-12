// Fakes of freezed models: freezed 3 defines == in the mixin, which the
// lint sees on the abstract class.
// ignore_for_file: avoid_implementing_value_types

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/friendship_mutations_provider.dart';
import 'package:wishlist/shared/infra/friendship_service.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/infra/wishlist_mutations_provider.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/override_utils.dart';

class MockWishService extends Mock implements WishService {}

class MockWishlistService extends Mock implements WishlistService {}

class MockFriendshipService extends Mock implements FriendshipService {}

class MockUserService extends Mock implements UserService {}

class FakeWish extends Fake implements Wish {}

class FakeWishlist extends Fake implements Wishlist {}

class FakeWishlistCreateRequest extends Fake implements WishlistCreateRequest {}

void main() {
  final error = Exception('network down');

  setUpAll(() {
    registerFallbackValue(FakeWish());
    registerFallbackValue(FakeWishlist());
    registerFallbackValue(FakeWishlistCreateRequest());
  });

  test('WishMutations rethrows the service error', () async {
    final service = MockWishService();
    when(() => service.updateWish(any())).thenThrow(error);
    final container = ProviderContainer(
      retry: noRetry,
      overrides:
          lastOverrideWins([wishServiceProvider.overrideWithValue(service)]),
    );
    addTearDown(container.dispose);
    container.listen(wishMutationsProvider, (_, __) {});

    await expectLater(
      container.read(wishMutationsProvider.notifier).update(FakeWish()),
      throwsA(error),
    );
    expect(container.read(wishMutationsProvider).isError, isTrue);
  });

  test('moving a wish sends the user id read before the first await', () async {
    final service = MockWishService();
    final users = MockUserService();
    when(users.getCurrentUserId).thenReturn('user-1');
    when(() => service.getWishById(any())).thenAnswer((_) async => fakeWish1);
    when(() => service.updateWish(any(), updatedBy: any(named: 'updatedBy')))
        .thenAnswer((_) async => fakeWish1);
    final container = ProviderContainer(
      retry: noRetry,
      overrides: lastOverrideWins([
        wishServiceProvider.overrideWithValue(service),
        userServiceProvider.overrideWithValue(users),
      ]),
    );
    addTearDown(container.dispose);
    container.listen(wishMutationsProvider, (_, __) {});

    await container
        .read(wishMutationsProvider.notifier)
        .moveToWishlist(wishId: fakeWish1.id, targetWishlistId: 99);

    final moved = verify(
      () => service.updateWish(captureAny(), updatedBy: 'user-1'),
    ).captured.single as Wish;
    expect(moved.wishlistId, 99);
  });

  group('WishlistMutations rethrows the service error', () {
    late MockWishlistService service;
    late ProviderContainer container;

    setUp(() {
      service = MockWishlistService();
      when(() => service.createWishlist(any())).thenThrow(error);
      when(() => service.updateWishlist(any())).thenThrow(error);
      when(() => service.deleteWishlist(any())).thenThrow(error);
      container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins(
          [wishlistServiceProvider.overrideWithValue(service)],
        ),
      );
      addTearDown(container.dispose);
      container.listen(wishlistMutationsProvider, (_, __) {});
    });

    final calls = <String, Future<void> Function(WishlistMutations)>{
      'create': (m) => m.create(FakeWishlistCreateRequest()),
      'update': (m) => m.update(FakeWishlist()),
      'delete': (m) => m.delete(1),
    };

    for (final MapEntry(key: name, value: call) in calls.entries) {
      test(name, () async {
        await expectLater(
          call(container.read(wishlistMutationsProvider.notifier)),
          throwsA(error),
        );
        expect(container.read(wishlistMutationsProvider).isError, isTrue);
      });
    }
  });

  group('FriendshipMutations rethrows the service error', () {
    late MockFriendshipService service;
    late ProviderContainer container;

    setUp(() {
      service = MockFriendshipService();
      when(() => service.askFriendshipTo(any())).thenThrow(error);
      when(() => service.cancelFriendshipRequest(any())).thenThrow(error);
      when(() => service.acceptFriendshipWith(any())).thenThrow(error);
      when(() => service.declineFriendshipWith(any())).thenThrow(error);
      when(() => service.removeFriendshipWith(any())).thenThrow(error);
      container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins(
          [friendshipServiceProvider.overrideWithValue(service)],
        ),
      );
      addTearDown(container.dispose);
      container.listen(friendshipMutationsProvider, (_, __) {});
    });

    final calls = <String, Future<void> Function(FriendshipMutations)>{
      'askFriendship': (m) => m.askFriendship('u'),
      'cancelFriendshipRequest': (m) => m.cancelFriendshipRequest('u'),
      'acceptFriendship': (m) => m.acceptFriendship('u'),
      'declineFriendship': (m) => m.declineFriendship('u'),
      'removeFriendship': (m) => m.removeFriendship('u'),
    };

    for (final MapEntry(key: name, value: call) in calls.entries) {
      test(name, () async {
        await expectLater(
          call(container.read(friendshipMutationsProvider.notifier)),
          throwsA(error),
        );
        expect(container.read(friendshipMutationsProvider).isError, isTrue);
      });
    }
  });
}
