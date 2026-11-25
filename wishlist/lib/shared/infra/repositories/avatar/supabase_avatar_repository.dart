import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/repositories/avatar/avatar_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';

class SupabaseAvatarRepository implements AvatarRepository {
  SupabaseAvatarRepository(this._client);

  final SupabaseClient _client;
  static const String _bucketName = 'avatars';
  static const String _profilesTableName = 'profiles';

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List imageData,
    required String fileName,
  }) async {
    return executeSafely(
      () async {
        final filePath = '$userId/$fileName';

        try {
          await _client.storage
              .from(_bucketName)
              .uploadBinary(filePath, imageData);

          return filePath;
        } on StorageException catch (e) {
          // 409 = fichier déjà présent : réessai en upsert (logique métier).
          // Ne pas remonter en AppException : pas une erreur à afficher.
          if (e.statusCode == '409') {
            await _client.storage.from(_bucketName).uploadBinary(
                  filePath,
                  imageData,
                  fileOptions: const FileOptions(upsert: true),
                );

            return filePath;
          }

          rethrow;
        }
      },
      errorMessage: 'Failed to upload avatar to bucket $_bucketName',
    );
  }

  @override
  Future<void> updateUserAvatarUrl({
    required String userId,
    required String? avatarUrl,
  }) async {
    return executeSafely(
      () async {
        await _client.from(_profilesTableName).update({
          'avatar_url': avatarUrl,
        }).eq('id', userId);
      },
      errorMessage: 'Failed to update user avatar URL',
    );
  }

  @override
  String getAvatarUrl(String avatarPath) {
    return _client.storage.from(_bucketName).getPublicUrl(avatarPath);
  }

  /// Page size of [listUserAvatars]: the default limit of list().
  static const int _listPageSize = 100;

  @override
  Future<List<StoredAvatar>> listUserAvatars(String userId) async {
    return executeSafely(
      () async {
        final avatars = <StoredAvatar>[];
        for (var offset = 0;; offset += _listPageSize) {
          final page = await _client.storage.from(_bucketName).list(
                path: userId,
                searchOptions: SearchOptions(offset: offset),
              );
          for (final file in page) {
            // A sub-folder has no id: avatars are stored flat.
            if (file.id == null) {
              continue;
            }
            final createdAt = file.createdAt;
            avatars.add(
              StoredAvatar(
                path: '$userId/${file.name}',
                createdAt:
                    createdAt == null ? null : DateTime.tryParse(createdAt),
              ),
            );
          }
          if (page.length < _listPageSize) {
            return avatars;
          }
        }
      },
      errorMessage: 'Failed to list avatars',
    );
  }

  @override
  Future<void> deleteAvatars(List<String> avatarPaths) async {
    return executeSafely(
      () async {
        await _client.storage.from(_bucketName).remove(avatarPaths);
      },
      errorMessage: 'Failed to delete avatars',
    );
  }

  @override
  Future<void> deleteAvatar(String avatarPath) async {
    return executeSafely(
      () async {
        await _client.storage.from(_bucketName).remove([avatarPath]);
      },
      errorMessage: 'Failed to delete avatar',
    );
  }
}
