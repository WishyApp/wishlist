import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_stream_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_stream_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/mock_supabase.dart';
import '../../fixtures/override_utils.dart';

class MockWishRepository extends Mock implements WishRepository {}

class MockWishlistRepository extends Mock implements WishlistRepository {}

class MockWishlistStreamRepository extends Mock
    implements WishlistStreamRepository {}

void main() {
  group('WishlistService.deleteWishlist', () {
    late MockWishRepository wishRepository;
    late MockWishlistRepository wishlistRepository;
    late WishlistService service;

    const user = '11111111-2222-4333-8444-555555555555';

    setUp(() {
      wishRepository = MockWishRepository();
      wishlistRepository = MockWishlistRepository();
      when(
        () => wishRepository.deleteWishImages(any()),
      ).thenAnswer((_) async {});

      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          wishRepositoryProvider.overrideWithValue(wishRepository),
          wishlistRepositoryProvider.overrideWithValue(wishlistRepository),
        ]),
      );
      addTearDown(container.dispose);
      service = container.read(wishlistServiceProvider);
    });

    test('deletes the images and thumbnails in one call', () async {
      when(() => wishlistRepository.deleteWishlist(4)).thenAnswer(
        (_) async => ['$user/7/a.webp', '$user/8/b.webp'],
      );

      await service.deleteWishlist(4);

      verify(
        () => wishRepository.deleteWishImages([
          '$user/7/a.webp',
          '$user/7/a_thumb.webp',
          '$user/8/b.webp',
          '$user/8/b_thumb.webp',
        ]),
      ).called(1);
      verifyNoMoreInteractions(wishRepository);
    });

    test('skips the legacy paths, the policy would refuse them', () async {
      when(() => wishlistRepository.deleteWishlist(4)).thenAnswer(
        (_) async => ['9/legacy.webp', '$user/7/a.webp'],
      );

      await service.deleteWishlist(4);

      verify(
        () => wishRepository.deleteWishImages([
          '$user/7/a.webp',
          '$user/7/a_thumb.webp',
        ]),
      ).called(1);
    });

    test('does not call Storage when no path comes back', () async {
      when(
        () => wishlistRepository.deleteWishlist(4),
      ).thenAnswer((_) async => <String>[]);

      await service.deleteWishlist(4);

      verifyZeroInteractions(wishRepository);
    });

    test('does not call Storage when only legacy paths come back', () async {
      when(
        () => wishlistRepository.deleteWishlist(4),
      ).thenAnswer((_) async => ['9/legacy.webp']);

      await service.deleteWishlist(4);

      verifyZeroInteractions(wishRepository);
    });

    test('does not fail when Storage fails', () async {
      when(
        () => wishlistRepository.deleteWishlist(4),
      ).thenAnswer((_) async => ['$user/7/a.webp']);
      when(
        () => wishRepository.deleteWishImages(any()),
      ).thenThrow(Exception('storage 5xx'));

      await service.deleteWishlist(4);

      verify(() => wishRepository.deleteWishImages(any())).called(1);
    });

    test(
      'propagates a failure of the deletion itself, without Storage calls',
      () async {
        when(
          () => wishlistRepository.deleteWishlist(4),
        ).thenThrow(Exception('rpc failed'));

        await expectLater(service.deleteWishlist(4), throwsException);

        verifyZeroInteractions(wishRepository);
      },
    );
  });
  group('WishlistService.updateWishlist', () {
    late MockWishlistRepository wishlistRepository;
    late WishlistService service;

    final wishlist = Wishlist(
      id: 4,
      createdAt: fakeCreatedAt,
      name: 'Noël',
      idOwner: fakeFriendUserId1,
      color: fakeColorBlue,
      order: 0,
      updatedBy: fakeFriendUserId1,
      updatedAt: fakeUpdatedAt,
      collaborators: [
        WishlistCollaborator(
          id: 'c1',
          wishlistId: 4,
          userId: fakeCurrentUserId,
          status: WishlistInvitationStatus.accepted,
          createdAt: fakeCreatedAt,
        ),
      ],
    );

    setUpAll(() => registerFallbackValue(wishlist));

    void signIn(String userId) {
      final userService = MockUserService();
      when(userService.getCurrentUserId).thenReturn(userId);
      wishlistRepository = MockWishlistRepository();
      when(() => wishlistRepository.updateWishlist(any()))
          .thenAnswer((i) async => i.positionalArguments.first as Wishlist);
      when(() => wishlistRepository.updateWishlistDetails(any()))
          .thenAnswer((i) async => i.positionalArguments.first as Wishlist);

      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          userServiceProvider.overrideWithValue(userService),
          wishRepositoryProvider.overrideWithValue(MockWishRepository()),
          wishlistRepositoryProvider.overrideWithValue(wishlistRepository),
        ]),
      );
      addTearDown(container.dispose);
      service = container.read(wishlistServiceProvider);
    }

    test('the owner updates the whole wishlist', () async {
      signIn(fakeFriendUserId1);

      await service.updateWishlist(wishlist);

      verify(() => wishlistRepository.updateWishlist(any())).called(1);
      verifyNever(() => wishlistRepository.updateWishlistDetails(any()));
    });

    test('a member updates the details only', () async {
      signIn(fakeCurrentUserId);

      final updated = await service.updateWishlist(wishlist);

      verify(() => wishlistRepository.updateWishlistDetails(any())).called(1);
      verifyNever(() => wishlistRepository.updateWishlist(any()));
      expect(updated.updatedBy, fakeCurrentUserId);
    });
  });

  group('WishlistService.updateWishlistsOrder', () {
    test('saves the order, then reloads the wishlists stream', () async {
      final userService = MockUserService();
      when(userService.getCurrentUserId).thenReturn(fakeCurrentUserId);
      final wishlistRepository = MockWishlistRepository();
      final streamRepository = MockWishlistStreamRepository();
      final calls = <String>[];
      when(() => wishlistRepository.reorderWishlists(any()))
          .thenAnswer((_) async => calls.add('save'));
      final reloaded = [fakeWishlist2, fakeWishlist1].lock;
      when(() => streamRepository.reloadWishlistsByUser(fakeCurrentUserId))
          .thenAnswer((_) async {
        calls.add('reload');
        return reloaded;
      });

      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          userServiceProvider.overrideWithValue(userService),
          wishRepositoryProvider.overrideWithValue(MockWishRepository()),
          wishlistRepositoryProvider.overrideWithValue(wishlistRepository),
          wishlistStreamRepositoryProvider.overrideWithValue(streamRepository),
        ]),
      );
      addTearDown(container.dispose);

      final result = await container
          .read(wishlistServiceProvider)
          .updateWishlistsOrder([fakeWishlist1, fakeWishlist2].lock);

      verify(
        () => wishlistRepository
            .reorderWishlists([fakeWishlist1.id, fakeWishlist2.id]),
      ).called(1);
      // A reorder of collaborative wishlists only sends no event
      expect(calls, ['save', 'reload']);
      expect(result, reloaded);
    });
  });
}
