import 'dart:typed_data';

/// A file of the avatars bucket, as listed in a user's folder.
class StoredAvatar {
  const StoredAvatar({required this.path, required this.createdAt});

  /// Path in the bucket, "<user id>/<file>".
  final String path;

  /// Null when Storage does not give it.
  final DateTime? createdAt;
}

abstract class AvatarRepository {
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List imageData,
    required String fileName,
  });

  Future<void> updateUserAvatarUrl({
    required String userId,
    required String? avatarUrl,
  });

  String getAvatarUrl(String avatarPath);

  Future<void> deleteAvatar(String avatarPath);

  /// The files directly in the folder of [userId], every page.
  Future<List<StoredAvatar>> listUserAvatars(String userId);

  /// Removes [avatarPaths] in one call (at most 100 paths, Storage limit).
  Future<void> deleteAvatars(List<String> avatarPaths);
}
