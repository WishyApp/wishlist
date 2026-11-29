import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/avatar/app_avatar.dart';

/// The invitations to collaborative wishlists waiting for the user's answer,
/// above their wishlists. Nothing without invitation, nor while they load or
/// fail to: they never block the page.
class HomeWishlistInvitations extends ConsumerWidget {
  const HomeWishlistInvitations({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invitations =
        ref.watch(pendingWishlistInvitationsProvider).valueOrNull;
    if (invitations == null || invitations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            context.l10n.wishlistInvitationsTitle,
            style: AppTextStyles.small.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.makara,
            ),
          ),
          for (final invitation in invitations)
            _InvitationCard(
              key: ValueKey(invitation.id),
              invitation: invitation,
            ),
        ],
      ),
    );
  }
}

class _InvitationCard extends ConsumerStatefulWidget {
  const _InvitationCard({super.key, required this.invitation});

  final WishlistInvitation invitation;

  @override
  ConsumerState<_InvitationCard> createState() => _InvitationCardState();
}

class _InvitationCardState extends ConsumerState<_InvitationCard> {
  /// The answer being sent: both buttons wait for it.
  bool? _answering;

  Future<void> _respond({required bool accept}) async {
    final l10n = context.l10n;
    setState(() => _answering = accept);
    try {
      await ref
          .read(wishlistCollaboratorRepositoryProvider)
          .respondToInvitation(
            wishlistId: widget.invitation.wishlistId,
            accept: accept,
          );
      // The card goes away with the next value of the invitations
      if (accept && mounted) {
        showAppSnackBar(
          context,
          l10n.invitationAccepted,
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _answering = null);
        showGenericError(context, error: e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final invitation = widget.invitation;
    final color = AppColors.getColorFromHexValue(invitation.wishlistColor);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppAvatar(avatarUrl: invitation.ownerAvatarUrl, size: 40),
                const Gap(12),
                Expanded(
                  child: Text(
                    l10n.wishlistInvitationMessage(
                      invitation.ownerPseudo,
                      invitation.wishlistName,
                    ),
                    style: AppTextStyles.small,
                  ),
                ),
              ],
            ),
            const Gap(12),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: SecondaryButton(
                    text: l10n.declineInvitation,
                    onPressed: _answering == null
                        ? () => _respond(accept: false)
                        : null,
                    isLoading: _answering == false,
                    style: BaseButtonStyle.medium,
                    isStretched: true,
                  ),
                ),
                Expanded(
                  child: PrimaryButton(
                    text: l10n.acceptInvitation,
                    onPressed: _answering == null
                        ? () => _respond(accept: true)
                        : null,
                    isLoading: _answering ?? false,
                    style: BaseButtonStyle.medium,
                    isStretched: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
