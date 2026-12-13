import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/repositories/user/user_streams_providers.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';
import 'package:wishlist/shared/widgets/avatar/app_avatar.dart';

/// Lists the members of a collaborative [wishlist] (its owner first), for a
/// reader who is not one of them: they see whom they would give to.
Future<void> showWishlistMembersSheet(
  BuildContext context,
  Wishlist wishlist,
) {
  return showAppBottomSheet(
    context,
    expandToFillHeight: false,
    body: WishlistMembersSheet(wishlist: wishlist),
  );
}

class WishlistMembersSheet extends ConsumerWidget {
  const WishlistMembersSheet({super.key, required this.wishlist});

  final Wishlist wishlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final owner = ref.watch(watchProfileByIdProvider(wishlist.idOwner)).value;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.wishlistMembers,
              style: AppTextStyles.titleSmall,
              textAlign: TextAlign.center,
            ),
            const Gap(16),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  _MemberTile(
                    name: ref.watchDisplayName(
                      wishlist.idOwner,
                      owner?.pseudo ?? '',
                    ),
                    avatarUrl: owner?.avatarUrl,
                    subtitle: l10n.wishlistOwnerRole,
                  ),
                  for (final collaborator in wishlist.acceptedCollaborators)
                    _MemberTile(
                      name: ref.watchDisplayName(
                        collaborator.userId,
                        collaborator.profile?.pseudo ?? '',
                      ),
                      avatarUrl: collaborator.profile?.avatarUrl,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.name,
    required this.avatarUrl,
    this.subtitle,
  });

  /// As the current user sees the member (see [DisplayNameRef]).
  final String name;
  final String? avatarUrl;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;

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
                    color: AppColors.darkGrey,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: AppTextStyles.smaller.copyWith(
                      color: AppColors.makara,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
