import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:wishlist/shared/infra/clock_provider.dart';
import 'package:wishlist/shared/infra/repositories/avatar/avatar_repository.dart';
import 'package:wishlist/shared/infra/repositories/avatar/avatar_repository_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';

/// Files of the avatar folder younger than this are left alone by the clean-up
/// after a photo change: one may be an upload in progress on another device of
/// the same account, whose profile is not updated yet. A day rather than an
/// hour: the age is computed with the phone's clock, which may be off.
const avatarCleanupMinAge = Duration(hours: 24);

/// Storage limit of one remove() call.
const _removeBatchSize = 100;

/// Sends a failed clean-up of old avatars to Sentry as a warning. Replaced in
/// tests. The paths (which hold the user id) are not added to the event.
@visibleForTesting
Future<void> Function(Object error, StackTrace stackTrace)
    captureAvatarCleanupFailure =
    (error, stackTrace) => Sentry.captureException(
          error,
          stackTrace: stackTrace,
          withScope: (scope) {
            scope.level = SentryLevel.warning;
            return scope.setTag('avatar_cleanup', 'failed');
          },
        ).then<void>((_) {});

/// The paths to remove after a photo change: the [previous] avatar, and every
/// other file of [stored] older than [avatarCleanupMinAge] at [now] (an old
/// avatar left by a failed deletion). Never [keep], the new avatar. A file
/// without date is kept: its age is unknown.
@visibleForTesting
Set<String> avatarsToCleanUp({
  required List<StoredAvatar> stored,
  required String keep,
  required String? previous,
  required DateTime now,
}) {
  return {
    // A full URL is not a path of the bucket.
    if (previous != null && previous.isNotEmpty && !previous.startsWith('http'))
      previous,
    for (final avatar in stored)
      if (avatar.createdAt != null &&
          now.difference(avatar.createdAt!) > avatarCleanupMinAge)
        avatar.path,
  }..remove(keep);
}

class AvatarService {
  AvatarService(this._avatarRepository, this.ref);

  final AvatarRepository _avatarRepository;
  final Ref ref;

  Future<String> uploadAvatar(File imageFile) async {
    // Read before the first await: Riverpod 3 throws on a Ref used after its
    // provider was rebuilt.
    final currentUserId = ref.read(userServiceProvider).getCurrentUserId();
    final now = ref.read(clockProvider)();

    // Récupération de l'avatar existant
    String? existingAvatarPath;
    final currentUser =
        await ref.read(userServiceProvider).getAppUserById(currentUserId);
    existingAvatarPath = currentUser.profile.avatarUrl;

    // Compression de l'image
    final processedImageData = await _processImage(imageFile);

    // Utilisation d'un timestamp pour garantir un nom de fichier unique
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'avatar_$timestamp.webp';

    // Upload dans le storage
    final avatarPath = await _avatarRepository.uploadAvatar(
      userId: currentUserId,
      imageData: processedImageData,
      fileName: fileName,
    );

    // Mise à jour du profil utilisateur avec l'URL de l'avatar
    await _avatarRepository.updateUserAvatarUrl(
      userId: currentUserId,
      avatarUrl: avatarPath,
    );

    // Suppression de l'ancien avatar et des anciens restés dans le dossier.
    // La photo a changé : un échec ne remonte pas à l'utilisateur.
    await _cleanUpOldAvatars(
      userId: currentUserId,
      keep: avatarPath,
      previous: existingAvatarPath,
      now: now,
    );

    return avatarPath;
  }

  /// Removes the previous avatar and the old files of the user's folder (see
  /// [avatarsToCleanUp]). Never throws: a failure is sent to Sentry as a
  /// warning, and the files left are removed by the next change or the
  /// account deletion. If the folder cannot be listed, the previous avatar is
  /// still removed.
  Future<void> _cleanUpOldAvatars({
    required String userId,
    required String keep,
    required String? previous,
    required DateTime now,
  }) async {
    var stored = const <StoredAvatar>[];
    try {
      stored = await _avatarRepository.listUserAvatars(userId);
    } catch (error, stackTrace) {
      _reportCleanupFailure(error, stackTrace);
    }
    final paths = avatarsToCleanUp(
      stored: stored,
      keep: keep,
      previous: previous,
      now: now,
    ).toList();
    for (var i = 0; i < paths.length; i += _removeBatchSize) {
      final end = i + _removeBatchSize;
      try {
        await _avatarRepository.deleteAvatars(
          paths.sublist(i, end < paths.length ? end : paths.length),
        );
      } catch (error, stackTrace) {
        _reportCleanupFailure(error, stackTrace);
      }
    }
  }

  void _reportCleanupFailure(Object error, StackTrace stackTrace) {
    debugPrint('[Wishy avatar] old avatars not cleaned up: $error');
    unawaited(
      captureAvatarCleanupFailure(error, stackTrace).catchError((Object _) {}),
    );
  }

  String getAvatarUrl(String? avatarPath) {
    if (avatarPath == null || avatarPath.isEmpty) {
      return '';
    }

    // Si c'est déjà une URL complète, la retourner telle quelle
    if (avatarPath.startsWith('http')) {
      return avatarPath;
    }

    // Sinon, construire l'URL complète
    return _avatarRepository.getAvatarUrl(avatarPath);
  }

  Future<void> deleteAvatar() async {
    final currentUserId = ref.read(userServiceProvider).getCurrentUserId();

    // Récupération de l'avatar actuel
    final currentUser =
        await ref.read(userServiceProvider).getAppUserById(currentUserId);
    final currentAvatarPath = currentUser.profile.avatarUrl;

    if (currentAvatarPath != null && currentAvatarPath.isNotEmpty) {
      await _avatarRepository.deleteAvatar(currentAvatarPath);
    }

    // Mise à jour du profil utilisateur pour supprimer l'URL de l'avatar
    await _avatarRepository.updateUserAvatarUrl(
      userId: currentUserId,
      avatarUrl: null,
    );
  }

  Future<Uint8List> _processImage(File imageFile) async {
    // Compression en format WebP avec taille optimisée
    final compressedFile = await FlutterImageCompress.compressWithFile(
      imageFile.absolute.path,
      format: CompressFormat.webp,
      quality: 85,
      minWidth: 256,
      minHeight: 256,
      // Garde le ratio d'aspect et redimensionne si plus grand que 256x256
    );

    if (compressedFile == null) {
      throw Exception('Failed to compress image');
    }

    return compressedFile;
  }
}

final avatarServiceProvider =
    Provider((ref) => AvatarService(ref.watch(avatarRepositoryProvider), ref));
