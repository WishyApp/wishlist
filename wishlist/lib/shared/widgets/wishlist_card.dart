import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/wishlist_background.dart';
import 'package:wishlist/shared/widgets/word_fit_text.dart';

class WishlistCard extends ConsumerWidget {
  const WishlistCard({
    super.key,
    required this.wishlist,
    required this.color,
  });

  final Wishlist wishlist;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final borderRadius = BorderRadius.circular(36);
    // read, not watch: the card must not change look when the session ends
    // and its screen is still leaving. A user switch rebuilds the list anyway.
    final currentUserId = ref.read(currentUserIdProvider);
    final isMember = wishlist.isMember(currentUserId);

    void onTap() {
      WishlistRoute(wishlistId: wishlist.id).push(context);
    }

    final textShadow = Shadow(
      color: AppColors.darkGrey.withValues(alpha: 0.3),
      offset: const Offset(2, 2),
      blurRadius: 5,
    );

    return Card(
      color: Colors.transparent,
      elevation: 0,
      child: WishlistBackground(
        backgroundColor: color,
        preset: WavePreset.card,
        rotationType: WaveRotationType.deterministic,
        deterministicId: wishlist.id,
        borderRadius: borderRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final (index, icon) in [
                    if (wishlist.isCollaborative) Icons.people_alt,
                    if (wishlist.visibility == WishlistVisibility.private)
                      Icons.lock,
                    // For a visitor: the members don't see the bookings
                    if (!isMember && !wishlist.canOwnerSeeTakenWish)
                      Icons.visibility_off,
                  ].indexed) ...[
                    if (index > 0) const Gap(8),
                    _WishlistBadge(
                      icon: icon,
                      color: color,
                      semanticLabel: icon == Icons.people_alt
                          ? context.l10n.collaborativeWishlistLabel
                          : null,
                    ),
                  ],
                ],
              ),
              const Gap(4),
              Expanded(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: WordFitText(
                    wishlist.name,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: Colors.white,
                      shadows: [
                        textShadow,
                      ],
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WishlistBadge extends StatelessWidget {
  const _WishlistBadge({
    required this.icon,
    required this.color,
    this.semanticLabel,
  });

  final IconData icon;
  final Color color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.gainsboro,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        icon,
        size: 16,
        color: AppColors.makara,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
