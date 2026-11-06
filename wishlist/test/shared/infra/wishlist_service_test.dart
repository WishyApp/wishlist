import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_repository_provider.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';

class MockWishRepository extends Mock implements WishRepository {}

class MockWishlistRepository extends Mock implements WishlistRepository {}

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
        overrides: [
          wishRepositoryProvider.overrideWithValue(wishRepository),
          wishlistRepositoryProvider.overrideWithValue(wishlistRepository),
        ],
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
}
