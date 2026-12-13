import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/repositories/user/user_repository.dart';
import 'package:wishlist/shared/infra/repositories/user/user_repository_provider.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/birthday.dart';
import 'package:wishlist/shared/models/profile.dart';

class UserService {
  UserService(this._userRepository);
  final UserRepository _userRepository;

  String getCurrentUserId() {
    return _userRepository.getCurrentUserId();
  }

  Future<void> createUserProfile(Profile profile) async {
    return _userRepository.createUserProfile(profile);
  }

  Future<void> updateUserProfile(Profile profile) async {
    return _userRepository.updateUserProfile(profile);
  }

  Future<IList<AppUser>> searchUsersByEmailOrPseudo(String query) async {
    return _userRepository.searchUsersByEmailOrPseudo(query);
  }

  Future<AppUser> getAppUserById(String userId) async {
    return _userRepository.getAppUserById(userId);
  }

  Future<Birthday?> getCurrentUserBirthday() async {
    return _userRepository.getCurrentUserBirthday();
  }

  Future<Map<String, Birthday>> getVisibleBirthdays(
    ISet<String> friendIds,
  ) async {
    return _userRepository.getVisibleBirthdays(friendIds);
  }

  Future<void> upsertCurrentUserBirthday(Birthday birthday) async {
    return _userRepository.upsertCurrentUserBirthday(birthday);
  }

  Future<void> deleteCurrentUserBirthday() async {
    return _userRepository.deleteCurrentUserBirthday();
  }

  Future<String?> getCurrentUserFriendName() async {
    return _userRepository.getCurrentUserFriendName();
  }

  Future<Map<String, String>> getVisibleFriendNames(
    ISet<String> profileIds,
  ) async {
    return _userRepository.getVisibleFriendNames(profileIds);
  }

  /// Saves [name] cleaned (see [cleanFriendName]), or removes the friend name
  /// when it is blank: the pseudo is then shown to friends too.
  Future<void> saveCurrentUserFriendName(String name) async {
    final cleaned = cleanFriendName(name);
    if (cleaned.isEmpty) {
      return _userRepository.deleteCurrentUserFriendName();
    }
    return _userRepository.upsertCurrentUserFriendName(cleaned);
  }
}

/// Characters the database refuses in a friend name
/// (profile_friend_names_valid_name): controls, line and paragraph separators,
/// bidi embeddings, overrides and isolates. The zero width joiner of emoji
/// sequences is allowed.
final _friendNameForbidden = RegExp(
  r'[\p{Cc}\u2028\u2029\u202A-\u202E\u2066-\u2069]',
  unicode: true,
);

/// [name] as it is saved: a pasted tab or line break becomes a space, spaces
/// are collapsed and trimmed.
String cleanFriendName(String name) => name
    .replaceAll(_friendNameForbidden, ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

final userServiceProvider =
    Provider((ref) => UserService(ref.watch(userRepositoryProvider)));
