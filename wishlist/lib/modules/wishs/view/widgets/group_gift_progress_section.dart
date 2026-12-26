import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/formatters.dart';
import 'package:wishlist/shared/utils/group_gift_format.dart';
import 'package:wishlist/shared/widgets/avatar/stacked_avatars_with_names.dart';
import 'package:wishlist/shared/widgets/group_gift_icon.dart';

/// Progress of a group gift on the wish screen: amount raised against the
/// target, bar, percentage, what is left, and who pledged (avatars, names in
/// their tooltip). Without visible progress: the owner who hides the
/// bookings reads what a group gift is; a friend whose pledge stays on a
/// list made private reads only their own amount.
class GroupGiftProgressSection extends ConsumerWidget {
  const GroupGiftProgressSection({
    super.key,
    required this.wish,
    this.isMyWishlist = false,
    this.onOpenPot,
  });

  final Wish wish;

  /// The owner, or a collaborator: the text shown when the progress is
  /// hidden is written for them.
  final bool isMyWishlist;

  /// Opens the pot link, when the wish has one.
  final VoidCallback? onOpenPot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final viewerCurrency = ref.watch(viewerCurrencyProvider);
    String format(double amount) => Formatters.currency(
          amount,
          currencyCode: wish.currency,
          viewerCurrencyCode: viewerCurrency,
          locale: locale,
        );

    final progress = wish.groupGiftProgress;
    final ratio = wish.groupGiftRatio;
    final remaining = wish.groupGiftRemaining;
    final percent = groupGiftPercent(wish);
    final contributed = progress?.contributed;
    final target = wish.price;
    final myAmount = progress?.myAmount;
    final isComplete = wish.isGroupGiftComplete;
    final barColor =
        isComplete ? AppColors.green : Theme.of(context).primaryColor;
    final secondaryStyle =
        AppTextStyles.smaller.copyWith(color: AppColors.makara);

    final names = [
      for (final contribution in wish.contributions)
        ref.watchDisplayName(
          contribution.userId,
          contribution.userPseudo ?? l10n.unknownUser,
        ),
    ];

    return Container(
      key: const ValueKey('group-gift-section'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gainsboro,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(groupGiftIcon, size: 18, color: AppColors.makara),
              const Gap(6),
              Expanded(
                child: Text(
                  l10n.groupGiftLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Who pledged: their names in the tooltip
              StackedAvatarsWithNames(
                key: const ValueKey('group-gift-contributors'),
                avatarUrls: [
                  for (final c in wish.contributions) c.userAvatarUrl,
                ],
                names: names,
                size: 24,
                // On the grey of the section
                borderColor: AppColors.gainsboro,
              ),
              if (onOpenPot != null) ...[
                const Gap(4),
                IconButton(
                  key: const ValueKey('group-gift-open-pot'),
                  onPressed: onOpenPot,
                  tooltip: l10n.groupGiftOpenPot,
                  // As the wish's own link
                  icon: const Icon(Icons.open_in_new, size: 22),
                  color: AppColors.makara,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
          if (ratio == null || contributed == null || target == null) ...[
            if (isMyWishlist) ...[
              const Gap(8),
              Text(l10n.groupGiftProgressHidden, style: secondaryStyle),
            ],
          ] else ...[
            const Gap(8),
            Text(
              l10n.groupGiftRaised(format(contributed), format(target)),
              style: AppTextStyles.small,
            ),
            const Gap(6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: barColor,
                backgroundColor: AppColors.pastelGray,
              ),
            ),
            const Gap(6),
            Row(
              children: [
                Text(
                  formatPercent(percent!, locale),
                  style: AppTextStyles.smaller.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  isComplete
                      ? l10n.groupGiftComplete
                      : l10n.groupGiftRemaining(format(remaining!)),
                  style: secondaryStyle,
                ),
              ],
            ),
          ],
          if (myAmount != null) ...[
            const Gap(8),
            Text(
              l10n.groupGiftMyContribution(format(myAmount)),
              style: AppTextStyles.smaller.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
