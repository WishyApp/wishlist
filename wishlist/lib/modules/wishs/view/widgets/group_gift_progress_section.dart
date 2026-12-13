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
import 'package:wishlist/shared/widgets/avatar/stacked_avatars.dart';
import 'package:wishlist/shared/widgets/group_gift_icon.dart';

/// Names shown before "and N others".
const _maxNamedContributors = 3;

/// Progress of a group gift on the wish screen: amount raised against the
/// target, bar, percentage, what is left, and who pledged. Without visible
/// progress (the owner who hides the bookings), only what a group gift is.
class GroupGiftProgressSection extends ConsumerWidget {
  const GroupGiftProgressSection({
    super.key,
    required this.wish,
    this.onOpenPot,
  });

  final Wish wish;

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // The label keeps its width; the pot button takes what is left
              // and wraps its label only on a narrow screen
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(groupGiftIcon, size: 18, color: AppColors.makara),
                  const Gap(6),
                  Text(
                    l10n.groupGiftLabel,
                    style: AppTextStyles.small.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (onOpenPot != null)
                Flexible(
                  child: TextButton.icon(
                    onPressed: onOpenPot,
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text(l10n.groupGiftOpenPot),
                    // The theme's button text is sized for primary buttons
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.darkGrey,
                      textStyle: AppTextStyles.smaller.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
            ],
          ),
          const Gap(8),
          if (ratio == null || contributed == null || target == null)
            Text(l10n.groupGiftProgressHidden, style: secondaryStyle)
          else ...[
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
          if (names.isNotEmpty) ...[
            const Gap(8),
            Row(
              children: [
                StackedAvatars(
                  avatarUrls: [
                    for (final c in wish.contributions) c.userAvatarUrl,
                  ],
                  size: 24,
                ),
                const Gap(8),
                Expanded(
                  child: Text(
                    _contributorsText(l10n, names),
                    style: secondaryStyle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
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

  /// "Alice, Bob and Chloé", or "Alice, Bob, Chloé and 2 others".
  static String _contributorsText(AppLocalizations l10n, List<String> names) {
    if (names.length == 1) {
      return names.single;
    }
    if (names.length <= _maxNamedContributors) {
      return l10n.groupGiftNamesAnd(
        names.sublist(0, names.length - 1).join(', '),
        names.last,
      );
    }
    return l10n.groupGiftNamesAndOthers(
      names.take(_maxNamedContributors).join(', '),
      names.length - _maxNamedContributors,
    );
  }
}
