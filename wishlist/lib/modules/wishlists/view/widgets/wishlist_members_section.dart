import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_settings_card.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/friendships_realtime_provider.dart';
import 'package:wishlist/shared/infra/repositories/user/user_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/utils/postgrest_user_message_key.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/utils/app_user_utils.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';
import 'package:wishlist/shared/widgets/avatar/app_avatar.dart';
import 'package:wishlist/shared/widgets/dialogs/app_dialog.dart';

/// Members of a wishlist, in its settings: the owner, then the collaborators
/// and the pending invitations. The owner invites friends and removes members;
/// the changes apply at once (they are not part of the settings form).
class WishlistMembersSection extends ConsumerWidget {
  const WishlistMembersSection({super.key, required this.wishlist});

  /// Latest version of the wishlist, followed in real time.
  final Wishlist wishlist;

  /// Owner included.
  static const maxMembers = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isOwner = wishlist.isOwnedBy(ref.read(currentUserIdProvider));
    final owner = ref.watch(watchProfileByIdProvider(wishlist.idOwner));
    final collaborators = wishlist.collaborators;
    // Named once: the row and its remove dialog show the same name
    final namedCollaborators = [
      for (final collaborator in collaborators)
        (
          collaborator: collaborator,
          name: ref.watchDisplayName(
            collaborator.userId,
            collaborator.profile?.pseudo ?? '',
          ),
        ),
    ];

    // The places count the pending invitations, as the database does
    final memberCount = collaborators.length + 1;

    // A settings panel, like the ones above it
    return WishlistSettingsCard(
      icon: Icons.people_alt_outlined,
      title: l10n.wishlistMembers,
      trailing: Text(
        '$memberCount/$maxMembers',
        style: AppTextStyles.smaller.copyWith(color: AppColors.makara),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MemberRow(
            name: ref.watchDisplayName(
              wishlist.idOwner,
              owner.value?.pseudo ?? '',
            ),
            avatarUrl: owner.value?.avatarUrl,
            subtitle: l10n.wishlistOwnerRole,
          ),
          for (final (:collaborator, :name) in namedCollaborators)
            _MemberRow(
              name: name,
              avatarUrl: collaborator.profile?.avatarUrl,
              subtitle: collaborator.isAccepted ? null : l10n.invitationPending,
              onRemove: isOwner
                  ? () => _confirmRemove(context, ref, collaborator, name)
                  : null,
              removeTooltip: collaborator.isAccepted
                  ? l10n.removeMember
                  : l10n.cancelInvitation,
            ),
          // A member to add, not a button: it is not mistaken for the
          // deletion of the wishlist at the bottom of the page
          if (isOwner && memberCount < maxMembers)
            _InviteRow(
              onTap: () => _invite(context, ref),
            ),
        ],
      ),
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    // Set by the sheet once the invitations went out
    final invited = <AppUser>[];
    await showAppBottomSheet(
      context,
      expandToFillHeight: false,
      body: _InviteFriendsSheet(
        wishlist: wishlist,
        onInvited: invited.addAll,
      ),
    );
    if (invited.isNotEmpty && context.mounted) {
      await maybeAskPushPermission(
        context,
        ref,
        PushAskReason.collaboratorInvited,
        pseudo: invited.length == 1
            ? ref.readDisplayName(
                invited.single.user.id,
                invited.single.profile.pseudo,
              )
            : null,
      );
    }
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    WishlistCollaborator collaborator,
    String name,
  ) async {
    final l10n = context.l10n;
    final title =
        collaborator.isAccepted ? l10n.removeMember : l10n.cancelInvitation;

    await showAppDialog(
      context,
      title: title,
      content: Text(
        collaborator.isAccepted
            ? l10n.removeMemberConfirmation(name)
            : l10n.cancelInvitationConfirmation(name),
        style: AppTextStyles.small.copyWith(color: AppColors.makara),
      ),
      confirmButtonLabel: title,
      // Une erreur est affichée par le dialog, qui reste ouvert. L'invité
      // qui a refusé ou le membre parti entre-temps : c'est fait
      onConfirm: () async {
        try {
          await ref
              .read(wishlistCollaboratorRepositoryProvider)
              .removeCollaborator(
                wishlistId: wishlist.id,
                userId: collaborator.userId,
              );
        } catch (e) {
          if (!isCollaboratorAlreadyGone(e)) {
            rethrow;
          }
        }
      },
      onCancel: () {},
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.avatarUrl,
    this.subtitle,
    this.onRemove,
    this.removeTooltip,
  });

  /// As the current user sees the member (see [DisplayNameRef]).
  final String name;
  final String? avatarUrl;
  final String? subtitle;
  final VoidCallback? onRemove;
  final String? removeTooltip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // A photo without a frame; the default avatar keeps its circle
          AppAvatar(
            avatarUrl: avatarUrl,
            size: 40,
            hasBorders: avatarUrl?.isEmpty ?? true,
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.small.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle case final subtitle?)
                  Text(
                    subtitle,
                    style: AppTextStyles.smaller.copyWith(
                      color: AppColors.makara,
                    ),
                  ),
              ],
            ),
          ),
          if (onRemove case final onRemove?)
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.makara),
              tooltip: removeTooltip,
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}

