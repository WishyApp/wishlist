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

    setUp(() {
      wishRepository = MockWishRepository();
      wishlistRepository = MockWishlistRepository();
      when(
        () => wishRepository.deleteWishImage(any()),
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

    test('deletes each returned image and its thumbnail', () async {
      when(() => wishlistRepository.deleteWishlist(4)).thenAnswer(
        (_) async => ['u1/7/wish_image_1.webp', '8/wish_image_2.webp'],
      );

      await service.deleteWishlist(4);

      for (final path in [
        'u1/7/wish_image_1.webp',
        'u1/7/wish_image_1_thumb.webp',
        '8/wish_image_2.webp',
        '8/wish_image_2_thumb.webp',
      ]) {
        verify(() => wishRepository.deleteWishImage(path)).called(1);
      }
      verifyNoMoreInteractions(wishRepository);
    });

    test('does not touch Storage when no image comes back', () async {
      when(
        () => wishlistRepository.deleteWishlist(4),
      ).thenAnswer((_) async => <String>[]);

      await service.deleteWishlist(4);

      verifyNever(() => wishRepository.deleteWishImage(any()));
    });

    test('does not fail when Storage fails, and keeps cleaning', () async {
      when(
        () => wishlistRepository.deleteWishlist(4),
      ).thenAnswer((_) async => ['u1/7/a.webp', 'u1/8/b.webp']);
      when(
        () => wishRepository.deleteWishImage('u1/7/a.webp'),
      ).thenThrow(Exception('storage 5xx'));
      when(
        () => wishRepository.deleteWishImage('u1/7/a_thumb.webp'),
      ).thenThrow(Exception('not found'));

      await service.deleteWishlist(4);

      verify(() => wishRepository.deleteWishImage('u1/8/b.webp')).called(1);
      verify(
        () => wishRepository.deleteWishImage('u1/8/b_thumb.webp'),
      ).called(1);
    });

    test(
      'propagates a failure of the deletion itself, without Storage calls',
      () async {
        when(
          () => wishlistRepository.deleteWishlist(4),
        ).thenThrow(Exception('rpc failed'));

        await expectLater(service.deleteWishlist(4), throwsException);

        verifyNever(() => wishRepository.deleteWishImage(any()));
      },
    );
  });
}
