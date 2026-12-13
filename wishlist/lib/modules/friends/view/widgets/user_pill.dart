import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/friends/view/widgets/accept_or_decline_friendship_button.dart';
import 'package:wishlist/modules/friends/view/widgets/ask_friendship_button.dart';
import 'package:wishlist/modules/friends/view/widgets/base_avatar_pill.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/friendship_mutations_provider.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';

class UserPill extends ConsumerWidget {
  const UserPill({
    super.key,
    required this.appUser,
    this.isRequest = false,
  });

  final AppUser appUser;
  final bool isRequest;

  Future<void> _onAccept(BuildContext context, WidgetRef ref) async {
    // The accepted request leaves the list, and this pill with it: keep what
    // the notifications offer needs, from the navigator
    final container = ProviderScope.containerOf(context, listen: false);
    final navigatorContext = Navigator.of(context).context;
    try {
      await ref
          .read(friendshipMutationsProvider.notifier)
          .acceptFriendship(appUser.user.id);
      if (navigatorContext.mounted) {
        await maybeAskPushPermissionWith(
          navigatorContext,
          container,
          PushAskReason.friendRequestAccepted,
        );
      }
    } catch (e) {
      if (context.mounted) {
        showGenericError(context, error: e);
      }
    }
  }

  Future<void> _onDecline(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(friendshipMutationsProvider.notifier)
          .declineFriendship(appUser.user.id);
    } catch (e) {
      if (context.mounted) {
        showGenericError(context, error: e);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buttons = isRequest
        ? <Widget>[
            AcceptOrDeclineFriendshipButton(
              onAccept: () => _onAccept(context, ref),
              onDecline: () => _onDecline(context, ref),
            ),
          ]
        : <Widget>[
            AskFriendshipButton(
              appUser: appUser,
            ),
          ];

    return BaseAvatarPill(
      onTap: null,
      backgroundColor: AppColors.gainsboro,
      avatarBorderColor: AppColors.pastelGray,
      avatarUrl: appUser.profile.avatarUrl,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Flexible(
            child: Text(
              // A search can find a friend: their name for friends then
              ref.watchDisplayName(appUser.user.id, appUser.profile.pseudo),
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.large.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.darkGrey,
              ),
            ),
          ),
          ...buttons,
        ],
      ),
    );
  }
}
