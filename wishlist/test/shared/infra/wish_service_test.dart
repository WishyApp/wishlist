import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/mock_supabase.dart';
import '../../fixtures/override_utils.dart';

class MockWishRepository extends Mock implements WishRepository {}

class MockImageCompressor extends Mock
    implements FlutterImageCompressPlatform {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(CompressFormat.webp);
    registerFallbackValue(fakeWish1);
    registerFallbackValue(
      const WishCreateRequest(
        name: 'n',
        currency: 'EUR',
        description: 'd',
        wishlistId: 1,
        updatedBy: 'u',
      ),
    );
  });

  group('WishService.uploadWishImage', () {
    late MockWishRepository repository;
    late ProviderContainer container;
    late WishService service;

    setUp(() {
      repository = MockWishRepository();
      when(() => repository.deleteWish(any())).thenAnswer((_) async {});
      final userService = MockUserService();
      when(userService.getCurrentUserId).thenReturn('user-1');

      container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          userServiceProvider.overrideWithValue(userService),
          wishRepositoryProvider.overrideWithValue(repository),
        ]),
      );
      addTearDown(container.dispose);
      service = container.read(wishServiceProvider);

      // flutter_image_compress talks to the platform: answer with fixed bytes.
      final compressor = MockImageCompressor();
      when(
        () => compressor.compressWithFile(
          any(),
          minWidth: any(named: 'minWidth'),
          minHeight: any(named: 'minHeight'),
          quality: any(named: 'quality'),
          format: any(named: 'format'),
        ),
      ).thenAnswer((invocation) async {
        // Different bytes for the main image (1024) and the thumbnail (256).
        final isThumbnail = invocation.namedArguments[#minWidth] == 256;
        return Uint8List.fromList(isThumbnail ? [2] : [1]);
      });
      final previousCompressor = FlutterImageCompressPlatform.instance;
      FlutterImageCompressPlatform.instance = compressor;
      addTearDown(() {
        FlutterImageCompressPlatform.instance = previousCompressor;
      });

      when(
        () => repository.uploadWishImage(
          userId: any(named: 'userId'),
          wishId: any(named: 'wishId'),
          imageData: any(named: 'imageData'),
          fileName: any(named: 'fileName'),
        ),
      ).thenAnswer(
        (invocation) async =>
            'user-1/42/${invocation.namedArguments[#fileName]}',
      );
    });

    test(
      'uploads the main image and the thumbnail for the current user',
      () async {
        final file = File('${Directory.systemTemp.path}/wish_service_test.jpg');

        final path = await service.uploadWishImage(file, 42);

        final captured = verify(
          () => repository.uploadWishImage(
            userId: captureAny(named: 'userId'),
            wishId: captureAny(named: 'wishId'),
            imageData: captureAny(named: 'imageData'),
            fileName: captureAny(named: 'fileName'),
          ),
        ).captured;

        // Two calls, each capturing (userId, wishId, imageData, fileName).
        expect(captured, hasLength(8));
        expect(captured[0], 'user-1');
        expect(captured[1], 42);
        expect(captured[2], Uint8List.fromList([1]));
        expect(captured[3], matches(RegExp(r'^wish_image_\d+\.webp$')));
        expect(captured[4], 'user-1');
        expect(captured[5], 42);
        expect(captured[6], Uint8List.fromList([2]));
        expect(captured[7], matches(RegExp(r'^wish_image_\d+_thumb\.webp$')));
        expect(
          (captured[7] as String).replaceFirst('_thumb', ''),
          captured[3],
        );
        expect(path, 'user-1/42/${captured[3]}');
      },
    );
  });

  group('WishService.deleteWish', () {
    late MockWishRepository repository;
    late WishService service;

    setUp(() {
      repository = MockWishRepository();
      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins(
          [wishRepositoryProvider.overrideWithValue(repository)],
        ),
      );
      addTearDown(container.dispose);
      service = container.read(wishServiceProvider);
      when(() => repository.deleteWish(any())).thenAnswer((_) async {});
    });

    test('still deletes the wish when removing the main image fails', () async {
      when(() => repository.deleteWishImage(any()))
          .thenThrow(Exception('storage 5xx'));

      await service.deleteWish(7, iconUrl: 'user-1/7/wish_image_1.webp');

      verify(() => repository.deleteWishImage('user-1/7/wish_image_1.webp'))
          .called(1);
      verify(() => repository.deleteWish(7)).called(1);
    });

    test('still deletes the wish when removing the thumbnail fails', () async {
      when(() => repository.deleteWishImage(any())).thenAnswer((_) async {});
      when(
        () => repository.deleteWishImage('user-1/7/wish_image_1_thumb.webp'),
      ).thenThrow(Exception('not found'));

      await service.deleteWish(7, iconUrl: 'user-1/7/wish_image_1.webp');

      verify(() => repository.deleteWish(7)).called(1);
    });
  });

  group('WishService.setFavourite', () {
    test('writes only the favourite, stamped with the current user', () async {
      final repository = MockWishRepository();
      final userService = MockUserService();
      when(userService.getCurrentUserId).thenReturn('user-1');
      when(
        () => repository.updateWishFavourite(
          wishId: any(named: 'wishId'),
          isFavourite: any(named: 'isFavourite'),
          updatedBy: any(named: 'updatedBy'),
          updatedAt: any(named: 'updatedAt'),
        ),
      ).thenAnswer((_) async {});
      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          userServiceProvider.overrideWithValue(userService),
          wishRepositoryProvider.overrideWithValue(repository),
        ]),
      );
      addTearDown(container.dispose);

      await container
          .read(wishServiceProvider)
          .setFavourite(7, isFavourite: true);

      verify(
        () => repository.updateWishFavourite(
          wishId: 7,
          isFavourite: true,
          updatedBy: 'user-1',
          updatedAt: any(named: 'updatedAt'),
        ),
      ).called(1);
      verifyNever(() => repository.updateWish(any()));
    });
  });

  group('WishService updated_by on image updates', () {
    late MockWishRepository repository;
    late WishService service;
    // Wish chargé avec un updated_by d'un autre utilisateur (lignes legacy) :
    // la policy RLS exige updated_by = utilisateur courant.
    final staleWish = fakeWish1.copyWith(
      updatedBy: 'someone-else',
      iconUrl: 'user-1/${fakeWish1.id}/wish_image_1.webp',
    );

    setUp(() {
      repository = MockWishRepository();
      final userService = MockUserService();
      when(userService.getCurrentUserId).thenReturn('user-1');

      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          userServiceProvider.overrideWithValue(userService),
          wishRepositoryProvider.overrideWithValue(repository),
        ]),
      );
      addTearDown(container.dispose);
      service = container.read(wishServiceProvider);

      when(() => repository.deleteWishImage(any())).thenAnswer((_) async {});
      when(
        () => repository.uploadWishImage(
          userId: any(named: 'userId'),
          wishId: any(named: 'wishId'),
          imageData: any(named: 'imageData'),
          fileName: any(named: 'fileName'),
        ),
      ).thenAnswer((_) async => 'user-1/42/new.webp');
      when(() => repository.updateWish(any()))
          .thenAnswer((i) async => i.positionalArguments.first as Wish);

      final compressor = MockImageCompressor();
      when(
        () => compressor.compressWithFile(
          any(),
          minWidth: any(named: 'minWidth'),
          minHeight: any(named: 'minHeight'),
          quality: any(named: 'quality'),
          format: any(named: 'format'),
        ),
      ).thenAnswer((_) async => Uint8List.fromList([1]));
      final previousCompressor = FlutterImageCompressPlatform.instance;
      FlutterImageCompressPlatform.instance = compressor;
      addTearDown(() {
        FlutterImageCompressPlatform.instance = previousCompressor;
      });
    });

    Wish sentToRepository() =>
        verify(() => repository.updateWish(captureAny())).captured.single
            as Wish;

    test('sets updatedBy to the current user when replacing the image',
        () async {
      final file = File('${Directory.systemTemp.path}/wish_service_test.jpg');

      await service.updateWishWithImage(wish: staleWish, imageFile: file);

      final sent = sentToRepository();
      expect(sent.updatedBy, 'user-1');
      expect(sent.iconUrl, 'user-1/42/new.webp');
    });

    test('sets updatedBy to the current user when deleting the image',
        () async {
      await service.updateWishWithImage(wish: staleWish, deleteImage: true);

      final sent = sentToRepository();
      expect(sent.updatedBy, 'user-1');
      expect(sent.iconUrl, '');
    });

    test('sets updatedBy to the current user when creating with an image',
        () async {
      when(() => repository.createWish(any()))
          .thenAnswer((_) async => staleWish);
      final file = File('${Directory.systemTemp.path}/wish_service_test.jpg');

      await service.createWishWithImage(
        wishCreateRequest: const WishCreateRequest(
          name: 'n',
          currency: 'EUR',
          description: 'd',
          quantity: 1,
          wishlistId: 1,
          updatedBy: 'user-1',
        ),
        imageFile: file,
      );

      expect(sentToRepository().updatedBy, 'user-1');
    });

    group('image replacement ordering', () {
      final file = File('${Directory.systemTemp.path}/wish_service_test.jpg');
      const oldPath = 'user-1/42/wish_image_1.webp';
      const oldThumb = 'user-1/42/wish_image_1_thumb.webp';
      const newPath = 'user-1/42/new.webp';
      const newThumb = 'user-1/42/new_thumb.webp';

      setUp(() {
        // Distinct paths for the main image and the thumbnail.
        when(
          () => repository.uploadWishImage(
            userId: any(named: 'userId'),
            wishId: any(named: 'wishId'),
            imageData: any(named: 'imageData'),
            fileName: any(named: 'fileName'),
          ),
        ).thenAnswer((i) async {
          final name = i.namedArguments[#fileName] as String;
          return name.contains('_thumb') ? newThumb : newPath;
        });
      });

      test('uploads, then updates the row, then deletes the old image',
          () async {
        final wish = fakeWish1.copyWith(iconUrl: oldPath);

        await service.updateWishWithImage(wish: wish, imageFile: file);

        verifyInOrder([
          () => repository.uploadWishImage(
                userId: any(named: 'userId'),
                wishId: any(named: 'wishId'),
                imageData: any(named: 'imageData'),
                fileName: any(named: 'fileName'),
              ),
          () => repository.updateWish(any()),
          () => repository.deleteWishImage(oldPath),
          () => repository.deleteWishImage(oldThumb),
        ]);
      });

      test('keeps the old image and cleans the new one when the update fails',
          () async {
        when(() => repository.updateWish(any()))
            .thenThrow(Exception('update failed'));
        final wish = fakeWish1.copyWith(iconUrl: oldPath);

        await expectLater(
          service.updateWishWithImage(wish: wish, imageFile: file),
          throwsA(predicate((e) => e.toString().contains('update failed'))),
        );

        verifyNever(() => repository.deleteWishImage(oldPath));
        verifyNever(() => repository.deleteWishImage(oldThumb));
        verify(() => repository.deleteWishImage(newPath)).called(1);
        verify(() => repository.deleteWishImage(newThumb)).called(1);
      });

      test('still succeeds when deleting the old image fails', () async {
        when(() => repository.deleteWishImage(any()))
            .thenThrow(Exception('storage 5xx'));
        final wish = fakeWish1.copyWith(iconUrl: oldPath);

        final result =
            await service.updateWishWithImage(wish: wish, imageFile: file);

        expect(result.iconUrl, newPath);
      });

      test('removes the main image when the thumbnail upload fails', () async {
        when(
          () => repository.uploadWishImage(
            userId: any(named: 'userId'),
            wishId: any(named: 'wishId'),
            imageData: any(named: 'imageData'),
            fileName: any(named: 'fileName', that: contains('_thumb')),
          ),
        ).thenThrow(Exception('thumb failed'));
        final wish = fakeWish1.copyWith(iconUrl: oldPath);

        await expectLater(
          service.updateWishWithImage(wish: wish, imageFile: file),
          throwsA(predicate((e) => e.toString().contains('thumb failed'))),
        );

        verify(() => repository.deleteWishImage(newPath)).called(1);
        verifyNever(() => repository.updateWish(any()));
        verifyNever(() => repository.deleteWishImage(oldPath));
      });

      test('delete branch updates the row before deleting the files', () async {
        final wish = fakeWish1.copyWith(iconUrl: oldPath);

        await service.updateWishWithImage(wish: wish, deleteImage: true);

        verifyInOrder([
          () => repository.updateWish(any()),
          () => repository.deleteWishImage(oldPath),
          () => repository.deleteWishImage(oldThumb),
        ]);
      });

      test('delete branch keeps the files when the update fails', () async {
        when(() => repository.updateWish(any()))
            .thenThrow(Exception('update failed'));
        final wish = fakeWish1.copyWith(iconUrl: oldPath);

        await expectLater(
          service.updateWishWithImage(wish: wish, deleteImage: true),
          throwsA(isA<Exception>()),
        );

        verifyNever(() => repository.deleteWishImage(any()));
      });

      test('create cleans the uploaded files when the update fails', () async {
        when(() => repository.createWish(any()))
            .thenAnswer((_) async => fakeWish1);
        when(() => repository.updateWish(any()))
            .thenThrow(Exception('update failed'));

        await expectLater(
          service.createWishWithImage(
            wishCreateRequest: const WishCreateRequest(
              name: 'n',
              currency: 'EUR',
              description: 'd',
              quantity: 1,
              wishlistId: 1,
              updatedBy: 'user-1',
            ),
            imageFile: file,
          ),
          throwsA(isA<Exception>()),
        );

        verify(() => repository.deleteWishImage(newPath)).called(1);
        verify(() => repository.deleteWishImage(newThumb)).called(1);
        // Saving again must not create a second wish
        verify(() => repository.deleteWish(fakeWish1.id)).called(1);
      });

      test('create removes the created wish when the upload fails', () async {
        when(() => repository.createWish(any()))
            .thenAnswer((_) async => fakeWish1);
        when(
          () => repository.uploadWishImage(
            userId: any(named: 'userId'),
            wishId: any(named: 'wishId'),
            imageData: any(named: 'imageData'),
            fileName: any(named: 'fileName'),
          ),
        ).thenThrow(Exception('upload failed'));

        await expectLater(
          service.createWishWithImage(
            wishCreateRequest: const WishCreateRequest(
              name: 'n',
              currency: 'EUR',
              description: 'd',
              quantity: 1,
              wishlistId: 1,
              updatedBy: 'user-1',
            ),
            imageFile: file,
          ),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('upload failed'),
            ),
          ),
        );

        verifyNever(() => repository.updateWish(any()));
        verify(() => repository.deleteWish(fakeWish1.id)).called(1);
      });

      test('create reports the upload error when removing the wish fails',
          () async {
        when(() => repository.createWish(any()))
            .thenAnswer((_) async => fakeWish1);
        when(() => repository.updateWish(any()))
            .thenThrow(Exception('update failed'));
        when(() => repository.deleteWish(any()))
            .thenThrow(Exception('delete failed'));

        await expectLater(
          service.createWishWithImage(
            wishCreateRequest: const WishCreateRequest(
              name: 'n',
              currency: 'EUR',
              description: 'd',
              quantity: 1,
              wishlistId: 1,
              updatedBy: 'user-1',
            ),
            imageFile: file,
          ),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('update failed'),
            ),
          ),
        );
      });
    });
  });
}