/// The last row of the members: a "+" in the wishlist color, where the next
/// member would be.
class _InviteRow extends StatelessWidget {
  const _InviteRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).primaryColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: Colors.white),
            ),
            const Gap(12),
            Expanded(
              child: Text(
                context.l10n.inviteFriends,
                style: AppTextStyles.small.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The owner picks the accepted friends to invite, among those who are not
/// members or invited yet, in alphabetical order.
class _InviteFriendsSheet extends ConsumerStatefulWidget {
  const _InviteFriendsSheet({required this.wishlist, required this.onInvited});

  final Wishlist wishlist;

  /// Tells who was invited, once the invitations went out.
  final void Function(List<AppUser> invited) onInvited;

  @override
  ConsumerState<_InviteFriendsSheet> createState() =>
      _InviteFriendsSheetState();
}

class _InviteFriendsSheetState extends ConsumerState<_InviteFriendsSheet> {
  /// Of the screen: with many friends, the list scrolls under the title.
  static const _maxHeightRatio = 0.7;

  /// Around the content of a friend row: its tap area reaches past the avatar
  /// and the checkbox, which stay aligned with the title and the button.
  static const _rowInset = 12.0;

  ISet<String> _selected = const ISetConst({});
  bool _isInviting = false;

  Future<void> _invite() async {
    final l10n = context.l10n;
    setState(() => _isInviting = true);
    final invitedIds = _selected.toList();
    try {
      await ref
          .read(wishlistCollaboratorRepositoryProvider)
          .inviteCollaborators(
            wishlistId: widget.wishlist.id,
            userIds: invitedIds,
          );
      if (mounted) {
        widget.onInvited([
          for (final friend
              in ref.read(friendshipsRealtimeProvider).value?.friends ??
                  const IListConst<AppUser>([]))
            if (invitedIds.contains(friend.user.id)) friend,
        ]);
        Navigator.of(context).pop();
        showAppSnackBar(
          context,
          l10n.inviteFriendsSuccess,
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isInviting = false);
        showGenericError(context, error: e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final linked = {
      for (final collaborator in widget.wishlist.collaborators)
        collaborator.userId,
    };
    final friendsAsync = ref.watch(friendshipsRealtimeProvider);
    final friends = friendsAsync.value?.friends;
    // Sorted by the name shown, like the friends screen
    final invitable = sortAppUsersByName(
      [
        for (final friend in friends ?? const IListConst<AppUser>([]))
          if (!linked.contains(friend.user.id)) friend,
      ],
      nameOf: (friend) =>
          ref.watchDisplayName(friend.user.id, friend.profile.pseudo),
    );
    // Owner included
    final placesLeft = WishlistMembersSection.maxMembers - 1 - linked.length;

    const contentPadding = EdgeInsets.symmetric(horizontal: _rowInset);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _maxHeightRatio,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          24 - _rowInset,
          24,
          24 - _rowInset,
          32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: contentPadding,
              child: Text(
                l10n.inviteFriends,
                style: AppTextStyles.titleSmall,
                textAlign: TextAlign.center,
              ),
            ),
            const Gap(16),
            if (friends == null && friendsAsync.hasError)
              Padding(
                padding: contentPadding,
                child: Text(
                  l10n.friendsLoadError,
                  style: AppTextStyles.small.copyWith(color: AppColors.makara),
                  textAlign: TextAlign.center,
                ),
              )
            else if (friends == null)
              const Center(child: CircularProgressIndicator())
            else if (invitable.isEmpty)
              Padding(
                padding: contentPadding,
                child: Text(
                  l10n.noFriendToInvite,
                  style: AppTextStyles.small.copyWith(color: AppColors.makara),
                  textAlign: TextAlign.center,
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final friend in invitable)
                      CheckboxListTile(
                        value: _selected.contains(friend.user.id),
                        // A full wishlist accepts no more selection
                        onChanged: _isInviting ||
                                (!_selected.contains(friend.user.id) &&
                                    _selected.length >= placesLeft)
                            ? null
                            : (checked) => setState(
                                  () => _selected = checked ?? false
                                      ? _selected.add(friend.user.id)
                                      : _selected.remove(friend.user.id),
                                ),
                        // As in the members above
                        secondary: AppAvatar(
                          avatarUrl: friend.profile.avatarUrl,
                          size: 40,
                          hasBorders: friend.profile.avatarUrl?.isEmpty ?? true,
                        ),
                        title: Text(
                          ref.watchDisplayName(
                            friend.user.id,
                            friend.profile.pseudo,
                          ),
                          style: AppTextStyles.small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // The sheet is under the wishlist theme
                        activeColor: Theme.of(context).primaryColor,
                        contentPadding: contentPadding,
                        // Rounded like the cards and the fields of the app
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                        ),
                      ),
                  ],
                ),
              ),
            // As above the main button of the other sheets
            const Gap(24),
            Padding(
              padding: contentPadding,
              child: PrimaryButton(
                text: l10n.inviteButton,
                onPressed: _selected.isEmpty || _isInviting ? null : _invite,
                isLoading: _isInviting,
                style: BaseButtonStyle.medium,
                isStretched: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
