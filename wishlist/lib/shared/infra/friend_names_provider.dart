import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/friendships_realtime_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';

/// Names for friends tagged with the id of the user they were loaded for, so
/// that a value kept by Riverpod across a user switch is never taken for the
/// new user's.
typedef VisibleFriendNames = ({
  String? userId,
  Map<String, String> names,
});

/// Names for friends the current user may see, by profile id: their own and
/// the ones of their accepted friends (the database returns nothing else).
///
/// A user shows their name for friends to their accepted friends and to
/// themselves, and their pseudo to everyone else (see [DisplayNameRef]).
///
/// The names are a bonus: any failed load is logged and gives an empty map,
/// so the pseudos are shown instead of an error. A failed read of the names is
/// tried again after [friendNamesRetryDelay] (like `currencyRetryDelay`).
///
/// Waits for the list of friends. Rebuilt on a user switch, and when the set
/// of friends changes (a friendship accepted or removed: the name of a former
/// friend goes away). Not a stream: a friend changing their name is seen when
/// the app comes back to the foreground, or on a pull-to-refresh of the
/// friends, of a friend or of the booked wishes; the screen where the current
/// user changes theirs invalidates it. The previous names stay on screen while
/// it reloads.
final visibleFriendNamesProvider =
    FutureProvider.autoDispose<VisibleFriendNames>((ref) async {
  final currentUserId = ref.watch(currentUserIdProvider);
  final userService = ref.watch(userServiceProvider);

  if (currentUserId == null) {
    return (userId: null, names: const <String, String>{});
  }

  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);

  // Only the ids matter: a profile change must not reload the names. An ISet
  // is compared by value, whatever the order.
  final ISet<String> friendIds;
  try {
    friendIds = await ref.watch(
      friendshipsRealtimeProvider.selectAsync(
        (data) => data.friends.map((f) => f.user.id).toISet(),
      ),
    );
  } catch (e) {
    // Rebuilt by itself once the friends load again
    debugPrint('[Wishy friend names] no friends, showing pseudos: $e');
    return (userId: currentUserId, names: const <String, String>{});
  }

  try {
    return (
      userId: currentUserId,
      names: await userService.getVisibleFriendNames(
        friendIds.add(currentUserId),
      ),
    );
  } catch (e) {
    debugPrint('[Wishy friend names] load failed, showing pseudos: $e');
    // Not an error state, so Riverpod would not retry it: without this, one
    // network blip would hide the names until the friends change
    final retry = Timer(friendNamesRetryDelay, ref.invalidateSelf);
    ref.onDispose(retry.cancel);
    return (userId: currentUserId, names: const <String, String>{});
  }
});

/// Delay before loading the names for friends again after a failure.
@visibleForTesting
const friendNamesRetryDelay = Duration(seconds: 30);

/// Name for friends of the profile if the current user may see it, null
/// otherwise (no name, not a friend, still loading).
final friendNameProvider = Provider.autoDispose.family<String?, String>((
  ref,
  profileId,
) {
  // Every name on screen goes through here: a failure gives the pseudo, it
  // must not break the screen (a session that cannot be read, in tests).
  final String? currentUserId;
  try {
    currentUserId = ref.watch(currentUserIdProvider);
  } catch (e) {
    debugPrint('[Wishy friend names] no current user, showing pseudos: $e');
    return null;
  }
  return ref.watch(
    visibleFriendNamesProvider.select((value) {
      // Riverpod keeps the previous value while reloading, and after an
      // error: it may be the one of the previous user.
      final data = value.value;
      if (data == null || data.userId != currentUserId) {
        return null;
      }
      return data.names[profileId];
    }),
  );
});

/// Name for friends of the current user, null if they did not set one.
///
/// Not a stream: only the current user changes it, and the screen that does
/// invalidates this provider after saving.
final currentUserFriendNameProvider =
    FutureProvider.autoDispose<String?>((ref) async {
  final userService = ref.watch(userServiceProvider);
  final currentUserId = ref.watch(currentUserIdProvider);
  if (currentUserId == null) {
    // Signed out: the screens using it are going away, keep it loading.
    return Completer<String?>().future;
  }

  return userService.getCurrentUserFriendName();
});

/// The one rule for the name of a user on screen.
extension DisplayNameRef on WidgetRef {
  /// The name to show for the user [userId] whose pseudo is [pseudo]: their
  /// name for friends when the current user may see it, their pseudo
  /// otherwise. Watches the names: call it from `build`, and hand the result
  /// to the callbacks that need it.
  String watchDisplayName(String userId, String pseudo) {
    return watch(friendNameProvider(userId)) ?? pseudo;
  }

  /// Same as [watchDisplayName] without watching, for a callback. The pseudo
  /// when nothing on screen keeps the names loaded.
  String readDisplayName(String userId, String pseudo) {
    return read(friendNameProvider(userId)) ?? pseudo;
  }
}
