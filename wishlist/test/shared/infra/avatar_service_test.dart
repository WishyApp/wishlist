import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/avatar_service.dart';
import 'package:wishlist/shared/infra/clock_provider.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/avatar/avatar_repository.dart';
import 'package:wishlist/shared/infra/repositories/avatar/avatar_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/profile.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/mock_supabase.dart';
import '../../fixtures/override_utils.dart';

class MockAvatarRepository extends Mock implements AvatarRepository {}

class MockImageCompressor extends Mock
    implements FlutterImageCompressPlatform {}

final _now = DateTime.utc(2026, 11, 25, 12);

StoredAvatar _stored(String name, Duration age) => StoredAvatar(
      path: 'user-1/$name',
      createdAt: _now.subtract(age),
    );

void main() {
  group('avatarsToCleanUp', () {
    test('keeps the new avatar and the files younger than a day', () {
      final paths = avatarsToCleanUp(
        stored: [
          _stored('new.webp', Duration.zero),
          _stored('other-device.webp', const Duration(hours: 23, minutes: 59)),
          _stored('left-over.webp', const Duration(days: 30)),
          const StoredAvatar(path: 'user-1/no-date.webp', createdAt: null),
        ],
        keep: 'user-1/new.webp',
        previous: null,
        now: _now,
      );

      expect(paths, {'user-1/left-over.webp'});
    });

    test('removes the previous avatar whatever its age', () {
      final paths = avatarsToCleanUp(
        stored: [
          _stored('new.webp', Duration.zero),
          _stored('previous.webp', const Duration(minutes: 5)),
        ],
        keep: 'user-1/new.webp',
        previous: 'user-1/previous.webp',
        now: _now,
      );

      expect(paths, {'user-1/previous.webp'});
    });

    test('never removes the new avatar, even old or equal to the previous one',
        () {
      final paths = avatarsToCleanUp(
        stored: [_stored('new.webp', const Duration(days: 2))],
        keep: 'user-1/new.webp',
        previous: 'user-1/new.webp',
        now: _now,
      );

      expect(paths, isEmpty);
    });

    test('ignores a previous avatar that is a full URL or empty', () {
      expect(
        avatarsToCleanUp(
          stored: const [],
          keep: 'user-1/new.webp',
          previous: 'https://example.com/avatar.png',
          now: _now,
        ),
        isEmpty,
      );
      expect(
        avatarsToCleanUp(
          stored: const [],
          keep: 'user-1/new.webp',
          previous: '',
          now: _now,
        ),
        isEmpty,
      );
    });
  });

  group('AvatarService.uploadAvatar', () {
    late MockAvatarRepository repository;
    late AvatarService service;
    late List<Object> reported;

    setUp(() {
      repository = MockAvatarRepository();
      final userService = MockUserService();
      when(userService.getCurrentUserId).thenReturn('user-1');
      when(() => userService.getAppUserById('user-1')).thenAnswer(
        (_) async => AppUser(
          profile: const Profile(
            id: 'user-1',
            pseudo: 'p',
            avatarUrl: 'user-1/previous.webp',
          ),
          user: fakeCurrentAppUser.user,
        ),
      );

      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          userServiceProvider.overrideWithValue(userService),
          avatarRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(() => _now),
        ]),
      );
      addTearDown(container.dispose);
      service = container.read(avatarServiceProvider);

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

      when(
        () => repository.uploadAvatar(
          userId: any(named: 'userId'),
          imageData: any(named: 'imageData'),
          fileName: any(named: 'fileName'),
        ),
      ).thenAnswer((_) async => 'user-1/new.webp');
      when(
        () => repository.updateUserAvatarUrl(
          userId: any(named: 'userId'),
          avatarUrl: any(named: 'avatarUrl'),
        ),
      ).thenAnswer((_) async {});
      when(() => repository.deleteAvatars(any())).thenAnswer((_) async {});

      reported = [];
      final previousCapture = captureAvatarCleanupFailure;
      captureAvatarCleanupFailure = (error, _) async => reported.add(error);
      addTearDown(() => captureAvatarCleanupFailure = previousCapture);
    });

    setUpAll(() {
      registerFallbackValue(Uint8List(0));
      registerFallbackValue(CompressFormat.webp);
      registerFallbackValue(<String>[]);
    });

    final file = File('${Directory.systemTemp.path}/avatar_service_test.jpg');

    test('removes the previous avatar and the old files of the folder',
        () async {
      when(() => repository.listUserAvatars('user-1')).thenAnswer(
        (_) async => [
          _stored('new.webp', Duration.zero),
          _stored('previous.webp', const Duration(days: 3)),
          _stored('left-over.webp', const Duration(days: 30)),
          _stored('other-device.webp', const Duration(hours: 20)),
        ],
      );

      expect(await service.uploadAvatar(file), 'user-1/new.webp');

      final removed = verify(() => repository.deleteAvatars(captureAny()))
          .captured
          .single as List<String>;
      expect(
        removed.toSet(),
        {'user-1/previous.webp', 'user-1/left-over.webp'},
      );
      expect(reported, isEmpty);
    });

    test('a folder that cannot be listed still removes the previous avatar',
        () async {
      final error = AppException(statusCode: 500, message: 'list failed');
      when(() => repository.listUserAvatars('user-1')).thenThrow(error);

      expect(await service.uploadAvatar(file), 'user-1/new.webp');

      final removed = verify(() => repository.deleteAvatars(captureAny()))
          .captured
          .single as List<String>;
      expect(removed, ['user-1/previous.webp']);
      expect(reported, [error]);
    });

    test('a failed removal does not fail the photo change, it is reported',
        () async {
      final error = AppException(statusCode: 500, message: 'remove failed');
      when(() => repository.listUserAvatars('user-1'))
          .thenAnswer((_) async => const []);
      when(() => repository.deleteAvatars(any())).thenThrow(error);

      expect(await service.uploadAvatar(file), 'user-1/new.webp');
      expect(reported, [error]);
    });
  });
}
