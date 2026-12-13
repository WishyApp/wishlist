import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/gen/assets.gen.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/friends/view/widgets/add_friend_bottom_sheet.dart';
import 'package:wishlist/modules/friends/view/widgets/friend_pill.dart';
import 'package:wishlist/modules/friends/view/widgets/user_pill.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/friendships_realtime_provider.dart';
import 'package:wishlist/shared/infra/visible_birthdays_provider.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/page_layout_empty/page_layout_empty.dart';
import 'package:wishlist/shared/page_layout_error/page_layout_error.dart';
import 'package:wishlist/shared/theme/widgets/app_scaffold.dart';
import 'package:wishlist/shared/utils/app_user_utils.dart';
import 'package:wishlist/shared/utils/retry_providers_extension.dart';
import 'package:wishlist/shared/widgets/animated_list_view.dart';
import 'package:wishlist/shared/widgets/page_layout.dart';

class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  static const requestedType = 'requested';
  static const pendingType = 'pending';
  static const friendType = 'friend';

  /// Called from [build]: it watches the names for friends.
  List<_FriendItem> _buildCombinedList(WidgetRef ref, FriendsData data) {
    final combinedList = <_FriendItem>[];

    // Requests come from or go to non-friends: their pseudo
    combinedList.addAll(
      sortAppUsersByName(data.requestedFriends).map(
        (user) => _FriendItem(
          user: user,
          type: requestedType,
        ),
      ),
    );

    combinedList.addAll(
      sortAppUsersByName(data.pendingFriends).map(
        (user) => _FriendItem(
          user: user,
          type: pendingType,
        ),
      ),
    );

    combinedList.addAll(
      sortAppUsersByName(
        data.friends,
        nameOf: (user) =>
            ref.watchDisplayName(user.user.id, user.profile.pseudo),
      ).map(
        (user) => _FriendItem(
          user: user,
          type: friendType,
        ),
      ),
    );

    return combinedList;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final friendsData = ref.watch(friendshipsRealtimeProvider);

    Future<void> refreshFriends() async {
      ref
        ..invalidate(friendshipsRealtimeProvider)
        ..invalidate(visibleBirthdaysProvider)
        // A friend's new name for friends is seen on a refresh
        ..invalidate(visibleFriendNamesProvider);

      // Attendre que le nouveau stream soit initialisé
      try {
        await ref.read(friendshipsRealtimeProvider.future);
      } catch (_) {
        // The provider error state already reports it: don't let it escape
        // from the RefreshIndicator as an uncaught error.
      }
    }

    // Sorted here, in build: the order watches the names for friends
    final combinedList = switch (friendsData.value) {
      final data? => _buildCombinedList(ref, data),
      null => const <_FriendItem>[],
    };

    return friendsData.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stackTrace) => PageLayoutError(
        error: error,
        onRetry: () => ref.retryFailed([friendshipsRealtimeProvider]),
        isRetrying: ref.isRetryingAny([friendshipsRealtimeProvider]),
        appBarTitle: l10n.fiendsScreenTitle,
      ),
      data: (data) => data.isEmpty
          ? PageLayoutEmpty(
              illustrationUrl: Assets.svg.noFriend,
              title: l10n.noFriend,
              callToAction: l10n.addButton,
              onCallToAction: () => showAddFriendBottomSheet(context),
              onRefresh: refreshFriends,
              appBarTitle: l10n.fiendsScreenTitle,
            )
          : PageLayout(
              title: l10n.fiendsScreenTitle,
              padding: EdgeInsets.zero,
              onRefresh: refreshFriends,
              child: Builder(
                builder: (context) {
                  return AnimatedListView<_FriendItem>(
                    items: combinedList,
                    itemEquality: (oldItem, newItem) =>
                        oldItem.user.user.id == newItem.user.user.id &&
                        oldItem.type == newItem.type,
                    itemSpacing: 8,
                    padding: const EdgeInsets.all(20).copyWith(
                      bottom: NavBarPadding.of(context),
                    ),
                    itemBuilder: (context, item, index) {
                      switch (item.type) {
                        case requestedType:
                          return UserPill(
                            appUser: item.user,
                            isRequest: true,
                          );
                        case pendingType:
                          return UserPill(
                            appUser: item.user,
                          );
                        case friendType:
                          return FriendPill(appUser: item.user);
                        default:
                          return const SizedBox.shrink(); // Should never happen
                      }
                    },
                  );
                },
              ),
            ),
    );
  }
}

class _FriendItem {
  _FriendItem({
    required this.user,
    required this.type,
  });
  final AppUser user;
  final String type;
}
