import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/non_null_extensions/go_true_client_non_null_getter_user_extension.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/wishlist_mutations_provider.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/dialogs/app_dialog.dart';

class _CreateDialogContent extends StatefulWidget {
  const _CreateDialogContent({required this.nameController});
  final TextEditingController nameController;

  @override
  State<_CreateDialogContent> createState() => _CreateDialogContentState();
}

class _CreateDialogContentState extends State<_CreateDialogContent> {
  @override
  void dispose() {
    // The controller is created by showCreateDialog for this content alone:
    // it goes with it, whatever way the dialog closed (the exit animation
    // still shows the field, so it cannot be disposed any earlier).
    widget.nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: widget.nameController,
          style: AppTextStyles.large,
          textCapitalization: TextCapitalization.sentences,
          cursorColor: AppColors.primary,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.name,
            hintStyle: AppTextStyles.large.copyWith(
              fontStyle: FontStyle.italic,
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

/// Creates a wishlist. With [inviteFriend], a collaborative one: the friend
/// is invited right after the creation.
Future<void> showCreateDialog(
  BuildContext context,
  WidgetRef ref, {
  AppUser? inviteFriend,
}) async {
  final l10n = context.l10n;
  final nameController = TextEditingController();
  final userId = ref.read(supabaseClientProvider).auth.currentUserNonNull.id;
  // The friend as the user sees them, read now for the same reason
  final friendName = inviteFriend == null
      ? null
      : ref.readDisplayName(inviteFriend.user.id, inviteFriend.profile.pseudo);
  // Read now: the snackbar outlives the dialog, and can outlive the screen
  final router = GoRouter.maybeOf(context);
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  // The caller's WidgetRef throws once its widget is unmounted, which can
  // happen while the dialog is open or the creation runs (the friend's page
  // left meanwhile): the providers are read from the container instead.
  final container = ProviderScope.containerOf(context, listen: false);

  var friendInvited = false;
  await showAppDialog(
    context,
    title: inviteFriend == null
        ? l10n.createWishlist
        : l10n.createSharedWishlistTitle(friendName!),
    content: _CreateDialogContent(nameController: nameController),
    confirmButtonLabel: l10n.createButton,
    onConfirm: () async {
      // Before the awaits: the dialog can be dismissed meanwhile, which
      // disposes the controller
      final name = nameController.text;
      // Before reading the notifier: nothing listens to this autoDispose
      // provider, which would be disposed while this await is pending
      final order = await container
          .read(wishlistServiceProvider)
          .getNextWishlistOrderByUser(userId);
      final created =
          await container.read(wishlistMutationsProvider.notifier).create(
        WishlistCreateRequest(
          name: name,
          idOwner: userId,
          color: AppColors.getHexValue(AppColors.getRandomColor()),
          order: order,
          updatedBy: userId,
        ),
        inviteUserIds: [
          if (inviteFriend != null) inviteFriend.user.id,
        ],
      );
      friendInvited = created.invited;
      // Also when the friend's page was left during the creation: in the
      // root overlay, which outlives it
      if (inviteFriend != null && overlay != null && overlay.mounted) {
        final wishlistId = router == null ? null : created.wishlistId;
        showAppSnackBar(
          overlay.context,
          overlay: overlay,
          created.invited
              ? l10n.sharedWishlistCreated(friendName!)
              : l10n.sharedWishlistInviteFailed,
          type: created.invited ? SnackBarType.success : SnackBarType.error,
          // Opens the new wishlist, from the friend's page
          actionLabel: wishlistId == null ? null : l10n.snackBarSeeAction,
          onAction: wishlistId == null
              ? null
              : () => router!.push(
                    WishlistRoute(wishlistId: wishlistId).location,
                  ),
        );
      }
    },
    onCancel: () {},
  );
  // Once the dialog is closed: a sheet would stack on it, and its pop would
  // close the sheet instead
  if (friendInvited && inviteFriend != null && context.mounted) {
    await maybeAskPushPermission(
      context,
      ref,
      PushAskReason.collaboratorInvited,
      pseudo: friendName,
    );
  }
}
